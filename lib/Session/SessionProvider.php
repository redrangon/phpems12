<?php
// Core/Session/SessionProvider.php

namespace PHPEMS\Lib\Session;

use PHPEMS\Lib\Session\Drivers\NativeSessionDriver;
use PHPEMS\Lib\Session\Drivers\RedisSessionDriver;

class SessionProvider
{
    protected static ?self $instance = null;
    protected static array $config = [];
    protected SessionDriverInterface $driver;

    private function __construct(string $driver, array $config = [])
    {
        $lifetime = (int)($config['lifetime'] ?? 7200);
        if ($lifetime > 0) {
            ini_set('session.gc_maxlifetime', (string)$lifetime);
        }

        $this->driver = match ($driver) {
            'native' => new NativeSessionDriver($config),
            'redis' => new RedisSessionDriver($config),
            default => throw new \InvalidArgumentException("Unsupported session driver: {$driver}"),
        };
    }

    /**
     * 在请求早期固定配置并注册处理器；不启动 Session。
     * 必须早于任何 session_start() 调用。
     */
    public static function init(array $config = []): void
    {
        if (self::$instance !== null) {
            return;
        }
        self::$config = $config;
        self::getInstance();
    }

    public static function getInstance(?string $driver = null, array $config = []): self
    {
        if (self::$instance === null) {
            $config = $config ?: self::$config;
            $driver = $driver ?? (string)($config['driver'] ?? 'redis');
            self::$instance = new self($driver, $config);
        }
        return self::$instance;
    }

    public static function has(string $key): bool
    {
        $instance = self::getInstance();
        return $instance->driver->get($key) !== null;
    }

    // 静态快捷方法（可选）
    public static function __callStatic($name, $arguments)
    {
        $instance = self::getInstance();
        if (!method_exists($instance->driver, $name)) {
            throw new \BadMethodCallException("Method [{$name}] not exists on session driver.");
        }
        return $instance->driver->$name(...$arguments);
    }
}
