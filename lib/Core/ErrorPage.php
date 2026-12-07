<?php
/**
 * 兜底错误页
 *
 * 统一承接“没有模板、没有页面”的失败出口：
 * - 路由找不到类（Router::dispatch）
 * - 页面级未捕获异常 / 业务 error()（Disclose::export）
 * - 致命错误（register_shutdown_function）
 *
 * 设计约束：
 * 1. 不依赖 MCC()/ModuleConfig，模块名拼错时也能渲染；
 * 2. 不复用 DI('tpl.default')（单例且绑定模块目录），用 fork 出来的 Tpl 实例；
 * 3. 自身渲染失败时退回内联 HTML，绝不递归。
 */

namespace PHPEMS\Lib\Core;

use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Tpl\Tpl;
use PHPEMS\Lib\Utils\Style;
use Throwable;

class ErrorPage
{
    /** 状态码 => 页面文案 */
    private const META = [
        400 => ['title' => '操作没有完成', 'summary' => '这次请求没有生效，请返回上一页后重试。'],
        401 => ['title' => '登录状态已失效', 'summary' => '请重新登录后再继续操作。'],
        403 => ['title' => '没有访问权限', 'summary' => '这个页面只对具备权限的账号开放，如需开通请联系管理员。'],
        404 => ['title' => '页面走丢了', 'summary' => '你访问的页面不存在，或者已经被移动到别处。'],
        500 => ['title' => '服务暂时不可用', 'summary' => '服务器开小差了，请稍后再试。'],
    ];

    /** 旧业务码 => 新状态码（兼容改造前的调用方） */
    private const LEGACY = [
        300 => 400,
        301 => 401,
        302 => 401,
    ];

    /**
     * 把任意业务码/异常码归一成 400/401/403/404/500
     */
    public static function normalizeCode(mixed $code, ?Throwable $e = null): int
    {
        if ($e instanceof \PDOException) {
            return 500;
        }
        $code = (int)$code;
        if (isset(self::META[$code])) {
            return $code;
        }
        if (isset(self::LEGACY[$code])) {
            return self::LEGACY[$code];
        }
        if ($code >= 500 && $code < 600) {
            return 500;
        }
        return 500;
    }

    /**
     * 异常对外展示的文案：500 一律脱敏，其余保留业务提示
     */
    public static function messageOf(Throwable $e): string
    {
        if ($e instanceof \PDOException) {
            return '数据库执行失败，请稍后再试';
        }
        $code = self::normalizeCode($e->getCode(), $e);
        $message = trim($e->getMessage());
        if ($code === 500) {
            return self::debug() && $message !== '' ? $message : '服务器处理失败，请稍后再试';
        }
        if ($message === '') {
            return self::META[$code]['summary'] ?? '请求失败';
        }
        return $message;
    }

    /**
     * 当前请求是否要 JSON（接口/AJAX），否则按页面处理
     */
    public static function wantsJson(): bool
    {
        $xrw = strtolower((string)($_SERVER['HTTP_X_REQUESTED_WITH'] ?? ''));
        if ($xrw === 'jsonhttprequest' || $xrw === 'xmlhttprequest') {
            return true;
        }
        $accept = strtolower((string)($_SERVER['HTTP_ACCEPT'] ?? ''));
        if (str_contains($accept, 'application/json')) {
            return true;
        }
        $method = strtoupper((string)($_SERVER['REQUEST_METHOD'] ?? 'GET'));
        return !in_array($method, ['GET', 'HEAD'], true);
    }

    /**
     * 渲染错误页（页面或 JSON，由请求头自动判定）
     *
     * @param int   $status  400/401/403/404/500
     * @param array $options message 业务提示；exception 原始异常
     */
    public static function render(int $status, array $options = []): void
    {
        $status = self::normalizeCode($status);
        $message = trim((string)($options['message'] ?? ''));

        if (headers_sent()) {
            self::outputPlain($status);
            exit();
        }

        try {
            if (self::wantsJson()) {
                self::outputJson($status, $message);
                exit();
            }

            $device = self::device();
            $data = self::buildData($status, $device, $message);
            self::sendHeaders($status);
            echo self::renderTemplate($device, $data);
        } catch (Throwable $e) {
            self::log($e);
            self::outputPlain($status);
        }
        exit();
    }

