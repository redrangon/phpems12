<?php

namespace PHPEMS\Lib\Utils;

use PHPEMS\Lib\Config\Site\Csrf as CsrfConfig;
use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Session\SessionProvider;

/**
 * CSRF Token 工具
 *
 * - Token 存在 Session（64 位 hex），与 Session 强绑定
 * - 前端从 XSRF-TOKEN Cookie 读取后放进 X-CSRF-Token 请求头
 * - 服务端始终用 Session 内的值校验，Cookie 只作传输载体，
 *   因此子域伪造 Cookie 无法通过（不是纯 Double-Submit）
 */
class Csrf
{
    private static ?array $config = null;

    private static function config(): array
    {
        if (self::$config === null) {
            self::$config = (array)DI(CsrfConfig::class, 'default')->getRaw();
        }
        return self::$config;
    }

    public static function enforce(): bool
    {
        return (bool)(self::config()['enforce'] ?? false);
    }

    public static function headerName(): string
    {
        return (string)(self::config()['headerName'] ?? 'X-CSRF-Token');
    }

    /**
     * 取得当前 Session 的 token，不存在则生成
     */
    public static function token(): string
    {
        self::ensureSession();
        $key = (string)(self::config()['sessionKey'] ?? '_csrf_token');
        $token = $_SESSION[$key] ?? '';
        if (!is_string($token) || strlen($token) !== 64 || !ctype_xdigit($token)) {
            $token = bin2hex(random_bytes(32));
            $_SESSION[$key] = $token;
        }
        return $token;
    }

    /**
     * 轮换 token（登录 / 登出 / 权限变更），并同步新 Cookie
     */
    public static function rotate(): string
    {
        self::ensureSession();
        $key = (string)(self::config()['sessionKey'] ?? '_csrf_token');
        $token = bin2hex(random_bytes(32));
        $_SESSION[$key] = $token;
        self::writeCookie($token);
        return $token;
    }

    /**
     * 校验客户端提供的 token
     */
    public static function validate(string $provided): bool
    {
        if ($provided === '') {
            return false;
        }
        $expected = self::token();
        return hash_equals($expected, $provided);
    }

    /**
     * 下发 XSRF-TOKEN Cookie（供前端读取）
     */
    public static function ensureCookie(?string $token = null): void
    {
        self::writeCookie($token ?? self::token());
    }

    /**
     * 路由是否在豁免表中
     */
    public static function isExempt(?array $route): bool
    {
        if (empty($route)) {
            return false;
        }
        $routeString = strtolower(implode('/', array_map(
            static fn($item) => is_string($item) ? $item : '',
            $route
        )));
        foreach ((array)(self::config()['exempt'] ?? []) as $pattern) {
            $pattern = strtolower(trim((string)$pattern));
            if ($pattern === '') {
                continue;
            }
            if (fnmatch($pattern, $routeString)) {
                return true;
            }
        }
        return false;
    }

    /**
     * 记录校验失败（灰度与排查用），不记录 token 明文
     */
    public static function logFailure(string $method, ?array $route, bool $hasToken): void
    {
        $path = (string)(self::config()['logPath'] ?? '');
        if ($path === '') {
            return;
        }
        $dir = dirname($path);
        if (!is_dir($dir)) {
            @mkdir($dir, 0755, true);
        }
        $line = sprintf(
            "%s\t%s\t%s\tip=%s\thasToken=%d\tsid=%s\tua=%s\n",
            date('Y-m-d H:i:s'),
            $method,
            implode('/', array_map(static fn($item) => is_string($item) ? $item : '', (array)$route)),
            $_SERVER['REMOTE_ADDR'] ?? '',
            $hasToken ? 1 : 0,
            substr((string)session_id(), 0, 8),
            substr((string)($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 120)
        );
        @file_put_contents($path, $line, FILE_APPEND | LOCK_EX);
    }

    /**
     * 确保 Session 已启动
     *
     * PHPSESSID 的 HttpOnly / SameSite / Secure 等属性由 SessionCookie 统一设置，
     * 这里不再重复写 session_set_cookie_params。
     */
    private static function ensureSession(): void
    {
        if (session_status() !== PHP_SESSION_NONE) {
            return;
        }
        SessionProvider::start();
    }

    private static function writeCookie(string $token): void
    {
        if (PHP_SAPI === 'cli' || headers_sent() || $token === '') {
            return;
        }
        $config = self::config();
        $cookie = (array)($config['cookie'] ?? []);
        $secure = $cookie['secure'] ?? null;
        if ($secure === null) {
            $secure = !empty($_SERVER['HTTPS']) && strtolower((string)$_SERVER['HTTPS']) !== 'off';
        }
        setcookie((string)($config['cookieName'] ?? 'XSRF-TOKEN'), $token, [
            'expires' => 0,
            'path' => self::cookiePath($cookie),
            'domain' => (string)($cookie['domain'] ?? ''),
            'secure' => (bool)$secure,
            'httponly' => false,
            'samesite' => (string)($cookie['samesite'] ?? 'Lax'),
        ]);
    }

    private static function cookiePath(array $cookie): string
    {
        $path = (string)($cookie['path'] ?? '');
        if ($path !== '') {
            return $path;
        }
        $basePath = (string)Site::getConfig('basePath');
        $path = rtrim($basePath, '/');
        return $path === '' ? '/' : $path;
    }
}
