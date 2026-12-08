<?php

namespace PHPEMS\App\Demo\Controller\Master;

use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@admin', 'Json'];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
            'status' => 'Status',
        ];
    }

    static public function withFlows($action = 'index'): array
    {
        $flows = [
            'index' => ['Tpl'],
            'status' => ['Json'],
        ];
        return $flows[$action] ?? self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'): array
    {
        $outFlows = [
            'index' => ['Json'],
        ];
        return $outFlows[$action] ?? [];
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Index',
        ];
    }

    public function Status(): array
    {
        return [
            'msg' => 'Demo 插件路由可访问',
            'plugin' => 'demo',
            'time' => date('Y-m-d H:i:s'),
        ];
    }
}
