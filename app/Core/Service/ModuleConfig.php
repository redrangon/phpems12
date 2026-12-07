<?php

namespace PHPEMS\App\Core\Service;
use PHPEMS\Lib\Plugin\Module\ModuleConfig as PluginModule;

class ModuleConfig extends PluginModule
{
    protected static string $key = 'core';
    protected static string $name = '核心';
    protected static string $type = 'system';
    protected static int $priority = 0;

    public static function getStyle(string $UA): array
    {
        $UA = match ($UA){
            'phone','master' => $UA,
            default => 'app'
        };
        $css = [
            'app' => [
                [
                    'path' => './resources/styles/css/app/home.css',
                    'weight' => 10
                ]
            ],
            'phone' => [
                [
                    'path' => './resources/styles/css/phone/home.css',
                    'weight' => 10
                ]
            ],
            'master' => []
        ];
        // 基础组件由 Style 的 desktop.base / phone.base 统一注入，本模块无需追加档位
        $js = [
            'app' => [],
            'phone' => [],
            'master' => [],
        ];
        return [
            'css' => $css[$UA],
            'js' => $js[$UA]
        ];
    }

}
