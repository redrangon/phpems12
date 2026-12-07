<?php

namespace PHPEMS\Lib\Config\Site;

use PHPEMS\Lib\Config\Config;

/**
 * Session 配置
 *
 * lifetime 是服务端会话有效期（Redis key TTL / gc_maxlifetime），
 * cookie.lifetime 是浏览器 Cookie 有效期，0 表示浏览器会话 Cookie。
 */
class Session extends Config
{
    public array $config = [
        'default' => [
            'driver' => 'redis',
            'lifetime' => 7200,
            'prefix' => 'sess:',
            'cookie' => [
                'lifetime' => 0,
                'path' => '/',
                'domain' => '',
                'secure' => null,
                'httponly' => true,
                'samesite' => 'Lax',
            ],
        ],
    ];
}
