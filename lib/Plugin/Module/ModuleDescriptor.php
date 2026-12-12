<?php

namespace PHPEMS\Lib\Plugin\Module;

/**
 * 模块元数据描述。
 *
 * type=system 是系统模块；其他非空 type 都视为插件。
 * 插件是否可运行由 ModuleRegistry/ModuleStatus 根据 system_app.appstatus 决定。
 * adminEntry 是插件后台入口路由段，例如 demo/master，空串表示按约定推导。
 */
final class ModuleDescriptor
{
    public function __construct(
        public readonly string $key,
        public readonly string $name,
        public readonly string $type,
        public readonly bool $enabled,
        public readonly string $vendor,
        public readonly int $priority,
        public readonly array $requires,
        public readonly ?string $hookRegistrar,
        public readonly string $version,
        public readonly string $path,
        public readonly string $adminEntry = '',
        /** 插件声明的数据库表（不带表前缀）。 */
        public readonly array $schemaTables = []
    ) {}

    public function isSystem(): bool
    {
        return $this->type === 'system';
    }

    public function isPlugin(): bool
    {
        return !$this->isSystem();
    }

    /**
     * 缓存用元数据。只保存相对目录名和管理入口，不保存绝对路径。
     *
     * @return array<string, mixed>
     */
    public function toArray(): array
    {
        return [
            'key' => $this->key,
            'name' => $this->name,
            'type' => $this->type,
            'enabled' => $this->enabled,
            'vendor' => $this->vendor,
            'priority' => $this->priority,
            'requires' => $this->requires,
            'hookRegistrar' => $this->hookRegistrar,
            'version' => $this->version,
            'dir' => basename(str_replace('\\', '/', $this->path)),
            'adminEntry' => $this->adminEntry,
            'schemaTables' => $this->schemaTables,
        ];
    }

    /**
     * @param array<string, mixed> $data
     */
    public static function fromArray(array $data): ?self
    {
        $key = strtolower(trim((string)($data['key'] ?? '')));
        $dir = trim((string)($data['dir'] ?? ''));
        if ($key === '' || !preg_match('/^[a-z][a-z0-9_]*$/', $key)) {
            return null;
        }
        if ($dir === '' || !preg_match('/^[A-Za-z0-9_]+$/', $dir)) {
            return null;
        }

        $type = strtolower(trim((string)($data['type'] ?? 'system')));
        if ($type === '') {
            $type = 'system';
        }
        $requires = is_array($data['requires'] ?? null)
            ? array_values(array_map('strval', $data['requires']))
            : [];
        $hookRegistrar = $data['hookRegistrar'] ?? null;
        if (!is_string($hookRegistrar) || $hookRegistrar === '') {
            $hookRegistrar = null;
        }
        $adminEntry = strtolower(trim((string)($data['adminEntry'] ?? '')));
        if ($adminEntry !== '' && !preg_match('/^' . preg_quote($key, '/') . '(?:\/[a-z0-9_]+){1,2}$/', $adminEntry)) {
            $adminEntry = '';
        }

        $root = defined('PEPATH') ? PEPATH : dirname(__DIR__, 3);

        $schemaTables = [];
        foreach ((array)($data['schemaTables'] ?? []) as $table) {
            $table = trim((string)$table);
            if ($table !== '' && preg_match('/^[A-Za-z0-9_]+$/', $table)) {
                $schemaTables[] = $table;
            }
        }

        return new self(
            $key,
            (string)($data['name'] ?? $dir),
            $type,
            (bool)($data['enabled'] ?? ($type === 'system')),
            (string)($data['vendor'] ?? 'phpems'),
            (int)($data['priority'] ?? 10),
            $requires,
            $hookRegistrar,
            (string)($data['version'] ?? ''),
            rtrim($root, '/\\') . '/app/' . $dir,
            $adminEntry,
            $schemaTables
        );
    }
}
