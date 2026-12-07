<?php

namespace PHPEMS\Lib\Plugin\Hook;

use InvalidArgumentException;
use ReflectionMethod;
use Throwable;

/**
 * 进程内 Hook 注册与执行器。
 *
 * Action 只用于通知和副作用；Filter 用于逐级变换一个值。
 */
final class HookManager
{
    private const DEFAULT_PRIORITY = 10;
    private const MAX_DEPTH = 20;

    private static ?self $instance = null;

    /**
     * @var array<string, array<int, array{callback:mixed, priority:int, acceptedArgs:int, sequence:int, source:string}>>
     */
    private array $actions = [];

    /**
     * @var array<string, array<int, array{callback:mixed, priority:int, acceptedArgs:int, sequence:int, source:string}>>
     */
    private array $filters = [];

    private int $sequence = 0;
    private bool $frozen = false;

    /**
     * @var array<string, int>
     */
    private array $depths = [];

    private function __construct() {}

    public static function getInstance(): self
    {
        if (self::$instance === null) {
            self::$instance = new self();
        }
        return self::$instance;
    }

    public function addAction(
        string $tag,
        mixed $callback,
        int $priority = self::DEFAULT_PRIORITY,
        int $acceptedArgs = 1,
        string $source = ''
    ): void {
        $this->addListener('action', $tag, $callback, $priority, max(0, $acceptedArgs), $source);
    }

    public function addFilter(
        string $tag,
        mixed $callback,
        int $priority = self::DEFAULT_PRIORITY,
        int $acceptedArgs = 1,
        string $source = ''
    ): void {
        $this->addListener('filter', $tag, $callback, $priority, max(1, $acceptedArgs), $source);
    }

    public function doAction(string $tag, mixed ...$args): void
    {
        $listeners = $this->actions[$tag] ?? [];
        if (!$listeners || !$this->begin($tag)) {
            return;
        }

        try {
            foreach ($listeners as $listener) {
                $callArgs = $listener['acceptedArgs'] === 0
                    ? []
                    : array_slice($args, 0, $listener['acceptedArgs']);
                try {
                    $this->invoke($listener['callback'], $callArgs);
                } catch (Throwable $e) {
                    $this->report($tag, $e, $listener);
                }
            }
        } finally {
            $this->end($tag);
        }
    }

    public function applyFilters(string $tag, mixed $value, mixed ...$args): mixed
    {
        $listeners = $this->filters[$tag] ?? [];
        if (!$listeners || !$this->begin($tag)) {
            return $value;
        }

        $current = $value;
        try {
            foreach ($listeners as $listener) {
                $callArgs = array_merge([$current], $args);
                $callArgs = array_slice($callArgs, 0, max(1, $listener['acceptedArgs']));
                try {
                    $returned = $this->invoke($listener['callback'], $callArgs);
                } catch (Throwable $e) {
                    $this->report($tag, $e, $listener);
                    continue;
                }
                if ($returned === null) {
                    $this->report($tag, 'Filter 返回了 null，已保留上一个值', $listener);
                    continue;
                }
                $current = $returned;
            }
        } finally {
            $this->end($tag);
        }

        return $current;
    }

    public function removeAction(string $tag, mixed $callback, int $priority = self::DEFAULT_PRIORITY): void
    {
        $this->removeListener($this->actions, $tag, $callback, $priority);
    }

    public function removeFilter(string $tag, mixed $callback, int $priority = self::DEFAULT_PRIORITY): void
    {
        $this->removeListener($this->filters, $tag, $callback, $priority);
    }

    public function hasAction(string $tag): bool
    {
        return !empty($this->actions[$tag]);
    }

    public function hasFilter(string $tag): bool
    {
        return !empty($this->filters[$tag]);
    }

    public function freeze(): void
    {
        $this->frozen = true;
    }

    public function isFrozen(): bool
    {
        return $this->frozen;
    }

    public function reset(): void
    {
        $this->actions = [];
        $this->filters = [];
        $this->depths = [];
        $this->sequence = 0;
        $this->frozen = false;
    }

