<?php

namespace PHPEMS\Lib\Cache;

use PHPEMS\Lib\Cache\Store\DatabaseStore;
use PHPEMS\Lib\DataBase\DBProvider;
use Throwable;

/**
 * 通用派生数据缓存门面。
 *
 * 设计约束：
 * - 只缓存可安全重建的派生数据，不作为业务事实来源；
 * - 表不可用、SQL 异常或 JSON 损坏时自动回退，不阻塞业务流程；
 * - 同一请求内使用内存缓存，减少重复数据库读取。
 */
final class Cache
{
    public const VERSION = 1;
    public const DEFAULT_TTL = 600;

    private static ?CacheStoreInterface $store = null;
    private static array $memory = [];
    private static bool $unavailable = false;
    private static ?string $lastError = null;
    private static bool $logged = false;

    public static function get(string $key, mixed $default = null): mixed
    {
        if (!self::validKey($key)) {
            return $default;
        }
        if (array_key_exists($key, self::$memory)) {
            return self::$memory[$key];
        }
        if (self::$unavailable) {
            return $default;
        }

        try {
            $raw = self::store()->get($key);
        } catch (Throwable $e) {
            self::fail($e);
            return $default;
        }

        if ($raw === null) {
            return $default;
        }

        try {
            $payload = json_decode($raw, true, 512, JSON_THROW_ON_ERROR);
        } catch (Throwable) {
            self::forget($key);
            return $default;
        }

        if (!is_array($payload) || (int)($payload['v'] ?? 0) !== self::VERSION) {
            self::forget($key);
            return $default;
        }

        $value = $payload['data'] ?? null;
        self::$memory[$key] = $value;
        return $value;
    }

    public static function put(string $key, mixed $value, int $ttl = self::DEFAULT_TTL, string $group = 'default'): bool
    {
        if (!self::validKey($key) || self::$unavailable) {
            return false;
        }

        try {
            $raw = json_encode([
                'v' => self::VERSION,
                'createdAt' => time(),
                'data' => $value,
            ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
        } catch (Throwable $e) {
            self::$lastError = $e->getMessage();
            self::log('cache encode failed: ' . $e->getMessage());
            return false;
        }

        $expireAt = $ttl > 0 ? time() + $ttl : 0;

        try {
            self::store()->put($key, $raw, $expireAt, $group);
        } catch (Throwable $e) {
            self::fail($e);
            return false;
        }

        self::$memory[$key] = $value;
        return true;
    }

    public static function remember(string $key, int $ttl, callable $producer, string $group = 'default'): mixed
    {
        $sentinel = new \stdClass();
        $cached = self::get($key, $sentinel);
        if ($cached !== $sentinel) {
            return $cached;
        }

        $value = $producer();
        self::put($key, $value, $ttl, $group);
        return $value;
    }

    public static function forget(string $key): bool
    {
        if (self::validKey($key)) {
            unset(self::$memory[$key]);
        }
        if (self::$unavailable) {
            return false;
        }

        try {
            self::store()->forget($key);
            return true;
        } catch (Throwable $e) {
            self::fail($e);
            return false;
        }
    }

    public static function flushGroup(string $group): int
    {
        self::$memory = [];
        if ($group === '' || self::$unavailable) {
            return 0;
        }

        try {
            return self::store()->flushGroup($group);
        } catch (Throwable $e) {
            self::fail($e);
            return 0;
        }
    }

    public static function gc(int $limit = 1000): int
    {
        if (self::$unavailable) {
            return 0;
        }

        try {
            return self::store()->gc($limit);
        } catch (Throwable $e) {
            self::fail($e);
            return 0;
        }
    }

    public static function lastError(): ?string
    {
        return self::$lastError;
    }

    public static function resetFailure(): void
    {
        self::$unavailable = false;
        self::$lastError = null;
        self::$logged = false;
    }

    private static function store(): CacheStoreInterface
    {
        return self::$store ??= new DatabaseStore(DBProvider::Create());
    }

    private static function validKey(string $key): bool
    {
        return (bool)preg_match('/^[a-z0-9][a-z0-9_.:-]{0,190}$/', $key);
    }

    private static function fail(Throwable $e): void
    {
        self::$lastError = $e->getMessage();
        self::$unavailable = true;
        if (!self::$logged) {
            self::$logged = true;
            self::log('cache unavailable: ' . $e->getMessage());
        }
    }

    private static function log(string $message): void
    {
        $path = defined('PEPATH')
            ? PEPATH . '/storage/logs/error.log'
            : sys_get_temp_dir() . '/phpems-cache.log';
        @file_put_contents(
            $path,
            date('Y-m-d H:i:s') . ' - [cache] ' . $message . "\n",
            FILE_APPEND
        );
    }
}
