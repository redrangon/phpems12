<?php

namespace PHPEMS\App\Plugin\Controller\Master;

use PHPEMS\App\Plugin\Service\PluginManager;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Module extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@admin', 'Json'];

    static public function getRoutes(): array
    {
        return [
            'data' => 'Data',
            'detail' => 'Detail',
            'scan' => 'Scan',
            'enable' => 'Enable',
            'disable' => 'Disable',
            'remove' => 'Remove',
        ];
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
        error(['error' => '插件管理接口不存在', 'code' => 404]);
    }

    public function Data(): array
    {        $search = $this->request->search;
        return PluginManager::list(
            is_array($search) ? $search : [],
            (int)($this->request->page ?? 1),
            (int)($this->request->limit ?? 20),
            $this->userId()
        );
    }

    public function Detail(): array
    {
        return PluginManager::detail((string)($this->request->key ?? ''), $this->userId());
    }

    public function Scan(): array
    {
        return PluginManager::scan($this->userId());
    }

    public function Enable(): array
    {
        return PluginManager::enable((string)($this->request->key ?? ''), $this->userId());
    }

    public function Disable(): array
    {
        return PluginManager::disable((string)($this->request->key ?? ''), $this->userId());
    }

    public function Remove(): array
    {
        return PluginManager::remove((string)($this->request->key ?? ''), $this->userId());
    }

    private function userId(): int
    {
        $user = $this->request->getUser();
        return (int)($user->userid ?? 0);
    }
}
