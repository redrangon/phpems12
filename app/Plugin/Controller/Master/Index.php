<?php

namespace PHPEMS\App\Plugin\Controller\Master;

use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@admin', 'Json'];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Tpl']);
        }
        return static::$publicFlows;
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
}
