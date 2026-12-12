<?php

namespace PHPEMS\App\User\Controller\Phone;

use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Course extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user', 'Tpl'];

    static public function getRoutes(): array
    {
        return ['index' => 'Index'];
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Course',
            'data' => [],
        ];
    }
}
