<?php

namespace PHPEMS\Lib\Core;
use PHPEMS\App\Task\Service\Model\TaskSchedules;
use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Plugin\Hook\Hook;
use PHPEMS\Lib\Plugin\Module\ModuleRegistry;
use Throwable;

class Router
{
    public static ?Router $instance = null;
    public array $flows = [];
    public static function getInstance(): Router
    {
        if (!self::$instance) {
            self::$instance = new self();
        }
        return self::$instance;
    }

    public static function regFlow(array $flow)
    {
        $router = self::getInstance();
        $router->flows = array_merge($router->flows, $flow);
    }

    public static function dispatch()
    {
        $router = self::getInstance();
        $request = DI(RequestInterface::class);
        $route = $request->getRoute();
        // 非法路径段会被 Request 置为 null，这里统一降级为空串，避免 ucfirst(null) 与拼类名告警
        $route = array_map(fn($item) => is_string($item) ? $item : '', (array)$route);

        // 插件被停用或依赖不满足时，整条路由统一 404；系统模块不受 appstatus 影响。
        $moduleKey = strtolower((string)($route[0] ?? ''));
        if ($moduleKey !== '' && ModuleRegistry::find($moduleKey) !== null && !ModuleRegistry::isRunnable($moduleKey)) {
            ErrorPage::render(404);
            return;
        }

        $class = 'PHPEMS\\App\\' . ucfirst($route[0]) . '\\Controller\\' . ucfirst($route[1]). '\\' . ucfirst($route[2]);
        $action = $route[3]??'index';
        if(class_exists($class))
        {
            $routes = $class::getRoutes();
            $flows = array_merge($router->flows,$class::withFlows($action));
            $flows = array_diff($flows,$class::withOutFlows($action));
            $flows = array_reverse($flows);
            $method = $routes[$action] ?? 'index';
            $next = function() use ($class,$method,$action,$route) {
                Hook::doAction('router.action.before', $class, $action, $route);
                $result = DI($class)->{$method}();
                Hook::doAction('router.action.after', $result, $class, $action, $route);
                return $result;
            };
            foreach($flows as $flow)
            {
                if(str_contains($flow,'@'))
                {
                    $flow = explode('@', $flow);
                    $flowClass = 'PHPEMS\\Lib\\Core\\Flow\\' . ucfirst($flow[0]) ;
                    $method = $flow[1];
                }
                else
                {
                    $flowClass = 'PHPEMS\\Lib\\Core\\Flow\\' . ucfirst($flow) ;
                    $method = 'handle';
                }
                $next = function() use ($flowClass,$method,$next) {
                    return DI($flowClass)->$method($next);
                };
            }
            try
            {
                $result = $next();
                Disclose::export($result);
            }
            catch (Throwable $e)
            {
                Hook::doAction('router.exception', $e, $class, $route);
                file_put_contents(
                    DI(Site::class)->errorLogPath,
                    date('Y-m-d H:i:s') . " - " . $e->getMessage() . "\n" . $e->getTraceAsString() . "\n\n",
                    FILE_APPEND
                );
                Disclose::export($e);
            }
        }else{
            // 控制器类不存在：统一走兜底 404（页面或 JSON，由请求头决定），不再输出命名空间
            ErrorPage::render(404);
        }
    }
}