<?php
// Core/Session/Drivers/RedisSessionDriver.php

namespace PHPEMS\Lib\Session\Drivers;

use PHPEMS\Lib\Session\Handlers\RedisSessionHandler;
use PHPEMS\Lib\Session\SessionCookie;
use PHPEMS\Lib\Session\SessionDriverInterface;

class RedisSessionDriver implements SessionDriverInterface
{
    protected \Redis $redis;
    protected string $prefix;
    protected int $lifetime;
    protected array $cookie;

    /**
     * @param array $config 配置示例：
     * [
     *     'prefix' => 'sess:',
     *     'lifetime' => 7200,
     *     'cookie' => [
     *         'lifetime' => 0,
     *         'path' => '/',
     *         'domain' => '',
     *         'secure' => null,
     *         'httponly' => true,
     *         'samesite' => 'Lax',
     *     ],
     * ]
     */
    public function __construct(array $config)
    {
        $redisClient = DI('redis.default');
        $this->redis = $redisClient->getClient();
        $this->prefix = (string)($config['prefix'] ?? 'sess:');
        $this->lifetime = (int)($config['lifetime'] ?? 7200);
        $this->cookie = (array)($config['cookie'] ?? []);

        if (session_status() !== PHP_SESSION_NONE) {
            throw new \RuntimeException('Session 已启动，无法注册 Redis 会话处理器');
        }
        if (headers_sent($file, $line)) {
            throw new \RuntimeException("响应已开始输出（{$file}:{$line}），无法注册 Redis 会话处理器");
        }

        $handler = new RedisSessionHandler($this->redis, $this->prefix, $this->lifetime);
        if (!session_set_save_handler($handler, true)) {
            throw new \RuntimeException('Redis 会话处理器注册失败');
        }
    }

    public function start(): void
    {
        if (session_status() === PHP_SESSION_NONE) {
            SessionCookie::apply($this->cookie);
            session_start();
        }
    }

    // --- SessionDriverInterface 方法 ---
    public function get(string $key, $default = null)
    {
        $this->start();
        return $_SESSION[$key] ?? $default;
    }

    public function set(string $key, $value): void
    {
        $this->start();
        $_SESSION[$key] = $value;
    }

    public function delete(string $key): void
    {
        $this->start();
        unset($_SESSION[$key]);
    }

    public function clear(): void
    {
        $this->start();
        $_SESSION = [];
    }

    public function regenerateId(): void
    {
        $this->start();
        session_regenerate_id(true);
    }

    public function destroy(): void
    {
        if (session_status() === PHP_SESSION_ACTIVE) {
            session_destroy();
            $_SESSION = [];
        }
    }
}
