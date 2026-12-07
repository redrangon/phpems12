<?php

namespace PHPEMS\Lib\Config\Site;

use PHPEMS\Lib\Config\Config;

/**
 * CSRF 防护配置
 *
 * enforce=false 时为灰度日志模式：校验失败只写日志，不拦截请求。
 * 生产确认无误杀后改为 true。
 */
class Csrf extends Config
{
    public array $config = [
        'default' => [
            // 是否真正拦截；false = 只记录
            'enforce' => true,

            // Session 中存放 token 的 key
            'sessionKey' => '_csrf_token',

            // 前端读取的 Cookie 名（非 HttpOnly，服务端仍与 Session 比对）
            'cookieName' => 'XSRF-TOKEN',

            // 请求头名
            'headerName' => 'X-CSRF-Token',

            // 表单字段名（当前全站无 <form>，保留给后续服务端渲染表单）
            'fieldName' => '_token',

            // XSRF-TOKEN Cookie 属性
            'cookie' => [
                'path' => '',        // 空 = 使用 Site.basePath 去掉末尾斜杠
                'domain' => '',
                'secure' => null,    // null = 按 HTTPS 自动判断
                'httponly' => false, // 必须可被 JS 读取
                'samesite' => 'Lax',
            ],

            // 豁免路由：{app}/{group}/{controller}/{action}，支持 * 通配
            // 支付异步通知必须靠验签，不能靠 CSRF token
            'exempt' => [
                'trade/app/alipay/notify',
                'trade/app/wechat/notify',
                'trade/app/wechat/index',
            ],

            // 灰度/攻击排查日志
            'logPath' => PEPATH . '/storage/logs/csrf.log',
        ]
    ];
}
