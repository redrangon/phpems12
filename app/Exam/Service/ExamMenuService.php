<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Plugin\Hook\Hook;
use Throwable;

/**
 * 考试模块菜单构建。
 *
 * 练习菜单（课后练习、模拟考试、考试记录等）由 PC / 手机共用一份定义，
 * 各项的 icon / href / order 支持按平台映射；插件可通过 exam.menu.practice 过滤器追加项。
 *
 * 正式考试菜单单独构建，不挂插件过滤器，避免考试期间被注入额外入口。
 */
class ExamMenuService
{
    public const PLATFORM_APP = 'app';
    public const PLATFORM_PHONE = 'phone';

    /**
     * 练习中心菜单（PC / 手机共用定义，按平台解析展示字段）
     */
    public static function practice(string $active = 'homework',int $model = 0, ?string $platform = null): array
    {
        $platform = self::platform($platform);
        $items = self::resolveItems(self::practiceItems($model), $platform);
        // Trigger: exam.menu.practice（练习中心菜单扩展点；正式考试菜单不触发）
        $filtered = Hook::applyFilters('exam.menu.practice', $items, [
            'platform' => $platform,
            'active' => $active,
            'user' => self::user(),
        ]);
        if (!is_array($filtered)) {
            self::log('exam.menu.practice 返回值不是数组，已回退到内置菜单');
            $filtered = $items;
        }
        return self::normalize($filtered, $platform, $active);
    }

    /**
     * 正式考试菜单：只包含系统内置项，不执行插件过滤器。
     */
    public static function formal(string $active = 'exam', ?string $platform = null): array
    {
        $platform = self::platform($platform);
        $items = self::resolveItems(self::formalItems(), $platform);
        return self::normalize($items, $platform, $active);
    }

    /**
     * 练习中心菜单定义：label 两端必须一致，icon/href/order 可写成单值或平台映射。
     */
    private static function practiceItems(int $model = 0): array
    {
        $items = [
            [
                'key' => 'exercise',
                'label' => '课后练习',
                'icon' => ['app' => 'edit', 'phone' => 'edit'],
                'href' => [
                    'app' => 'index.php/exam/app/exercise/page',
                    'phone' => 'index.php/exam/phone/exercise/page',
                ],
                'order' => ['app' => 10, 'phone' => 10],
                'disabled' => false,
            ],
            [
                'key' => 'drill',
                'label' => '强化训练',
                'icon' => ['app' => 'thumb-up', 'phone' => 'thumb-up'],
                'href' => [
                    'app' => 'index.php/exam/app/drill/index',
                    'phone' => 'index.php/exam/phone/drill/index',
                ],
                'order' => ['app' => 20, 'phone' => 20],
                'disabled' => false,
            ],
            [
                'key' => 'mock',
                'label' => '模拟考试',
                'icon' => ['app' => 'time', 'phone' => 'time'],
                'href' => [
                    'app' => 'index.php/exam/app/mock',
                    'phone' => 'index.php/exam/phone/mock',
                ],
                'order' => ['app' => 30, 'phone' => 30],
                'disabled' => false,
            ],
            [
                'key' => 'history',
                'label' => '考试记录',
                'icon' => ['app' => 'calendar', 'phone' => 'calendar'],
                'href' => [
                    'app' => 'index.php/exam/app/history',
                    'phone' => 'index.php/exam/phone/history',
                ],
                'order' => ['app' => 40, 'phone' => 40],
                'disabled' => false,
            ],
            [
                'key' => 'favorite',
                'label' => '习题收藏',
                'icon' => ['app' => 'star', 'phone' => 'star'],
                'href' => [
                    'app' => 'index.php/exam/app/favor/index',
                    'phone' => 'index.php/exam/phone/favor/index',
                ],
                'order' => ['app' => 50, 'phone' => 50],
                'disabled' => false,
            ],
            [
                'key' => 'wrong',
                'label' => '错题本',
                'icon' => ['app' => 'refresh', 'phone' => 'refresh'],
                'href' => [
                    'app' => 'index.php/exam/app/wrong/index',
                    'phone' => 'index.php/exam/phone/wrong/index',
                ],
                'order' => ['app' => 60, 'phone' => 60],
                'disabled' => false,
            ],
        ];
        if(!$model)$items[] = [
            'key' => 'question',
            'label' => '全部试题',
            'icon' => ['app' => 'folder', 'phone' => 'folder'],
            'href' => [
                'app' => 'index.php/exam/app/question',
                'phone' => 'index.php/exam/phone/question',
            ],
            'order' => ['app' => 70, 'phone' => 70],
            'disabled' => false,
        ];
        return $items;
    }

