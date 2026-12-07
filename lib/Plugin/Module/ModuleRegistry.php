<?php

namespace PHPEMS\Lib\Plugin\Module;

use Throwable;

/**
 * 扫描 app 下的模块配置，生成模块注册表。
 *
 * 默认按 app/<Module>/Service/ModuleConfig.php 发现；
 * 没有配置类的模块按“系统模块、启用、无 Hook 注册类”处理，保证兼容旧模块。
 */
final class ModuleRegistry
{
    private static ?array $modules = null;

    /**
     * @return ModuleDescriptor[]
     */
    public static function all(): array
    {
        if (self::$modules !== null) {
            return self::$modules;
        }

        self::$modules = self::discover();
        return self::$modules;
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
    private static function discover(): array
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
                    $dir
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
