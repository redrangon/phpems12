<?php

namespace PHPEMS\Lib\Plugin\Module;

use PHPEMS\Lib\Cache\Cache;
use Throwable;

/**
 * 扫描 app 下的模块配置，生成模块注册表。
 *
 * 默认按 app/<Module>/Service/ModuleConfig.php 发现；
 * 没有配置类的模块按“系统模块、启用、无 Hook 注册类”处理，保证兼容旧模块。
 * 插件（type !== system）的最终启用状态由 ModuleStatus 从 system_app 合并。
 */
final class ModuleRegistry
{
    private const CACHE_KEY = 'plugin.module.discovery.v3';
    private const CACHE_TTL = Cache::DEFAULT_TTL;

    private static ?array $modules = null;

    /**
     * @return ModuleDescriptor[]
     */
    public static function all(): array
    {
        if (self::$modules !== null) {
            return self::$modules;
        }

        self::$modules = self::load();
        return self::$modules;
    }

    /**
     * 读取发现缓存，并在每次请求重新合并 system_app 状态。
     *
     * @return ModuleDescriptor[]
     */
    private static function load(): array
    {
        $fingerprint = self::discoveryFingerprint();
        $cached = Cache::get(self::CACHE_KEY);

        if (
            is_array($cached)
            && is_string($cached['fingerprint'] ?? null)
            && $cached['fingerprint'] === $fingerprint
            && is_array($cached['modules'] ?? null)
        ) {
            $modules = [];
            foreach ($cached['modules'] as $row) {
                if (!is_array($row)) {
                    $modules = [];
                    break;
                }
                $module = ModuleDescriptor::fromArray($row);
                if ($module === null) {
                    $modules = [];
                    break;
                }
                $modules[] = $module;
            }
            if ($modules !== [] || $cached['modules'] === []) {
                return self::applyStatus($modules);
            }
        }

        $modules = self::discoverUncached();
        Cache::put(
            self::CACHE_KEY,
            [
                'fingerprint' => $fingerprint,
                'modules' => array_map(
                    static fn(ModuleDescriptor $module): array => $module->toArray(),
                    $modules
                ),
            ],
            self::CACHE_TTL,
            'plugin'
        );

        return self::applyStatus($modules);
    }

    /**
     * 把代码默认状态替换为 system_app 的插件有效状态。
     *
     * @param ModuleDescriptor[] $modules
     * @return ModuleDescriptor[]
     */
    private static function applyStatus(array $modules): array
    {
        $out = [];
        foreach ($modules as $module) {
            $enabled = ModuleStatus::effectiveEnabled($module);
            if ($enabled === $module->enabled) {
                $out[] = $module;
                continue;
            }
            $out[] = new ModuleDescriptor(
                $module->key,
                $module->name,
                $module->type,
                $enabled,
                $module->vendor,
                $module->priority,
                $module->requires,
                $module->hookRegistrar,
                $module->version,
                $module->path,
                $module->adminEntry,
                $module->schemaTables
            );
        }
        return $out;
    }

    /**
     * 只基于目录和 ModuleConfig 文件生成指纹，不读取 system_app。
     */
    private static function discoveryFingerprint(): string
    {
        $root = defined('PEPATH') ? PEPATH : dirname(__DIR__, 3);
        $parts = [];
        foreach (glob($root . '/app/*', GLOB_ONLYDIR) ?: [] as $dir) {
            $config = $dir . '/Service/ModuleConfig.php';
            $name = basename($dir);
            $mtime = is_file($config) ? @filemtime($config) : 0;
            $size = is_file($config) ? @filesize($config) : 0;
            $parts[] = $name . ':' . ($mtime === false ? 0 : $mtime) . ':' . ($size === false ? 0 : $size);
        }
        sort($parts);
        return sha1(implode("\n", $parts));
    }

    /**
     * @return ModuleDescriptor[]
     */
    public static function enabled(): array
    {
        return array_values(array_filter(
            self::all(),
            static fn(ModuleDescriptor $module): bool => $module->enabled
        ));
    }

    /**
     * @return ModuleDescriptor[]
     */
    public static function plugins(): array
    {
        return array_values(array_filter(
            self::all(),
            static fn(ModuleDescriptor $module): bool => $module->isPlugin()
        ));
    }

