<?php

namespace PHPEMS\App\Demo\Service;

use PHPEMS\Lib\Plugin\Hook\HookManager;

/**
 * Demo 插件的 Hook 示例。
 *
 * 只演示一个 Filter：给模板数据塞入 demoBanner，不修改业务数据。
 * 注册时统一带 source='demo'，后台 Hook 清单会显示监听器数量。
 */
final class DemoHooks
{
    public static function register(HookManager $manager): void
    {
        $manager->addFilter(
            'template.data',
            [self::class, 'addBanner'],
            10,
            3,
            'demo'
        );
//        $manager->addFilter(
//            'exam.menu.practice',
//            [self::class, 'addExamMenu'],
//            10,
//            3,
//            'demo'
//        );
    }

    public static function addBanner(array $data, array $result = [], ?string $tpl = null): array
    {
        $data['demoBanner'] = '演示插件已启用：Hook source=demo，模板=' . ($tpl ?: 'unknown');
        return $data;
    }

    public static function addExamMenu(array $data,array $args): array
    {
        $data[] = [
            'key' => 'demo',
            'label' => '演示',
            'icon' => ['app' => 'edit', 'phone' => 'edit'],
            'href' => [
                'app' => 'index.php/exam/app/exercise/page',
                'phone' => 'index.php/exam/phone/exercise/page',
            ],
            'order' => ['app' => 10, 'phone' => 10],
            'disabled' => false,
        ];
        return $data;
    }
}
