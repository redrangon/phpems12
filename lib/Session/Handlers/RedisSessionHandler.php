<?php

namespace PHPEMS\Lib\Session\Handlers;

/**
 * Redis 会话处理器
 *
 * 只负责 PHP 的 SessionHandlerInterface，不承载应用层 Session API。
 * PHP 8.5 起，session_set_save_handler() 的多个回调参数写法已弃用，
 * 必须传入实现 SessionHandlerInterface 的对象。
 */
final class RedisSessionHandler implements
    \SessionHandlerInterface,
    \SessionUpdateTimestampHandlerInterface
{
    public function __construct(
        private readonly \Redis $redis,
        private readonly string $prefix = 'sess:',
        private readonly int $lifetime = 7200
    ) {}

    public function open(string $path, string $name): bool
    {
        return true;
    }

    public function close(): bool
    {
        return true;
    }

    public function read(string $id): string|false
    {
        $data = $this->redis->get($this->prefix . $id);
        return is_string($data) ? $data : '';
    }

    public function write(string $id, string $data): bool
    {
        return (bool)$this->redis->setex($this->prefix . $id, $this->lifetime, $data);
    }

    public function destroy(string $id): bool
    {
        return $this->redis->del($this->prefix . $id) !== false;
    }

    public function gc(int $max_lifetime): int|false
    {
        // Redis 依靠 TTL 自动过期
        return 0;
    }

    public function validateId(string $id): bool
    {
        return (int)$this->redis->exists($this->prefix . $id) > 0;
    }

    public function updateTimestamp(string $id, string $data): bool
    {
        return (bool)$this->redis->expire($this->prefix . $id, $this->lifetime);
    }
}
