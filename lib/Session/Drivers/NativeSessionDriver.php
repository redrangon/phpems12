<?php
// Core/Session/Drivers/NativeSessionDriver.php

namespace PHPEMS\Lib\Session\Drivers;

use PHPEMS\Lib\Session\SessionCookie;
use PHPEMS\Lib\Session\SessionDriverInterface;

class NativeSessionDriver implements SessionDriverInterface
{
    protected array $config = [];

    public function __construct(array $config = [])
    {
        $this->config = $config;
        $lifetime = (int)($config['lifetime'] ?? 0);
        if ($lifetime > 0) {
            ini_set('session.gc_maxlifetime', (string)$lifetime);
        }
    }

    protected function cookieOptions(): array
    {
        if (isset($this->config['cookie']) && is_array($this->config['cookie'])) {
            return $this->config['cookie'];
        }

        // 兼容旧配置键
        return [
            'lifetime' => (int)($this->config['lifetime'] ?? 0),
            'path' => (string)($this->config['path'] ?? '/'),
            'domain' => (string)($this->config['domain'] ?? ''),
            'secure' => $this->config['secure'] ?? null,
            'httponly' => true,
            'samesite' => (string)($this->config['samesite'] ?? 'Lax'),
        ];
    }

    public function start(): void
    {
        if (session_status() === PHP_SESSION_NONE) {
            SessionCookie::apply($this->cookieOptions());
            session_start();
        }
    }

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
        $this->start();
        session_destroy();
        $_SESSION = [];
    }
}
