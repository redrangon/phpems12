<?php

namespace PHPEMS\App\User\Controller\Master;

use Exception;
use PDOException;
use PHPEMS\App\Core\Service\Model\App;
use PHPEMS\App\Member\Service\Model\Member;
use PHPEMS\App\User\Service\Model\UserGroup;
use PHPEMS\App\User\Service\Model\UserLog;
use PHPEMS\App\User\Service\Model\UserMoney;
use PHPEMS\App\User\Service\UserService;
use PHPEMS\Lib\Core\Request\Json;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

use PHPEMS\Lib\Utils\Env;
use PHPEMS\Lib\Utils\ExcelProvider;
use PHPEMS\Lib\Utils\FileProvider;
use Throwable;

class Setting extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'getconfig' => 'getConfig',
            'setconfig' => 'setConfig',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Tpl']);
        }
        return static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [
            'index' => ['Json']
        ];
        return $outFlows[$action]??[];
    }

    public function getConfig():array
    {
        return UserService::getUserAppConfig();
    }

    public function setConfig():array
    {
        $config = [
            'closeregist' => $this->request->closeregist??0,
            'loginmodel' => $this->request->loginmodel??0,
            'userverify' => $this->request->userverify??0,
            'emailverify' => $this->request->emailverify??0,
            'emailaccount' => $this->request->emailaccount??'',
            'emailpassword' => $this->request->emailpassword??''
        ];
        $app = App::getAppByCode('user');
        $app->appsetting = json_encode($config, JSON_UNESCAPED_UNICODE);
        if(!$app->save())error(['error' => '修改失败']);
        return ['msg'=>'设置成功'];
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Setting'
        ];
    }
}