    /**
     * @return ModuleDescriptor[]
     */
    public static function systemModules(): array
    {
        return array_values(array_filter(
            self::all(),
            static fn(ModuleDescriptor $module): bool => $module->isSystem()
        ));
    }

    /**
     * 判断模块当前是否可运行：自身启用、所有依赖存在且启用。
     */
    public static function isRunnable(string $key): bool
    {
        $module = self::find($key);
        if ($module === null) {
            return false;
        }

        return self::runnable($module, []);
    }

    private static function runnable(ModuleDescriptor $module, array $seen): bool
    {
        if (!$module->enabled) {
            return false;
        }
        if (isset($seen[$module->key])) {
            return false;
        }
        $seen[$module->key] = true;

        foreach ($module->requires as $required) {
            $dependency = self::find((string)$required);
            if ($dependency === null || !self::runnable($dependency, $seen)) {
                return false;
            }
        }

        return true;
    }

    public static function find(string $key): ?ModuleDescriptor
    {
        $key = strtolower($key);
        foreach (self::all() as $module) {
            if ($module->key === $key) {
                return $module;
            }
        }
        return null;
    }

    public static function reset(): void
    {
        self::$modules = null;
    }

    /**
     * @return ModuleDescriptor[]
     */
    private static function discoverUncached(): array
    {
        $root = defined('PEPATH') ? PEPATH : dirname(__DIR__, 3);
        $dirs = glob($root . '/app/*', GLOB_ONLYDIR) ?: [];
        $modules = [];
        $keys = [];

        foreach ($dirs as $dir) {
            $dirName = basename($dir);
            $key = strtolower($dirName);
            $configFile = $dir . '/Service/ModuleConfig.php';
            $descriptor = null;

            if (is_file($configFile)) {
                $class = 'PHPEMS\\App\\' . ucfirst($dirName) . '\\Service\\ModuleConfig';
                try {
                    if (class_exists($class) && is_subclass_of($class, ModuleConfig::class)) {
                        $descriptor = $class::getMeta($dir);
                    } else {
                        self::log("模块 {$dirName} 的 ModuleConfig 无法加载，已按系统模块处理");
                    }
                } catch (Throwable $e) {
                    self::log("模块 {$dirName} 的 ModuleConfig 读取失败：" . $e->getMessage());
                }
            }

            if (!$descriptor instanceof ModuleDescriptor) {
                $descriptor = new ModuleDescriptor(
                    $key,
                    $dirName,
                    'system',
                    true,
                    'phpems',
                    10,
                    [],
                    null,
                    '',
                    $dir
                );
            }

            if ($descriptor->key === '') {
                $descriptor = new ModuleDescriptor(
                    $key,
                    $descriptor->name !== '' ? $descriptor->name : $dirName,
                    $descriptor->type,
                    $descriptor->enabled,
                    $descriptor->vendor,
                    $descriptor->priority,
                    $descriptor->requires,
                    $descriptor->hookRegistrar,
                    $descriptor->version,
                    $dir,
                    $descriptor->adminEntry,
                    $descriptor->schemaTables
                );
            }

            if (isset($keys[$descriptor->key])) {
                self::log("模块 key 重复：{$descriptor->key}，已跳过后发现的模块");
                continue;
            }

            $keys[$descriptor->key] = true;
            $modules[] = $descriptor;
        }

        usort($modules, static function (ModuleDescriptor $a, ModuleDescriptor $b): int {
            return $a->priority <=> $b->priority ?: $a->key <=> $b->key;
        });

        return $modules;
    }

    private static function log(string $message): void
    {
        $path = (defined('PEPATH') ? PEPATH : dirname(__DIR__, 3)) . '/storage/logs/error.log';
        try {
            if (function_exists('DI')) {
                $path = \DI(\PHPEMS\Lib\Config\Site\Site::class)->errorLogPath;
            }
        } catch (Throwable) {
            // 保持使用默认错误日志路径。
        }
        @file_put_contents(
            $path,
            date('Y-m-d H:i:s') . ' - [plugin] ' . $message . "\n",
            FILE_APPEND
        );
    }
}
