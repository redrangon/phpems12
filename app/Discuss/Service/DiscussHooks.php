<?php

namespace PHPEMS\App\Discuss\Service;

use PHPEMS\Lib\Plugin\Hook\HookManager;

/**
 * 课后练习讨论插件的页面资源注入。
 *
 * 讨论区只挂在 PC 端 Exercise_paper 的答案区，不接入正式考试。
 */
final class DiscussHooks
{
    public static function register(HookManager $manager): void
    {
        $manager->addFilter(
            'template.data',
            [self::class, 'injectAssets'],
            20,
            3,
            'discuss'
        );
    }

    /**
     * 只给试题练习页注入插件 CSS/JS，停用插件时 Hook 根本不会注册。
     */
    public static function injectAssets(array $data, array $result = [], ?string $tpl = null): array
    {
        if ($tpl !== 'Exercise_paper') {
            return $data;
        }

        if (isset($data['style']) && is_array($data['style'])) {
            $cssFile = __DIR__ . '/../Styles/css/app.css';
            $jsFile = __DIR__ . '/../Styles/js/discuss.js';
            $cssVersion = is_file($cssFile) ? (string)filemtime($cssFile) : '1.0.0';
            $jsVersion = is_file($jsFile) ? (string)filemtime($jsFile) : '1.0.0';
            $data['style']['css'] = (string)($data['style']['css'] ?? '')
                . '<link rel="stylesheet" href="./app/Discuss/Styles/css/app.css?v=' . $cssVersion . '" />' . "\n";
            $data['style']['js'] = (string)($data['style']['js'] ?? '')
                . '<script type="module" src="./app/Discuss/Styles/js/discuss.js?v=' . $jsVersion . '"></script>' . "\n";
        }

        $data['discuss'] = [
            'enabled' => true,
            'apiBase' => 'index.php/discuss/app/discuss',
            'reviewText' => '留言提交后需审核通过才会对其他人展示',
        ];

        return $data;
    }
}
