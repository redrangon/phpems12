<?php

namespace PHPEMS\Lib\Plugin\Module;

use PHPEMS\App\Core\Service\Model\App;
use Throwable;

/**
 * 插件启用状态。
 *
 * 状态只来自 system_app.appstatus：
 * - 1 为启用，其他值为停用；
 * - 插件没有 system_app 记录时默认停用；
 * - 系统模块完全不查状态，避免系统模块之间的依赖被后台开关影响。
 *
 * 同一进程内缓存一次，避免每个模块重复查库；后台启停或扫描后调用 reset()。
 */
final class ModuleStatus
{
    /** @var array<string, int>|null */
    private static ?array $map = null;

    private static bool $loaded = false;

    private static ?string $error = null;

    private static bool $errorLogged = false;

    public static function effectiveEnabled(ModuleDescriptor $module): bool
    {
        if ($module->isSystem()) {
            return $module->enabled;
        }

        if (!$module->enabled) {
            return false;
        }

        return self::status($module->key) === 1;
    }

    public static function status(string $key): ?int
    {
        self::load();
        $key = strtolower($key);

        return array_key_exists($key, self::$map ?? []) ? self::$map[$key] : null;
    }

    public static function has(string $key): bool
    {
        self::load();

        return array_key_exists(strtolower($key), self::$map ?? []);
    }

    /**
     * @return array<string, int>
     */
    public static function all(): array
    {
        self::load();

        return self::$map ?? [];
    }

    public static function dbAvailable(): bool
    {
        self::load();

        return self::$error === null;
    }

    public static function lastError(): ?string
    {
        return self::$error;
    }

    public static function reset(): void
    {
        self::$map = null;
        self::$loaded = false;
        self::$error = null;
        self::$errorLogged = false;
    }

    private static function load(): void
    {
        if (self::$loaded) {
            return;
        }

        self::$loaded = true;
        self::$map = [];

        try {
            $rows = App::getQuery()->select(['appcode', 'appstatus'])->get();
            foreach ($rows as $row) {
                $code = strtolower(trim((string)($row['appcode'] ?? '')));
                if ($code === '') {
                    continue;
                }
                self::$map[$code] = (int)($row['appstatus'] ?? 0);
            }
        } catch (Throwable $e) {
            self::$error = $e->getMessage();
            self::$map = [];
            if (!self::$errorLogged) {
                self::$errorLogged = true;
                self::log('读取 system_app 失败，插件按停用处理：' . $e->getMessage());
            }
        }
    }

    private static function log(string $message): void
    {
        $path = (defined('PEPATH') ? PEPATH : dirname(__DIR__, 3)) . '/storage/logs/error.log';
        try {
            if (function_exists('DI')) {
                $path = \DI(\PHPEMS\Lib\Config\Site\Site::class)->errorLogPath;
            }
        } catch (Throwable) {
            // 保持默认错误日志路径。
        }
        @file_put_contents(
            $path,
            date('Y-m-d H:i:s') . ' - [plugin.status] ' . $message . "\n",
            FILE_APPEND
        );
    }
}
