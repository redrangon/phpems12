<?php

namespace PHPEMS\App\Discuss\Service;

use PHPEMS\Lib\Plugin\Module\ModuleConfig as BaseModuleConfig;

class ModuleConfig extends BaseModuleConfig
{
    protected static string $key = 'discuss';
    protected static string $name = '课后练习讨论';
    protected static string $type = 'plugin';
    protected static bool $enabled = true;
    protected static string $vendor = 'phpems';
    protected static int $priority = 90;
    protected static array $requires = [];
    protected static ?string $hookRegistrar = DiscussHooks::class;
    protected static string $version = '1.0.0';
    protected static string $adminEntry = 'discuss/master/index';
    // 表名与插件标识保持一致。
    protected static array $schemaTables = [
        'discuss_post',
        'discuss_audit',
    ];

    public static function getStyle(string $UA): array
    {
        if ($UA !== 'master') {
            return ['css' => [], 'js' => []];
        }

        $file = __DIR__ . '/../Styles/css/admin.css';
        $version = is_file($file) ? (string)filemtime($file) : '1.0.0';
        return [
            'css' => [
                [
                    'path' => './app/Discuss/Styles/css/admin.css?v=' . $version,
                    'weight' => 20,
                ],
            ],
            'js' => [],
        ];
    }
}
