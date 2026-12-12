<?php

namespace PHPEMS\App\Demo\Service;

use PHPEMS\Lib\Plugin\Module\ModuleConfig as BaseModuleConfig;

class ModuleConfig extends BaseModuleConfig
{
    protected static string $key = 'demo';
    protected static string $name = '演示插件';
    protected static string $type = 'plugin';
    protected static bool $enabled = true;
    protected static string $vendor = 'phpems';
    protected static int $priority = 80;
    protected static array $requires = [];
    protected static ?string $hookRegistrar = DemoHooks::class;
    protected static string $version = '1.0.0';
    /** 插件自有表（不带前缀），用于启用前校验迁移是否已建表。 */
    protected static array $schemaTables = ['demo_note'];
}