    public function logError(string $tag, Throwable|string $message, string $source = ''): void
    {
        $text = $message instanceof Throwable
            ? get_class($message) . ': ' . $message->getMessage()
            : $message;
        $source = $source !== '' ? ' source=' . $source : '';
        $path = (defined('PEPATH') ? PEPATH : dirname(__DIR__, 3)) . '/storage/logs/error.log';
        try {
            if (function_exists('DI')) {
                $path = \DI(\PHPEMS\Lib\Config\Site\Site::class)->errorLogPath;
            }
        } catch (Throwable) {
            // 保持使用默认错误日志路径。
        }
        @file_put_contents(
            $path,
            date('Y-m-d H:i:s') . " - [hook] tag={$tag}{$source} - {$text}\n",
            FILE_APPEND
        );
    }

    private function addListener(
        string $type,
        string $tag,
        mixed $callback,
        int $priority,
        int $acceptedArgs,
        string $source
    ): void {
        $tag = trim($tag);
        if ($tag === '' || $callback === null) {
            $this->logError('[register]', 'Hook 标签或回调为空', $source);
            return;
        }
        if ($this->frozen) {
            $this->logError($tag, 'Hook 已冻结，拒绝运行期注册', $source);
            return;
        }

        $listener = [
            'callback' => $callback,
            'priority' => $priority,
            'acceptedArgs' => $acceptedArgs,
            'sequence' => $this->sequence++,
            'source' => $source,
        ];

        $bucket = $type === 'action' ? $this->actions : $this->filters;
        $bucket[$tag][] = $listener;
        usort($bucket[$tag], static function (array $a, array $b): int {
            return $a['priority'] <=> $b['priority'] ?: $a['sequence'] <=> $b['sequence'];
        });

        if ($type === 'action') {
            $this->actions = $bucket;
        } else {
            $this->filters = $bucket;
        }
    }

    /**
     * @param array<string, array<int, array{callback:mixed, priority:int, acceptedArgs:int, sequence:int, source:string}>> $bucket
     */
    private function removeListener(array &$bucket, string $tag, mixed $callback, int $priority): void
    {
        if (empty($bucket[$tag])) {
            return;
        }
        $bucket[$tag] = array_values(array_filter(
            $bucket[$tag],
            static fn(array $listener): bool => !(
                $listener['callback'] === $callback && $listener['priority'] === $priority
            )
        ));
        if (empty($bucket[$tag])) {
            unset($bucket[$tag]);
        }
    }

    private function begin(string $tag): bool
    {
        $depth = $this->depths[$tag] ?? 0;
        if ($depth >= self::MAX_DEPTH) {
            $this->logError($tag, 'Hook 递归深度超过限制');
            return false;
        }
        $this->depths[$tag] = $depth + 1;
        return true;
    }

    private function end(string $tag): void
    {
        $depth = $this->depths[$tag] ?? 0;
        if ($depth <= 1) {
            unset($this->depths[$tag]);
            return;
        }
        $this->depths[$tag] = $depth - 1;
    }

    private function invoke(mixed $callback, array $args): mixed
    {
        if (is_array($callback) && count($callback) === 2 && is_string($callback[0])) {
            return $this->invokeClassMethod($callback[0], (string)$callback[1], $args);
        }

        if (is_string($callback) && str_contains($callback, '@')) {
            [$class, $method] = explode('@', $callback, 2);
            return $this->invokeClassMethod($class, $method, $args);
        }

        if (is_callable($callback)) {
            return $callback(...$args);
        }

        throw new InvalidArgumentException('Hook 回调不可调用');
    }

    private function invokeClassMethod(string $class, string $method, array $args): mixed
    {
        if (!class_exists($class)) {
            throw new InvalidArgumentException("Hook 类不存在：{$class}");
        }
        $reflection = new ReflectionMethod($class, $method);
        if ($reflection->isStatic()) {
            return $class::$method(...$args);
        }
        if (!function_exists('DI')) {
            throw new InvalidArgumentException("非静态 Hook 方法需要 DI：{$class}@{$method}");
        }
        return \DI($class)->{$method}(...$args);
    }

    /**
     * @param array{callback:mixed, priority:int, acceptedArgs:int, sequence:int, source:string} $listener
     */
    private function report(string $tag, Throwable|string $message, array $listener): void
    {
        $this->logError($tag, $message, $listener['source']);
    }
}
