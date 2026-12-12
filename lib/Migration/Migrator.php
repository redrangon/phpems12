<?php

namespace PHPEMS\Lib\Migration;

use PHPEMS\Lib\Cache\Cache;
use PHPEMS\Lib\DataBase\DB;
use PHPEMS\Lib\Plugin\Module\ModuleRegistry;
use Throwable;

/**
 * 数据库迁移执行器。
 *
 * 规则：
 * - 一个迁移文件只包含一条语句，按文件名升序执行；
 * - 表名必须使用 {{prefix}} 占位符，禁止硬编码前缀；
 * - 只允许 CREATE TABLE / CREATE INDEX / ALTER TABLE ADD / INSERT 等可审查语句；
 * - DDL 在 MySQL 中隐式提交，失败无法回滚，因此依靠幂等语句和前置检查保证可重跑；
 * - 已执行文件内容变化视为漂移，默认拒绝执行，必须 --force 确认。
 */
final class Migrator
{
    public const CORE_SCOPE = 'core';
    public const BASELINE_NAME = '0000_00_00_000000_baseline';

    private const LOCK_NAME = 'compe12:migrate';
    private const LOCK_TIMEOUT = 10;
    private const RUNNING_TIMEOUT = 600;

    private MigrationRepository $repository;

    public function __construct(private readonly DB $db, private readonly string $root)
    {
        $this->repository = new MigrationRepository($db);
    }

