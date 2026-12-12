<?php

namespace PHPEMS\Lib\Migration;

use PHPEMS\Lib\DataBase\DB;

/**
 * 迁移记录表读写。
 *
 * 表名 = 配置表前缀 + system_migration；
 * CLI 首次执行时会自动建表（IF NOT EXISTS），sql/x2_system_migration.sql 是新环境的建表脚本。
 */
final class MigrationRepository
{
    private const TABLE_DDL = "CREATE TABLE IF NOT EXISTS `%s` (
  `migrationid`        int UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '记录ID，自增主键',
  `migrationname`      varchar(191) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '' COMMENT '迁移文件名，含扩展名',
  `migrationscope`     varchar(64)  CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'core' COMMENT '执行范围：core 或 plugin:<插件标识>',
  `migrationbatch`     int UNSIGNED NOT NULL DEFAULT 0 COMMENT '批次号，同一次执行共用',
  `migrationchecksum`  char(64)     CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '' COMMENT '文件内容 sha256',
  `migrationstatus`    tinyint UNSIGNED NOT NULL DEFAULT 0 COMMENT '1执行中 / 2已完成 / 3失败',
  `migrationerror`     text NULL COMMENT '失败摘要',
  `migrationlog`       mediumtext NULL COMMENT '执行语句摘要、跳过原因与耗时',
  `migrationstarttime` int UNSIGNED NOT NULL DEFAULT 0 COMMENT '开始时间',
  `migrationendtime`   int UNSIGNED NOT NULL DEFAULT 0 COMMENT '结束时间',
  PRIMARY KEY (`migrationid`),
  UNIQUE KEY `uk_scope_name` (`migrationscope`,`migrationname`),
  KEY `idx_scope_status` (`migrationscope`,`migrationstatus`),
  KEY `idx_batch` (`migrationbatch`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_520_ci COMMENT='数据库迁移执行记录'";

    private string $table;

    public function __construct(private readonly DB $db)
    {
        $prefix = preg_replace('/[^A-Za-z0-9_]/', '', (string)$db->getConfig('tablePrefix')) ?: '';
        $this->table = $prefix . 'system_migration';
    }

    public function table(): string
    {
        return $this->table;
    }

    public function tableExists(): bool
    {
        $row = $this->db->fetch(
            'SELECT 1 AS ok FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ? LIMIT 1',
            [$this->table]
        );

        return $row !== false && $row !== null;
    }

    public function ensureTable(): void
    {
        if ($this->tableExists()) {
            return;
        }
        $this->db->execute(sprintf(self::TABLE_DDL, $this->table));
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    public function all(?string $scope = null): array
    {
        if (!$this->tableExists()) {
            return [];
        }

        $sql = 'SELECT * FROM `' . $this->table . '`';
        if ($scope === null) {
            return $this->db->fetchAll($sql . ' ORDER BY migrationbatch, migrationid');
        }

        return $this->db->fetchAll(
            $sql . ' WHERE migrationscope = ? ORDER BY migrationbatch, migrationid',
            [$scope]
        );
    }

    /**
     * @return array<string, mixed>|null
     */
    public function find(string $scope, string $name): ?array
    {
        if (!$this->tableExists()) {
            return null;
        }

        $row = $this->db->fetch(
            'SELECT * FROM `' . $this->table . '` WHERE migrationscope = ? AND migrationname = ? LIMIT 1',
            [$scope, $name]
        );

        return $row === false || $row === null ? null : $row;
    }

    public function nextBatch(): int
    {
        $row = $this->db->fetch(
            'SELECT COALESCE(MAX(migrationbatch), 0) AS batch FROM `' . $this->table . '`'
        );

        return (int)($row['batch'] ?? 0) + 1;
    }

    public function begin(string $scope, string $name, string $checksum, int $batch): int
    {
        return $this->db->insertGetId(
            'INSERT INTO `' . $this->table . '`'
            . ' (migrationname, migrationscope, migrationbatch, migrationchecksum, migrationstatus, migrationstarttime)'
            . ' VALUES (?, ?, ?, ?, 1, ?)',
            [$name, $scope, $batch, $checksum, time()]
        );
    }

    public function restart(int $id, string $checksum, int $batch): int
    {
        $this->db->execute(
            'UPDATE `' . $this->table . '` SET migrationstatus = 1, migrationchecksum = ?, migrationbatch = ?,'
            . ' migrationstarttime = ?, migrationendtime = 0, migrationerror = NULL WHERE migrationid = ?',
            [$checksum, $batch, time(), $id]
        );
        return $id;
    }

    public function updateChecksum(int $id, string $checksum): void
    {
        $this->db->execute(
            'UPDATE `' . $this->table . '` SET migrationchecksum = ? WHERE migrationid = ?',
            [$checksum, $id]
        );
    }

    public function done(int $id, string $log): void
    {
        $this->db->execute(
            'UPDATE `' . $this->table . '` SET migrationstatus = 2, migrationendtime = ?, migrationlog = ? WHERE migrationid = ?',
            [time(), $log, $id]
        );
    }

    public function fail(int $id, string $error, string $log): void
    {
        $this->db->execute(
            'UPDATE `' . $this->table . '` SET migrationstatus = 3, migrationendtime = ?, migrationerror = ?, migrationlog = ? WHERE migrationid = ?',
            [time(), mb_substr($error, 0, 1000), mb_substr($log, 0, 4000), $id]
        );
    }
}
