<?php

namespace PHPEMS\Lib\Cache;

/**
 * 缓存存储接口。
 *
 * 只负责字符串值的持久化，TTL 和 JSON 封装由 Cache 门面处理。
 */
interface CacheStoreInterface
{
    public function get(string $key): ?string;

    public function put(string $key, string $value, int $expireAt, string $group): bool;

    public function forget(string $key): bool;

    public function flushGroup(string $group): int;

    public function gc(int $limit = 1000): int;
}