    /**
     * 注册未捕获异常与致命错误兜底（CLI 下跳过）
     */
    public static function registerHandlers(): void
    {
        if (PHP_SAPI === 'cli') {
            return;
        }

        set_exception_handler(function (Throwable $e): void {
            self::log($e);
            try {
                $status = self::normalizeCode($e->getCode(), $e);
                if ($status === 401 && !self::wantsJson()) {
                    header('Location: ' . self::loginUrl());
                    exit();
                }
                self::render($status, ['message' => self::messageOf($e), 'exception' => $e]);
            } catch (Throwable $inner) {
                self::outputPlain(500);
            }
        });

        register_shutdown_function(function (): void {
            $error = error_get_last();
            if (!$error) {
                return;
            }
            $fatal = [E_ERROR, E_PARSE, E_CORE_ERROR, E_COMPILE_ERROR, E_USER_ERROR, E_RECOVERABLE_ERROR];
            if (!in_array($error['type'], $fatal, true)) {
                return;
            }
            self::log(new \ErrorException(
                (string)$error['message'],
                0,
                $error['type'],
                (string)$error['file'],
                (int)$error['line']
            ));
            try {
                self::render(500);
            } catch (Throwable $inner) {
                self::outputPlain(500);
            }
        });
    }

    // ============================================
    // 内部实现
    // ============================================

    private static function buildData(int $status, string $device, string $message): array
    {
        $meta = self::META[$status] ?? self::META[500];
        $homeUrl = self::homeUrl($device);
        // 提示语与摘要重复时不再单独占一块，避免同一句话出现两遍
        if ($message === $meta['summary']) {
            $message = '';
        }

        return [
            'status' => $status,
            'title' => $meta['title'],
            'summary' => $meta['summary'],
            'message' => $status === 500 ? '' : $message,
            'detail' => $status === 500 && self::debug() ? $message : '',
            'errorId' => $status >= 500 ? self::errorId() : '',
            'homeUrl' => $homeUrl,
            'backUrl' => self::backUrl($homeUrl),
            'style' => self::styleData($device),
            'user' => self::currentUser(),
        ];
    }

    private static function renderTemplate(string $device, array $data): string
    {
        $templateDir = PEPATH . '/app/Core/Tpls/' . $device . '/';
        $compileDir = PEPATH . '/storage/templates/error/' . strtolower($device) . '/';

        // Tpl 是单例且绑定模块模板目录，这里取一份独立实例，避免污染正在渲染的模块
        $tpl = Tpl::getInstance([
            'template_dir' => $templateDir,
            'compile_dir' => $compileDir,
        ]);
        $tpl = clone $tpl;
        $tpl->setTemplateDir($templateDir);
        $tpl->setCompileDir($compileDir);

        return $tpl->fetch('Error', $data);
    }

    private static function device(): string
    {
        $endpoint = '';
        try {
            $route = DI(RequestInterface::class)->getRoute();
            $endpoint = is_array($route) ? strtolower((string)($route[1] ?? '')) : '';
        } catch (Throwable $e) {
            $endpoint = '';
        }

        return match ($endpoint) {
            'phone' => 'Phone',
            'master' => 'Master',
            default => 'App',
        };
    }

    private static function homeUrl(string $device): string
    {
        return match ($device) {
            'Phone' => 'index.php/user/phone/index',
            'Master' => 'index.php/core/master',
            default => 'index.php',
        };
    }

    private static function backUrl(string $homeUrl): string
    {
        $referer = (string)($_SERVER['HTTP_REFERER'] ?? '');
        if ($referer === '') {
            return $homeUrl;
        }
        $refererHost = parse_url($referer, PHP_URL_HOST);
        $host = (string)($_SERVER['HTTP_HOST'] ?? '');
        if ($refererHost === null || $refererHost === false || $refererHost !== $host) {
            return $homeUrl;
        }
        return $referer;
    }

    private static function styleData(string $device): array
    {
        $ua = match ($device) {
            'Phone' => 'phone',
            'Master' => 'master',
            default => 'app',
        };
        $cssDir = $device === 'Phone' ? 'phone' : 'app';

        try {
            $style = new Style($ua);
            $style->addCssFile([
                ['path' => './resources/styles/css/' . $cssDir . '/error.css', 'weight' => 20],
            ]);
            return [
                'css' => $style->exportCss(),
                'js' => $style->exportJs(),
                'baseUrl' => self::basePath(),
            ];
        } catch (Throwable $e) {
            return ['css' => '', 'js' => '', 'baseUrl' => self::basePath()];
        }
    }

    private static function currentUser(): ?array
    {
        try {
            $user = DI(RequestInterface::class)->getUser();
            if ($user && !empty($user->userid)) {
                return [
                    'userid' => intval($user->userid),
                    'username' => (string)$user->username,
                    'userphoto' => (string)$user->userphoto,
                ];
            }
        } catch (Throwable $e) {
            // 取不到登录态时按未登录处理
        }
        return null;
    }