    /**
     * 收集待管理迁移文件，按“core 优先、同组按文件名”排序。
     *
     * @return MigrationFile[]
     */
    public function files(?string $scope = null): array
    {
        $files = [];

        if ($scope === null || $scope === self::CORE_SCOPE) {
            foreach (glob($this->root . '/sql/migrations/*.sql') ?: [] as $path) {
                $file = MigrationFile::fromPath($path, self::CORE_SCOPE);
                if ($file !== null) {
                    $files[] = $file;
                }
            }
        }

        foreach ($this->pluginScopes($scope) as $key => $dir) {
            foreach (glob($dir . '/*.sql') ?: [] as $path) {
                $file = MigrationFile::fromPath($path, 'plugin:' . $key);
                if ($file !== null) {
                    $files[] = $file;
                }
            }
        }

        usort($files, static function (MigrationFile $a, MigrationFile $b): int {
            $left = ($a->scope === self::CORE_SCOPE ? '0' : '1') . '/' . $a->scope . '/' . $a->name;
            $right = ($b->scope === self::CORE_SCOPE ? '0' : '1') . '/' . $b->scope . '/' . $b->name;

            return strcmp($left, $right);
        });

        return $files;
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    public function status(?string $scope = null): array
    {
        $this->repository->ensureTable();

        $rows = $this->repository->all($scope);
        $map = [];
        foreach ($rows as $row) {
            $map[$row['migrationscope'] . '/' . $row['migrationname']] = $row;
        }

        $items = [];
        foreach ($this->files($scope) as $file) {
            $key = $file->scope . '/' . $file->name;
            $row = $map[$key] ?? null;
            $status = $row === null ? 0 : (int)$row['migrationstatus'];
            $items[$key] = [
                'scope' => $file->scope,
                'name' => $file->name,
                'status' => $status,
                'appliedat' => $row === null ? 0 : (int)$row['migrationendtime'],
                'startedat' => $row === null ? 0 : (int)$row['migrationstarttime'],
                'drift' => $status === 2 && (string)$row['migrationchecksum'] !== $file->checksum,
                'orphan' => false,
            ];
        }

        foreach ($rows as $row) {
            $key = $row['migrationscope'] . '/' . $row['migrationname'];
            if (isset($items[$key]) || $row['migrationname'] === self::BASELINE_NAME) {
                continue;
            }
            $items[$key] = [
                'scope' => $row['migrationscope'],
                'name' => $row['migrationname'],
                'status' => (int)$row['migrationstatus'],
                'appliedat' => (int)$row['migrationendtime'],
                'startedat' => (int)$row['migrationstarttime'],
                'drift' => false,
                'orphan' => true,
            ];
        }

        return array_values($items);
    }

    /**
     * 执行迁移。
     *
     * @return array<string, mixed>
     */
    public function migrate(?string $scope = null, bool $pretend = false, bool $retry = false, bool $force = false): array
    {
        $this->repository->ensureTable();

        $locked = false;
        if (!$pretend) {
            $locked = $this->lock();
            if (!$locked) {
                throw new MigrationException('无法获取迁移锁，可能有其他迁移进程正在执行');
            }
        }

        try {
            $rows = $this->repository->all($scope);
            $map = [];
            foreach ($rows as $row) {
                $map[$row['migrationscope'] . '/' . $row['migrationname']] = $row;
            }

            foreach ($rows as $row) {
                $status = (int)$row['migrationstatus'];
                $key = $row['migrationscope'] . '/' . $row['migrationname'];
                if ($status === 1 && !$retry) {
                    throw new MigrationException('存在执行中的迁移，确认没有其他进程后使用 --retry 重跑：' . $key);
                }
                if ($status === 3 && !$retry) {
                    throw new MigrationException('存在失败的迁移，修复后使用 --retry 重跑：' . $key);
                }
            }

            $files = $this->files($scope);
            foreach ($files as $file) {
                $row = $map[$file->scope . '/' . $file->name] ?? null;
                if ($row === null || (int)$row['migrationstatus'] !== 2) {
                    continue;
                }
                if ((string)$row['migrationchecksum'] === $file->checksum) {
                    continue;
                }
                if (!$force) {
                    throw new MigrationException(
                        '迁移文件内容与已执行记录不一致：' . $file->scope . '/' . $file->name
                        . '（确认只改注释或格式后使用 --force）'
                    );
                }
                if (!$pretend) {
                    $this->repository->updateChecksum((int)$row['migrationid'], $file->checksum);
                    $this->log('checksum.forced', $file);
                }
            }

            $batch = $this->repository->nextBatch();
            $executed = [];
            $skipped = [];
            $preview = [];

            foreach ($files as $file) {
                $key = $file->scope . '/' . $file->name;
                $row = $map[$key] ?? null;
                if ($row !== null && (int)$row['migrationstatus'] === 2) {
                    continue;
                }

                $statement = $this->compile($file);
                $pre = $this->precheck($statement);

                if ($pretend) {
                    $preview[] = [
                        'scope' => $file->scope,
                        'name' => $file->name,
                        'action' => $pre['skip'] ? 'skip' : 'run',
                        'reason' => $pre['reason'],
                        'statement' => $statement,
                    ];
                    continue;
                }

                $id = $row === null
                    ? $this->repository->begin($file->scope, $file->name, $file->checksum, $batch)
                    : $this->repository->restart((int)$row['migrationid'], $file->checksum, $batch);

                if ($pre['skip']) {
                    $this->repository->done($id, '[skipped] ' . $pre['reason'] . "\n" . $statement);
                    $skipped[] = ['scope' => $file->scope, 'name' => $file->name, 'reason' => $pre['reason']];
                    continue;
                }

                $start = microtime(true);
                try {
                    $this->db->execute($statement);
                } catch (Throwable $e) {
                    $this->repository->fail($id, $e->getMessage(), $statement);
                    throw new MigrationException('迁移执行失败：' . $key . '：' . $e->getMessage(), 0, $e);
                }

                $cost = (int)round((microtime(true) - $start) * 1000);
                $this->repository->done($id, 'ok ' . $cost . "ms\n" . $statement);
                $executed[] = ['scope' => $file->scope, 'name' => $file->name, 'ms' => $cost];
                $this->log('migrate', $file, ['batch' => $batch, 'ms' => $cost]);
            }

            if (!$pretend) {
                Cache::forget('plugin.module.discovery.v3');
                ModuleRegistry::reset();
            }

            return [
                'batch' => $batch,
                'executed' => $executed,
                'skipped' => $skipped,
                'preview' => $preview,
            ];
        } finally {
            if ($locked) {
                $this->unlock();
            }
        }
    }

    /**
     * 标记现有库结构为基线，后续迁移都排在其后。
     *
     * @return array<string, mixed>
     */
    public function baseline(): array
    {
        $this->repository->ensureTable();

        $tables = $this->tableNames();
        $checksum = hash('sha256', implode("\n", $tables));

        $existing = $this->repository->find(self::CORE_SCOPE, self::BASELINE_NAME);
        if ($existing !== null) {
            return [
                'created' => false,
                'tables' => count($tables),
                'checksum' => (string)$existing['migrationchecksum'],
                'time' => (int)$existing['migrationendtime'],
            ];
        }

        $batch = $this->repository->nextBatch();
        $id = $this->repository->begin(self::CORE_SCOPE, self::BASELINE_NAME, $checksum, $batch);
        $this->repository->done($id, 'baseline tables=' . count($tables) . "\n" . implode("\n", $tables));

        return [
            'created' => true,
            'tables' => count($tables),
            'checksum' => $checksum,
            'batch' => $batch,
        ];
    }

    /**
     * 检查漂移、孤儿记录、失败/卡住记录以及插件缺表。
     *
     * @return array<int, array<string, mixed>>
     */
    public function verify(?string $scope = null): array
    {
        $this->repository->ensureTable();

        $issues = [];
        foreach ($this->status($scope) as $item) {
            $key = $item['scope'] . '/' . $item['name'];
            if ($item['drift']) {
                $issues[] = ['type' => 'checksum', 'key' => $key, 'message' => '文件内容与执行记录不一致'];
            }
            if ($item['orphan']) {
                $issues[] = ['type' => 'orphan', 'key' => $key, 'message' => '有执行记录但文件已不存在'];
            }
            if ((int)$item['status'] === 3) {
                $issues[] = ['type' => 'failed', 'key' => $key, 'message' => '上次执行失败，等待人工处理'];
            }
            if ((int)$item['status'] === 1 && time() - (int)$item['startedat'] > self::RUNNING_TIMEOUT) {
                $issues[] = ['type' => 'stuck', 'key' => $key, 'message' => '长时间停留在执行中状态'];
            }
        }

        foreach ($this->pluginScopes($scope) as $key => $dir) {
            $module = ModuleRegistry::find($key);
            if ($module === null) {
                continue;
            }
            foreach ($module->schemaTables as $table) {
                $table = trim((string)$table);
                if ($table === '' || !preg_match('/^[A-Za-z0-9_]+$/', $table)) {
                    continue;
                }
                if (!$this->tableExists($this->prefix() . $table)) {
                    $issues[] = [
                        'type' => 'schema',
                        'key' => 'plugin:' . $key,
                        'message' => '声明表缺失：' . $this->prefix() . $table,
                    ];
                }
            }
        }

        return $issues;
    }

    /**
     * 校验并编译迁移语句：占位符替换、语句白名单、插件表前缀限制。
     */
    public function compile(MigrationFile $file): string
    {
        $raw = $file->statement();
        if ($raw === '') {
            throw new MigrationException('迁移文件为空：' . $file->scope . '/' . $file->name);
        }

        $needsPrefix = preg_match('/CREATE\s+TABLE|ALTER\s+TABLE|CREATE\s+(?:UNIQUE\s+)?INDEX|INSERT\s+(?:IGNORE\s+)?INTO/i', $raw) === 1;
        if ($needsPrefix && !str_contains($raw, '{{prefix}}')) {
            throw new MigrationException('迁移文件必须使用 {{prefix}} 占位符：' . $file->scope . '/' . $file->name);
        }

        $sql = str_replace('{{prefix}}', $this->prefix(), $raw);

        if (preg_match('/\b(DROP|TRUNCATE|DELETE|UPDATE|REPLACE|RENAME|GRANT|REVOKE|PROCEDURE|TRIGGER|VIEW|FOREIGN\s+KEY|PARTITION)\b/i', $sql) === 1) {
            throw new MigrationException('迁移包含禁止语句：' . $file->scope . '/' . $file->name);
        }

        if (preg_match('/^(SET\s+NAMES|CREATE\s+TABLE|CREATE\s+(?:UNIQUE\s+)?INDEX|ALTER\s+TABLE|INSERT\s+(?:IGNORE\s+)?INTO)/i', $sql) !== 1) {
            throw new MigrationException('迁移语句不在允许范围内：' . $file->scope . '/' . $file->name);
        }

        if ($file->scope !== self::CORE_SCOPE) {
            $key = strtolower(substr($file->scope, strlen('plugin:')));
            $required = strtolower($this->prefix() . $key . '_');
            foreach ($this->tables($sql) as $table) {
                if (!str_starts_with(strtolower($table), $required)) {
                    throw new MigrationException(
                        '插件迁移只能操作 ' . $this->prefix() . $key . '_ 前缀的表：' . $table
                    );
                }
            }
        }

        return $sql;
    }

    /**
     * 插件迁移目录，key 为插件标识。
     *
     * @return array<string, string>
     */
    private function pluginScopes(?string $scope): array
    {
        $out = [];
        if ($scope === self::CORE_SCOPE) {
            return $out;
        }

        foreach (glob($this->root . '/app/*/Database/Migrations', GLOB_ONLYDIR) ?: [] as $dir) {
            $key = strtolower(basename(dirname(dirname($dir))));
            if (!preg_match('/^[a-z][a-z0-9_]*$/', $key)) {
                continue;
            }
            if ($scope !== null && $scope !== 'plugin:' . $key) {
                continue;
            }
            $out[$key] = $dir;
        }

        return $out;
    }

    private function prefix(): string
    {
        $prefix = (string)$this->db->getConfig('tablePrefix');

        return preg_replace('/[^A-Za-z0-9_]/', '', $prefix) ?: '';
    }

    /**
     * 提取语句涉及的物理表名。
     *
     * @return array<int, string>
     */
    private function tables(string $sql): array
    {
        $pattern = '/(?:CREATE\s+TABLE(?:\s+IF\s+NOT\s+EXISTS)?|ALTER\s+TABLE'
            . '|CREATE\s+(?:UNIQUE\s+)?INDEX\s+`?[A-Za-z0-9_]+`?\s+ON'
            . '|INSERT\s+(?:IGNORE\s+)?INTO)\s+`?([A-Za-z0-9_]+)`?/i';
        preg_match_all($pattern, $sql, $matches);

        return array_values(array_unique($matches[1] ?? []));
    }

    /**
     * 单条语句前置检查：列或索引已存在时跳过，避免重复执行报错。
     *
     * @return array{skip: bool, reason: string}
     */
    private function precheck(string $sql): array
    {
        if (
            preg_match('/^ALTER\s+TABLE\s+`?([A-Za-z0-9_]+)`?\s+ADD\s+(?:COLUMN\s+)?`?([A-Za-z0-9_]+)`?/i', $sql, $m) === 1
            && !in_array(strtoupper($m[2]), ['INDEX', 'KEY', 'UNIQUE', 'PRIMARY', 'CONSTRAINT', 'FULLTEXT', 'SPATIAL'], true)
        ) {
            if ($this->columnExists($m[1], $m[2])) {
                return ['skip' => true, 'reason' => '列已存在：' . $m[1] . '.' . $m[2]];
            }

            return ['skip' => false, 'reason' => ''];
        }

        if (preg_match('/^ALTER\s+TABLE\s+`?([A-Za-z0-9_]+)`?\s+ADD\s+(?:UNIQUE\s+|FULLTEXT\s+|SPATIAL\s+)?(?:INDEX|KEY)\s+`?([A-Za-z0-9_]+)`?/i', $sql, $m) === 1) {
            if ($this->indexExists($m[1], $m[2])) {
                return ['skip' => true, 'reason' => '索引已存在：' . $m[1] . '.' . $m[2]];
            }

            return ['skip' => false, 'reason' => ''];
        }

        if (preg_match('/^CREATE\s+(?:UNIQUE\s+)?INDEX\s+`?([A-Za-z0-9_]+)`?\s+ON\s+`?([A-Za-z0-9_]+)`?/i', $sql, $m) === 1) {
            if ($this->indexExists($m[2], $m[1])) {
                return ['skip' => true, 'reason' => '索引已存在：' . $m[2] . '.' . $m[1]];
            }
        }

        return ['skip' => false, 'reason' => ''];
    }

    private function columnExists(string $table, string $column): bool
    {
        $row = $this->db->fetch(
            'SELECT 1 AS ok FROM information_schema.columns'
            . ' WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ? LIMIT 1',
            [$table, $column]
        );

        return $row !== false && $row !== null;
    }

    private function indexExists(string $table, string $index): bool
    {
        $row = $this->db->fetch(
            'SELECT 1 AS ok FROM information_schema.statistics'
            . ' WHERE table_schema = DATABASE() AND table_name = ? AND index_name = ? LIMIT 1',
            [$table, $index]
        );

        return $row !== false && $row !== null;
    }

    private function tableExists(string $table): bool
    {
        $row = $this->db->fetch(
            'SELECT 1 AS ok FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ? LIMIT 1',
            [$table]
        );

        return $row !== false && $row !== null;
    }

    /**
     * @return array<int, string>
     */
    private function tableNames(): array
    {
        $rows = $this->db->fetchAll('SHOW TABLES');
        $names = [];
        foreach ($rows as $row) {
            $names[] = (string)current($row);
        }
        sort($names);

        return $names;
    }

    private function lock(): bool
    {
        $row = $this->db->fetch('SELECT GET_LOCK(?, ?) AS locked', [self::LOCK_NAME, self::LOCK_TIMEOUT]);

        return (int)($row['locked'] ?? 0) === 1;
    }

    private function unlock(): void
    {
        try {
            $this->db->fetch('SELECT RELEASE_LOCK(?) AS released', [self::LOCK_NAME]);
        } catch (Throwable) {
            // 连接已断开时锁会随会话释放，忽略即可。
        }
    }

    private function log(string $action, MigrationFile $file, array $context = []): void
    {
        $payload = [
            'time' => date('Y-m-d H:i:s'),
            'action' => $action,
            'scope' => $file->scope,
            'name' => $file->name,
            'batch' => $context['batch'] ?? 0,
            'ms' => $context['ms'] ?? 0,
            'user' => getenv('USERNAME') ?: (getenv('USER') ?: ''),
        ];

        @file_put_contents(
            $this->root . '/storage/logs/migration.log',
            json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . "\n",
            FILE_APPEND
        );
    }
}
