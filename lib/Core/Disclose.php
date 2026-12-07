<?php

namespace PHPEMS\Lib\Core;

use PHPEMS\Lib\Auth\Auth;
use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Http\Cookie;

use Throwable;

class Disclose
{
    /**
     * 统一输出出口
     *
     * - 异常：状态码归一（300→400 / 301→401 / PDO→500）后交给 ErrorPage，页面出错误页、接口出 JSON
     * - 正常结果：有 tpl 渲染模板；接口请求直接回 JSON
     */
    static public function export(mixed $result): void
    {
        $authToken = Auth::enforceRotation();
        if($authToken)
        {
            Cookie::queue(session_name(),session_id(),60);
        }
        Cookie::sendQueuedCookies();

        if($result instanceof Throwable)
        {
            self::discloseException($result);
            return;
        }

        if(ErrorPage::wantsJson())
        {
            self::discloseJson($result);
        }
        else
        {
            self::discloseTpl($result);
        }
    }

    /**
     * 异常出口：未登录页面上跳登录，其余按状态码渲染
     */
    static private function discloseException(Throwable $e): void
    {
        $status = ErrorPage::normalizeCode($e->getCode(), $e);

        if($status === 401 && !ErrorPage::wantsJson())
        {
            header('Location: ' . self::redirectToLogin());
            exit();
        }

        ErrorPage::render($status, [
            'message' => ErrorPage::messageOf($e),
            'exception' => $e,
        ]);
    }

    static private function discloseJson(mixed $result): void
    {
        if(is_array($result))
        {
            $raw = (int)($result['code'] ?? 200);
            // 兼容改造前仍在用 300/301/302 的控制器，出口统一翻译成新码
            if(in_array($raw, [300,301,302], true))
            {
                $result['code'] = ErrorPage::normalizeCode($raw);
            }
            $code = (int)($result['code'] ?? 200);
            if($code >= 400 && $code < 600)
            {
                http_response_code($code);
            }
        }

        header('Content-Type: application/json; charset=utf-8');
        header('Cache-Control: no-store');
        echo json_encode($result, JSON_UNESCAPED_UNICODE);
    }

    static private function discloseTpl(mixed $result): void
    {
        if(!is_array($result))
        {
            echo (string)$result;
            return;
        }

        if($result['tpl']??false)
        {
            DI('tpl.default')->render($result['tpl'], $result['data'] ?? []);
            return;
        }

        $code = (int)($result['code'] ?? 0);

        // 未登录 / 登录失效：沿用跳登录页，保持 redirect 回跳
        if(in_array($code, [301,302,401], true))
        {
            header('Location: ' . self::redirectToLogin());
            exit();
        }

        // 明确是错误码的结果：出兜底错误页，不再把裸 JSON 打到浏览器
        if(in_array($code, [300,400,403,404], true) || ($code >= 500 && $code < 600))
        {
            ErrorPage::render(ErrorPage::normalizeCode($code), [
                'message' => (string)($result['error'] ?? $result['msg'] ?? ''),
            ]);
            return;
        }

        // 既没有模板也不是错误码：保持原有行为，避免破坏既有返回约定
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode($result, JSON_UNESCAPED_UNICODE);
    }

    /**
     * 跳转登录页并携带当前页面地址。
     * 同一页面短时间内反复 401 时退化为不带回跳参数，避免“登录页 ↔ 目标页”无限循环。
     */
    static private function redirectToLogin(): string
    {
        $route = DI(RequestInterface::class)->getRoute();
        $loginGroup = is_array($route) && ($route[1] ?? '') === 'phone' ? 'phone' : 'app';
        $login = Site::getConfig('basePath').'index.php/user/' . $loginGroup . '/login';
        $target = $_SERVER['REQUEST_URI']?: $login;
        return $login . '?redirect=' . rawurlencode($target);
    }
}
