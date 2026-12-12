<?php

namespace PHPEMS\Lib\Migration;

/**
 * 单个迁移文件。
 *
 * 约定：
 * - 文件名必须形如 2026_12_08_103000_create_demo_note.sql，按文件名排序执行；
 * - 一个文件只放一条 SQL 语句，避免分号解析带来的误判；
 * - 表名使用 {{prefix}} 占位符，执行时替换为真实表前缀；
 * - 注释在读取阶段剥离，校验和基于原始文件内容，改注释也会触发漂移告警。
 */
final class MigrationFile
{
    public const NAME_PATTERN = '/^\d{4}_\d{2}_\d{2}_\d{6}_[a-z0-9_]+\.sql$/';

    private function __construct(
        public readonly string $name,
        public readonly string $scope,
        public readonly string $path,
        public readonly string $checksum,
        private readonly string $body
    ) {}

    public static function fromPath(string $path, string $scope): ?self
    {
        $name = basename(str_replace('\\', '/', $path));
        if (!preg_match(self::NAME_PATTERN, $name)) {
            return null;
        }

        $raw = @file_get_contents($path);
        if ($raw === false) {
            return null;
        }

        return new self(
            $name,
            $scope,
            str_replace('\\', '/', $path),
            hash('sha256', $raw),
            self::normalize($raw)
        );
    }

    /**
     * 剥离块注释与整行注释，补全结尾分号，得到单条语句。
     */
    public static function normalize(string $raw): string
    {
        $raw = preg_replace('/\/\*.*?\*\//s', '', $raw) ?? $raw;

        $lines = preg_split("/\r\n|\r|\n/", $raw) ?: [];
        $out = [];
        foreach ($lines as $line) {
            $trim = ltrim($line);
            if (str_starts_with($trim, '--') || str_starts_with($trim, '#')) {
                continue;
            }
            $out[] = $line;
        }

        $sql = trim(implode("\n", $out));
        if ($sql !== '' && !str_ends_with($sql, ';')) {
            $sql .= ';';
        }

        return $sql;
    }

    public function statement(): string
    {
        return $this->body;
    }
}
