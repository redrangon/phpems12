<?php

namespace PHPEMS\App\Core\Controller\Master;

use PHPEMS\App\Core\Service\Model\App;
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

    public function Index(): array
    {
        return ['tpl' => 'Index'];
    }
}