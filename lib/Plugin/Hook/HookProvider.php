<?php

namespace PHPEMS\Lib\Plugin\Hook;

use PHPEMS\Lib\Plugin\Module\ModuleDescriptor;
use PHPEMS\Lib\Plugin\Module\ModuleRegistry;
use Throwable;

/**
 * 在请求启动阶段，把各模块声明的 Hook 注册到 HookManager。
 */
final class HookProvider
{
    private static bool $booted = false;

    public static function boot(): void
    {
        if (self::$booted) {
            return;
        }
        self::$booted = true;

        $manager = HookManager::getInstance();

        try {
            foreach (ModuleRegistry::enabled() as $module) {
                if (!self::dependenciesEnabled($module, $manager, [])) {
                    continue;
                }
                if ($module->hookRegistrar === null || $module->hookRegistrar === '') {
                    continue;
                }
                $registrar = $module->hookRegistrar;
                try {
                    if (!class_exists($registrar) || !is_callable([$registrar, 'register'])) {
                        $manager->logError('hook.provider', '模块 Hook 注册类不可用', $module->key);
                        continue;
                    }
                    $registrar::register($manager);
                } catch (Throwable $e) {
                    $manager->logError('hook.provider', $e, $module->key);
                }
            }
        } catch (Throwable $e) {
            $manager->logError('hook.provider', $e, 'module.registry');
        }

        $manager->freeze();
        Hook::doAction('core.boot.after', $manager);
    }

    public static function booted(): bool
    {
        return self::$booted;
    }

    public static function reset(): void
    {
        HookManager::getInstance()->reset();
        ModuleRegistry::reset();
        \PHPEMS\Lib\Plugin\Module\ModuleStatus::reset();
        self::$booted = false;
    }

    private static function dependenciesEnabled(ModuleDescriptor $module, HookManager $manager, array $seen): bool
    {
        if (isset($seen[$module->key])) {
            $manager->logError('hook.provider', '模块依赖存在循环：' . $module->key, $module->key);
            return false;
        }
        $seen[$module->key] = true;

        foreach ($module->requires as $required) {
            $dependency = ModuleRegistry::find((string)$required);
            if ($dependency === null || !$dependency->enabled) {
                $manager->logError(
                    'hook.provider',
                    '模块依赖未启用：' . (string)$required,
                    $module->key
                );
                return false;
            }
            if (!self::dependenciesEnabled($dependency, $manager, $seen)) {
                return false;
            }
        }
        return true;
    }
}