    /**
     * 正式考试菜单定义：练习中心入口不在正式考试出现，插件也不能追加。
     */
    private static function formalItems(): array
    {
        return [
            [
                'key' => 'exam',
                'label' => '正式考试',
                'icon' => ['app' => 'edit', 'phone' => 'edit'],
                'href' => [
                    'app' => 'index.php/exam/app/exam',
                    'phone' => 'index.php/exam/phone/exam',
                ],
                'order' => ['app' => 10, 'phone' => 10],
                'disabled' => false,
            ],
            [
                'key' => 'history',
                'label' => '考试记录',
                'icon' => ['app' => 'calendar', 'phone' => 'calendar'],
                'href' => [
                    'app' => 'index.php/exam/app/history?examType=2',
                    'phone' => 'index.php/exam/phone/history?examType=2',
                ],
                'order' => ['app' => 20, 'phone' => 20],
                'disabled' => false,
            ],
        ];
    }

    /**
     * 把 icon / href / order 的平台映射解析成当前平台的值。
     *
     * @return array<int, array<string, mixed>>
     */
    private static function resolveItems(array $items, string $platform): array
    {
        $resolved = [];
        foreach ($items as $item) {
            if (!is_array($item)) {
                self::log('菜单项不是数组，已跳过');
                continue;
            }
            $item = self::resolvePlatformFields($item, $platform);
            if ($item !== null) {
                $resolved[] = $item;
            }
        }
        return $resolved;
    }

    private static function resolvePlatformFields(array $item, string $platform): ?array
    {
        foreach (['icon', 'href', 'order'] as $field) {
            if (!array_key_exists($field, $item)) {
                continue;
            }
            $value = $item[$field];
            if (!is_array($value)) {
                continue;
            }
            if (!array_key_exists($platform, $value)) {
                self::log('菜单项 ' . (string)($item['key'] ?? '') . ' 缺少平台字段：' . $field . '/' . $platform);
                return null;
            }
            $item[$field] = $value[$platform];
        }
        return $item;
    }

    /**
     * 校验、去重、按当前平台 order 排序并重新计算 active。
     *
     * @return array<int, array<string, mixed>>
     */
    private static function normalize(array $items, string $platform, string $active): array
    {
        $normalized = [];
        $keys = [];

        foreach ($items as $item) {
            if (!is_array($item)) {
                continue;
            }
            $item = self::resolvePlatformFields($item, $platform);
            if ($item === null) {
                continue;
            }

            if (
                isset($item['platforms'])
                && is_array($item['platforms'])
                && !in_array($platform, $item['platforms'], true)
            ) {
                continue;
            }

            $key = trim((string)($item['key'] ?? ''));
            $label = trim((string)($item['label'] ?? ''));
            if ($key === '' || $label === '') {
                self::log('菜单项缺少 key 或 label，已跳过');
                continue;
            }
            if (isset($keys[$key])) {
                self::log('菜单项 key 重复，已跳过：' . $key);
                continue;
            }

            $disabled = !empty($item['disabled']);
            $href = trim((string)($item['href'] ?? ''));
            if (!$disabled && $href === '') {
                self::log('菜单项缺少 href，已跳过：' . $key);
                continue;
            }
            if ($href !== '' && !self::safeHref($href)) {
                self::log('菜单项 href 不合法，已跳过：' . $key);
                continue;
            }

            $icon = trim((string)($item['icon'] ?? ''));
            if ($icon === '' || preg_match('/^[a-z0-9_-]+$/i', $icon) !== 1) {
                $icon = 'circle';
            }

            $keys[$key] = true;
            $normalized[] = [
                'key' => $key,
                'label' => $label,
                'icon' => $icon,
                'href' => $disabled ? '' : $href,
                'order' => (int)($item['order'] ?? 50),
                'disabled' => $disabled,
                'active' => false,
            ];
        }

        $indexed = [];
        foreach ($normalized as $index => $item) {
            $item['_seq'] = $index;
            $indexed[] = $item;
        }
        usort($indexed, static function (array $a, array $b): int {
            return ($a['order'] <=> $b['order']) ?: ($a['_seq'] <=> $b['_seq']);
        });

        $result = [];
        foreach ($indexed as $item) {
            unset($item['_seq']);
            $item['active'] = !$item['disabled'] && $item['key'] === $active;
            $result[] = $item;
        }
        return $result;
    }

    private static function safeHref(string $href): bool
    {
        $href = trim($href);
        if ($href === '') {
            return true;
        }
        return preg_match('#^(?:index\.php/|/|https?://)#i', $href) === 1;
    }

    private static function platform(?string $platform): string
    {
        if (in_array($platform, [self::PLATFORM_APP, self::PLATFORM_PHONE], true)) {
            return $platform;
        }
        try {
            $endpoint = (string)(\DI(RequestInterface::class)->getRoute('endpoint') ?? '');
            return $endpoint === self::PLATFORM_PHONE ? self::PLATFORM_PHONE : self::PLATFORM_APP;
        } catch (Throwable) {
            return self::PLATFORM_APP;
        }
    }

    private static function user(): mixed
    {
        try {
            return \DI(RequestInterface::class)->getUser();
        } catch (Throwable) {
            return null;
        }
    }

    private static function log(string $message): void
    {
        @file_put_contents(
            rtrim(PEPATH, '/\\') . '/storage/logs/menu.log',
            date('Y-m-d H:i:s') . ' - ' . $message . "\n",
            FILE_APPEND
        );
    }
}
