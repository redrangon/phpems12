<?php

namespace PHPEMS\App\Course\Controller\Master;

use PHPEMS\App\Core\Service\Model\App;
use PHPEMS\Lib\Core\Request\Json;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Index extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Tpl'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [];
        return $flows[$action]??static::$publicFlows;
    }
    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }
    public function Index()
    {
        return [
            'tpl' => 'Index'
        ];
    }
}