<?php

namespace PHPEMS\Lib\Plugin\Hook;

/**
 * 面向业务代码的 Hook 门面。
 *
 * 业务代码只需要通过本类注册、触发 Action 和执行 Filter，
 * 不直接操作 HookManager 的内部结构。
 */
final class Hook
{
    public static function addAction(
        string $tag,
        mixed $callback,
        int $priority = 10,
        int $acceptedArgs = 1,
        string $source = ''
    ): void {
        HookManager::getInstance()->addAction($tag, $callback, $priority, $acceptedArgs, $source);
    }

    public static function addFilter(
        string $tag,
        mixed $callback,
        int $priority = 10,
        int $acceptedArgs = 1,
        string $source = ''
    ): void {
        HookManager::getInstance()->addFilter($tag, $callback, $priority, $acceptedArgs, $source);
    }

    public static function doAction(string $tag, mixed ...$args): void
    {
        HookManager::getInstance()->doAction($tag, ...$args);
    }

    public static function applyFilters(string $tag, mixed $value, mixed ...$args): mixed
    {
        return HookManager::getInstance()->applyFilters($tag, $value, ...$args);
    }

    public static function removeAction(string $tag, mixed $callback, int $priority = 10): void
    {
        HookManager::getInstance()->removeAction($tag, $callback, $priority);
    }

    public static function removeFilter(string $tag, mixed $callback, int $priority = 10): void
    {
        HookManager::getInstance()->removeFilter($tag, $callback, $priority);
    }

    public static function hasAction(string $tag): bool
    {
        return HookManager::getInstance()->hasAction($tag);
    }

    public static function hasFilter(string $tag): bool
    {
        return HookManager::getInstance()->hasFilter($tag);
    }

    public static function manager(): HookManager
    {
        return HookManager::getInstance();
    }
}
