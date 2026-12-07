<?php

namespace PHPEMS\Lib\Core\Flow;

use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Utils\Csrf as CsrfUtil;

/**
 * CSRF 校验流程
 *
 * 执行顺序（Router 包装后）：Init → Csrf → Auth → Json → Controller
 * - GET/HEAD/OPTIONS：只下发 XSRF-TOKEN Cookie
 * - 其余方法：Header 或 _token 字段必须与 Session 内的 token 一致
 * - 豁免路由（支付通知等）直接放行
 * - enforce=false 时只写日志，不拦截
 */
class Csrf
{
    public function __construct(
        private readonly RequestInterface $request
    ) {}

    public function handle(callable $next)
    {
        $method = strtoupper((string)($_SERVER['REQUEST_METHOD'] ?? 'GET'));
        $route = $this->request->getRoute();

        if (!in_array($method, ['GET', 'HEAD', 'OPTIONS'], true)
            && CsrfUtil::isExempt(is_array($route) ? $route : null)
        ) {
            return $next();
        }

        $token = CsrfUtil::token();
        CsrfUtil::ensureCookie($token);

        if (in_array($method, ['GET', 'HEAD', 'OPTIONS'], true)) {
            return $next();
        }

        $provided = (string)($_SERVER['HTTP_X_CSRF_TOKEN'] ?? '');
        if ($provided === '' && isset($_POST['_token'])) {
            $provided = (string)$_POST['_token'];
        }

        if (CsrfUtil::validate($provided)) {
            return $next();
        }

        CsrfUtil::logFailure($method, is_array($route) ? $route : null, $provided !== '');

        if (!CsrfUtil::enforce()) {
            return $next();
        }

        error(['error' => '页面已过期，请刷新后重试', 'code' => 403]);
    }
}