    private static function basePath(): string
    {
        $path = '';
        try {
            $path = (string)Site::getConfig('basePath');
        } catch (Throwable $e) {
            $path = '';
        }
        if ($path !== '') {
            return $path;
        }
        // 站点配置不可用时按入口脚本反推，保证 base 标签不空
        $script = str_replace('\\', '/', (string)($_SERVER['SCRIPT_NAME'] ?? ''));
        $dir = rtrim(str_replace('/index.php', '', $script), '/');
        return $dir === '' ? '/' : $dir . '/';
    }

    private static function debug(): bool
    {
        $flag = null;
        try {
            $flag = Site::getConfig('debug');
        } catch (Throwable $e) {
            $flag = null;
        }
        if ($flag === null) {
            $flag = getenv('PE_DEBUG');
        }
        return $flag === true || $flag === 1 || $flag === '1' || $flag === 'true' || $flag === 'on';
    }

    private static function errorId(): string
    {
        return date('Ymd-His') . '-' . substr(md5(uniqid('', true)), 0, 6);
    }

    private static function loginUrl(): string
    {
        $endpoint = '';
        try {
            $route = DI(RequestInterface::class)->getRoute();
            $endpoint = is_array($route) ? strtolower((string)($route[1] ?? '')) : '';
        } catch (Throwable $e) {
            $endpoint = '';
        }
        $group = $endpoint === 'phone' ? 'phone' : 'app';
        $login = self::basePath() . 'index.php/user/' . $group . '/login';
        $target = (string)($_SERVER['REQUEST_URI'] ?? '');
        if ($target === '') {
            return $login;
        }
        return $login . '?redirect=' . rawurlencode($target);
    }

    private static function sendHeaders(int $status): void
    {
        while (ob_get_level() > 0) {
            ob_end_clean();
        }
        http_response_code($status);
        header('Content-Type: text/html; charset=utf-8');
        header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');
        header('Pragma: no-cache');
        header('X-Content-Type-Options: nosniff');
        header('X-Frame-Options: SAMEORIGIN');
        if ($status === 404 || $status === 403) {
            header('X-Robots-Tag: noindex');
        }
    }

    private static function outputJson(int $status, string $message): void
    {
        $meta = self::META[$status] ?? self::META[500];
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        header('Cache-Control: no-store');
        echo json_encode([
            'code' => $status,
            'error' => $message !== '' ? $message : $meta['summary'],
        ], JSON_UNESCAPED_UNICODE);
    }

    /**
     * 最后一道兜底：纯内联 HTML，不依赖模板、样式和配置
     */
    private static function outputPlain(int $status): void
    {
        $status = self::normalizeCode($status);
        $meta = self::META[$status] ?? self::META[500];
        if (!headers_sent()) {
            http_response_code($status);
            header('Content-Type: text/html; charset=utf-8');
            header('Cache-Control: no-store');
        }
        $home = htmlspecialchars(self::homeUrl('App'), ENT_QUOTES, 'UTF-8');
        echo '<!DOCTYPE html><html lang="zh-CN"><head><meta charset="utf-8">'
            . '<meta name="viewport" content="width=device-width, initial-scale=1">'
            . '<title>' . $status . ' ' . htmlspecialchars($meta['title'], ENT_QUOTES, 'UTF-8') . '</title></head>'
            . '<body style="margin:0;font-family:system-ui,-apple-system,\'Microsoft YaHei\',sans-serif;background:#f5f7fa;color:#1f2937">'
            . '<div style="max-width:520px;margin:15vh auto 0;padding:0 20px;text-align:center">'
            . '<p style="font-size:72px;font-weight:700;line-height:1;margin:0;color:#02756e">' . $status . '</p>'
            . '<p style="font-size:18px;margin:14px 0 0">' . htmlspecialchars($meta['title'], ENT_QUOTES, 'UTF-8') . '</p>'
            . '<p style="font-size:14px;color:#6b7280;margin:8px 0 0">' . htmlspecialchars($meta['summary'], ENT_QUOTES, 'UTF-8') . '</p>'
            . '<p style="margin-top:26px"><a href="' . $home . '" style="color:#02756e;text-decoration:none">回到首页</a></p>'
            . '</div></body></html>';
    }

    private static function log(Throwable $e): void
    {
        try {
            $path = (string)Site::getConfig('errorLogPath');
            if ($path === '') {
                $path = PEPATH . '/storage/logs/error.log';
            }
            $dir = dirname($path);
            if (!is_dir($dir)) {
                @mkdir($dir, 0755, true);
            }
            @file_put_contents(
                $path,
                date('Y-m-d H:i:s') . ' - ' . $e->getMessage() . "\n" . $e->getTraceAsString() . "\n\n",
                FILE_APPEND
            );
        } catch (Throwable $inner) {
            // 日志失败不影响兜底输出
        }
    }
}
