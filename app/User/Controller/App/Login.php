<?php

namespace PHPEMS\App\User\Controller\App;

use PHPEMS\App\User\Service\Model\User;
use PHPEMS\App\User\Service\Model\UserGroup;
use PHPEMS\App\User\Service\Model\UserLog;
use PHPEMS\App\User\Service\Model\UserRandCode;
use PHPEMS\App\User\Service\UserService;
use PHPEMS\Lib\Auth\Auth;
use PHPEMS\Lib\Http\Cookie;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

use PHPEMS\Lib\Utils\Captcha;
use PHPEMS\Lib\Utils\Env;
use PHPEMS\Lib\Utils\Messenger\MessengerProvider;


class Login extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Json'];

    static public function getRoutes():array
    {
        return [
            'login' => 'Login',
            'logout' => 'Logout',
            'setting' => 'Setting'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Auth@handle','Tpl']);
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

    public function Setting():array
    {
        return UserService::getUserAppConfig();
    }

    public function Logout(): array
    {
        Auth::logout();
        return ['message' => '退出成功'];
    }

    public function Login(): array
    {
        $username = $this->request->username;
        $password = $this->request->password;
        $captchaId = $this->request->captchaId;
        $captcha = $this->request->captcha;
        if($username && $password && $captchaId && $captcha)
        {
            if(!Captcha::verify($captcha, $captchaId))error(['error' => '验证码错误']);
            $user = User::findByUserName($username);
            if($user->validatePassword($password))
            {
                $token = Auth::login([
                    'userid' => $user->userid,
                ]);
                UserLog::fillWithInit([
                    'uluserid' => $user->userid,
                    'ulip' => Env::getClientIp(),
                    'ultime' => TIME,
                    'ulclient' => Env::getClientEnv()
                ])->save();
                Cookie::queue('token', $token, 1800);
                return ['msg' => '登录成功'];
            }
            else error(['error' => '用户名或密码错误']);
        }
        else error(['error' => '缺少参数']);
    }

    public function index(): array
    {
        return [
            'tpl' => 'Login'
        ];
    }
}