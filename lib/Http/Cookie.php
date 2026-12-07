<?php

namespace PHPEMS\Lib\Http;

class Cookie
{
    /**
     * 默认配置
     *
     * @var array
     */
    protected static $defaultOptions = [
        'expire' => 0,
        'path' => '/',
        'domain' => null,
        'secure' => null, // null 表示自动检测 HTTPS
        'httponly' => true,
        'samesite' => 'Lax', // 可选: Lax, Strict, None
    ];

    /**
     * 待发送的 Cookie 队列
     *
     * @var array
     */
    protected static $queue = [];

    /**
     * 设置全局默认选项
     *
     * @param array $options
     */
    public static function setDefaultOptions(array $options): void
    {
        static::$defaultOptions = array_merge(static::$defaultOptions, $options);
    }

    /**
     * 添加一个 Cookie 到队列
     *
     * @param string $name
     * @param string|null $value
     * @param int|array $minutesOrOptions 过期时间（分钟）或完整选项数组
     * @return void
     */
    public static function queue(string $name, string|null $value = null, int $minutesOrOptions = 0)
    {
        if (is_array($minutesOrOptions)) {
            $options = $minutesOrOptions;
        } else {
            $minutes = is_numeric($minutesOrOptions) ? (int)$minutesOrOptions : 0;
            $options = ['expire' => $minutes > 0 ? time() + ($minutes * 60) : 0];
        }

        static::$queue[$name] = [
            'name' => $name,
            'value' => $value,
            'options' => $options,
        ];
    }

    /**
     * 删除 Cookie（设为空值 + 过期）
     *
     * @param string $name
     * @param array $options
     * @return void
     */
    public static function forget(string $name, array $options = []): void
    {
        static::queue($name, '', array_merge($options, ['expire' => time() - 3600]));
    }

    /**
     * 获取当前队列中的所有 Cookie
     *
     * @return array
     */
    public static function getQueue(): array
    {
        return static::$queue;
    }

    /**
     * 清空队列（通常在响应发送后调用）
     */
    public static function flush(): void
    {
        static::$queue = [];
    }

    /**
     * 发送所有排队的 Cookie
     * 通常由 Response 对象在输出前调用
     */
    public static function sendQueuedCookies(): void
    {
        foreach (static::$queue as $cookie) {
            static::send(
                $cookie['name'],
                $cookie['value'],
                $cookie['options']
            );
        }
        static::flush();
    }

    /**
     * 实际发送单个 Cookie（兼容 PHP 7.1+）
     *
     * @param string $name
     * @param string|null $value
     * @param array $options
     * @return void
     */
    protected static function send(string $name, string|null $value, array $options = []): void
    {
        $config = array_merge(static::$defaultOptions, $options);

        // 自动检测 secure
        if ($config['secure'] === null) {
            $config['secure'] = isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] === 'on';
        }

        // PHP 8.0+ 直接使用 options 数组，原生支持 samesite
        $cookieOptions = [
            'expires'  => (int)$config['expire'],
            'path'     => $config['path'],
            'domain'   => $config['domain'] ?? '',
            'secure'   => (bool)$config['secure'],
            'httponly' => (bool)$config['httponly'],
            'samesite' => 'Lax'
        ];

        // 如果配置里有 samesite，直接放入数组
        if (!empty($config['samesite'])) {
            $cookieOptions['samesite'] = $config['samesite'];
        }

        setcookie($name, $value, $cookieOptions);
    }
}