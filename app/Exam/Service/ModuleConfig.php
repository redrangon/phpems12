<?php

namespace PHPEMS\App\Exam\Service;

class ModuleConfig extends \PHPEMS\Lib\Plugin\Module\ModuleConfig
{
    protected static string $key = 'exam';
    protected static string $name = '考试';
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
                    'path' => './resources/styles/css/app/exam.css',
                    'weight' => 10
                ],
                [
                    'path' => './resources/videojs/video-js.css',
                    'weight' => 10
                ]
            ],
            'phone' => [
                [
                    'path' => './resources/styles/css/phone/exam.css',
                    'weight' => 10
                ],
                [
                    'path' => './resources/styles/css/phone/catalog.css',
                    'weight' => 10
                ]
            ],
            'master' => []
        ];
        // 基础组件由 Style 统一注入；此处只补齐本模块额外需要的档位
        $js = [
            'app' => [
                [
                    'path' => './resources/components/module/desktop.form.js',
                    'weight' => 10,
                    'type' => 'module'
                ],
                [
                    'path' => './resources/components/module/desktop.data.js',
                    'weight' => 11,
                    'type' => 'module'
                ],
                [
                    'path' => './resources/components/base/pe-camera.js',
                    'weight' => 10,
                    'type' => 'module'
                ]
            ],
            'phone' => [
                [
                    'path' => './resources/components/module/phone.form.js',
                    'weight' => 10,
                    'type' => 'module'
                ],
                [
                    'path' => './resources/components/base/pe-camera.js',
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
