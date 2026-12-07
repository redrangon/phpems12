<?php

namespace PHPEMS\Lib\Session;

/**
 * Session Cookie 参数统一入口
 *
 * 所有驱动在 session_start() 前调用，避免 Native/Redis/CSRF 各写一套。
 */
final class SessionCookie
{
    public static function apply(array $cookie = []): void
    {
        if (session_status() !== PHP_SESSION_NONE) {
            return;
        }
        if (headers_sent($file, $line)) {
            error_log("SessionCookie: headers already sent at {$file}:{$line}, cookie params skipped");
            return;
        }

        $secure = $cookie['secure'] ?? null;
        if ($secure === null) {
            $https = $_SERVER['HTTPS'] ?? '';
            $secure = $https !== '' && strtolower((string)$https) !== 'off';
        }

        session_set_cookie_params([
            'lifetime' => (int)($cookie['lifetime'] ?? 0),
            'path' => (string)($cookie['path'] ?? '/'),
            'domain' => (string)($cookie['domain'] ?? ''),
            'secure' => (bool)$secure,
            'httponly' => (bool)($cookie['httponly'] ?? true),
            'samesite' => (string)($cookie['samesite'] ?? 'Lax'),
        ]);
    }
}
