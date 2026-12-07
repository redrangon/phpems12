<?php

namespace PHPEMS\Lib\Plugin\Module;

/**
 * 模块元数据描述。
 *
 * 模块类型只用于标识和后续管理，不参与 Hook 是否执行、路由是否放行等运行时判断。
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
        public readonly string $path
    ) {}

    public function isSystem(): bool
    {
        return $this->type === 'system';
    }

    public function isPlugin(): bool
    {
        return $this->type === 'plugin';
    }
}
