<?php

namespace PHPEMS\Lib\Cache\Store;

use PHPEMS\Lib\Cache\CacheStoreInterface;
use PHPEMS\Lib\DataBase\DB;
use PHPEMS\Lib\DataBase\DBProvider;

/**
 * system_cache 表的数据库存储实现。
 *
 * 表结构使用绝对过期时间 cacheexpiretime=0 表示永不过期；
 * 表名按当前 mysql.default 连接的 tablePrefix 拼接。
 */
final class DatabaseStore implements CacheStoreInterface
{
    private DB $db;
    private string $table;

    public function __construct(?DB $db = null)
    {
        $this->db = $db ?? DBProvider::Create();
        $prefix = preg_replace('/[^A-Za-z0-9_]/', '', (string)$this->db->getConfig('tablePrefix'));
        $this->table = ($prefix ?: '') . 'system_cache';
    }

    public function get(string $key): ?string
    {
        $row = $this->db->fetch(
            "SELECT `cachevalue`, `cacheexpiretime` FROM `{$this->table}` WHERE `cachekey` = ? LIMIT 1",
            [$key]
        );
        if (!$row) {
            return null;
        }

        $expireAt = (int)($row['cacheexpiretime'] ?? 0);
        if ($expireAt > 0 && $expireAt <= time()) {
            $this->forget($key);
            return null;
        }

        return (string)($row['cachevalue'] ?? '');
    }

    public function put(string $key, string $value, int $expireAt, string $group): bool
    {
        $now = time();
        $this->db->execute(
            "INSERT INTO `{$this->table}` (`cachekey`, `cachegroup`, `cachevalue`, `cacheexpiretime`, `cachecreatetime`, `cacheupdatetime`)
             VALUES (?, ?, ?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE
                `cachegroup` = VALUES(`cachegroup`),
                `cachevalue` = VALUES(`cachevalue`),
                `cacheexpiretime` = VALUES(`cacheexpiretime`),
                `cacheupdatetime` = VALUES(`cacheupdatetime`)",
            [$key, $group, $value, $expireAt, $now, $now]
        );

        return true;
    }

    public function forget(string $key): bool
    {
        $this->db->execute("DELETE FROM `{$this->table}` WHERE `cachekey` = ?", [$key]);
        return true;
    }

    public function flushGroup(string $group): int
    {
        return $this->db->execute(
            "DELETE FROM `{$this->table}` WHERE `cachegroup` = ?",
            [$group]
        );
    }

    public function gc(int $limit = 1000): int
    {
        $limit = max(1, min(10000, $limit));
        return $this->db->execute(
            "DELETE FROM `{$this->table}`
             WHERE `cacheexpiretime` > 0 AND `cacheexpiretime` <= ?
             ORDER BY `cacheexpiretime` ASC
             LIMIT {$limit}",
            [time()]
        );
    }
}
