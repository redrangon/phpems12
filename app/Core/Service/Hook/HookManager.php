<?php

namespace PHPEMS\App\Core\Service\Hook;
use PHPEMS\Lib\Plugin\Hook\HookManager as PluginHook;
final class HookManager
{
    public static function register(PluginHook $manager): void
    {
//        $manager->addAction(
//            'core.boot.after',
//            static function (PluginHook $hookManager): void {
//                // 这里做启动后的轻量初始化
//            },
//            10,
//            1,
//            'core'
//        );

//        $manager->addFilter(
//            'template.data',
//            static function (array $data, array $payload): array {
//                $data['style'] = DI('style.default')->add;
//                return $data;
//            },
//            10,
//            2,
//            'core'
//        );
    }
}