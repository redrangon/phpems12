<?php

namespace PHPEMS\App\User\Controller\Phone;

use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Register extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Tpl'];

    static public function getRoutes(): array
    {
        return ['index' => 'Index'];
    }

    static public function withFlows($action = 'index'): array
    {
        return self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'): array
    {
        return [];
    }

    public function Index(): array
    {
        return ['tpl' => 'Register'];
    }
}
