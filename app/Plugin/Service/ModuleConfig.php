<?php

namespace PHPEMS\App\Plugin\Service;

use PHPEMS\Lib\Plugin\Module\ModuleConfig as BaseModuleConfig;

class ModuleConfig extends BaseModuleConfig
{
    protected static string $key = 'plugin';
    protected static string $name = '插件管理';
    protected static string $type = 'system';
    protected static bool $enabled = true;
    protected static string $vendor = 'phpems';
    protected static int $priority = 90;
    protected static array $requires = [];
    protected static ?string $hookRegistrar = null;
    protected static string $version = '1.0.0';
}
