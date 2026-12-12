<?php

namespace PHPEMS\App\User\Controller\Phone;

use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user', 'Tpl'];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
            'cert' => 'CertPage',
            'modify' => 'ProfilePage',
        ];
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Index',
            'data' => [],
        ];
    }

    public function CertPage(): array
    {
        return [
            'tpl' => 'Cert',
            'data' => [],
        ];
    }

    public function ProfilePage(): array
    {
        return [
            'tpl' => 'Profile',
            'data' => [],
        ];
    }
}
