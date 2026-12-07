<?php

namespace PHPEMS\App\User\Service;

class ModuleConfig extends \PHPEMS\Lib\Plugin\Module\ModuleConfig
{
    protected static string $key = 'user';
    protected static string $name = '用户';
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
                    'path' => './resources/styles/css/app/user.css',
                    'weight' => 10
                ],
                [
                    'path' => './resources/styles/css/app/login.css',
                    'weight' => 10
                ]
            ],
            'phone' => [
                [
                    'path' => './resources/styles/css/phone/user.css',
                    'weight' => 10
                ],
                [
                    'path' => './resources/styles/css/phone/login.css',
                    'weight' => 10
                ]
            ],
            'master' => [
                [
                    'path' => './resources/styles/css/master/user.css',
                    'weight' => 10
                ]
            ]
        ];
        // 基础组件由 Style 统一注入；此处只补齐本模块额外需要的档位
        $js = [
            'app' => [
                [
                    'path' => './resources/components/module/desktop.form.js',
                    'weight' => 10,
                    'type' => 'module'
                ]
            ],
            'phone' => [
                [
                    'path' => './resources/components/module/phone.form.js',
                    'weight' => 10,
                    'type' => 'module'
                ]
            ],
            'master' => [],
        ];
        return [
            'css' => $css[$UA],
            'js' => $js[$UA]
        ];
    }
}
