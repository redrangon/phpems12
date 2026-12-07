<?php

namespace PHPEMS\App\Content\Service;

class ModuleConfig extends \PHPEMS\Lib\Plugin\Module\ModuleConfig
{
    protected static string $key = 'content';
    protected static string $name = '内容';
    protected static string $type = 'system';

    public static function getStyle(string $UA): array
    {
        $UA = match ($UA){
            'phone','master' => $UA,
            default => 'app'
        };
        $css = [
            'app' => [
                [
                    'path' => './resources/styles/css/app/content.css',
                    'weight' => 10
                ]
            ],
            'phone' => [
                [
                    'path' => './resources/styles/css/phone/content.css',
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
