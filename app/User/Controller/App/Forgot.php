<?php

namespace PHPEMS\App\User\Controller\App;

use PHPEMS\App\User\Service\Model\User;
use PHPEMS\App\User\Service\Model\UserGroup;
use PHPEMS\App\User\Service\Model\UserLog;
use PHPEMS\App\User\Service\Model\UserRandCode;
use PHPEMS\App\User\Service\UserService;
use PHPEMS\Lib\Auth\Auth;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

use PHPEMS\Lib\Utils\Captcha;
use PHPEMS\Lib\Utils\Env;
use PHPEMS\Lib\Utils\Messenger\MessengerProvider;


class Forgot extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'findcode' => 'SendFindPasswordCode',
            'findpassword' => 'FindPassWord',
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

    public function SendFindPasswordCode(): array
    {
        $username = $this->request->username??null;
        $useremail = $this->request->useremail??null;
        $captchaId = $this->request->captchaId;
        $captcha = $this->request->captcha;
        if (empty($username) || empty($useremail) || empty($captchaId) || empty($captcha)) error(['error' => '错误的参数']);
        if(!Captcha::verify($captcha, $captchaId))error(['error' => '验证码错误']);
        $user = User::findByUserName($username);
        if(!$user->userId)error(['error' => '用户名不存在']);
        if($user->userEmail != $useremail)error(['error' => '用户名与邮箱不匹配']);
        $randCode = UserRandCode::findByTargetAndType($user->userEmail,'findpassword');
        if($randCode->urcId && ($randCode->urcSendTime + 120 > TIME))error(['error' => '验证码发送过于频繁'.$randCode->urcId.'|'.($randCode->urcSendTime + 120).'|'.TIME]);
        $codeString = rand(100000,999999);
        $randCode = UserRandCode::fillWithInit([
            'urctarget' => $user->userEmail,
            'urctype' => 'findpassword',
            'urcsendtime' => TIME,
            'urcstring' => $codeString
        ]);
        $message = [
            'subject' => '找回密码验证码',
            'content' => "您的找回密码验证码是{$codeString},请在".date('Y-m-d H:i:s',TIME + 300)."前输入并验证！",
        ];
        $result = MessengerProvider::sendMessage($user->userEmail,$message);
        if($result === true)
        {
            $randCode->save();
            return ['msg' => '短信发送成功'];
        }
        else error('短信发送失败');
    }

    public function FindPassWord():array
    {
        $username = $this->request->username??null;
        $useremail = $this->request->useremail??null;
        $codeString = $this->request->randcode??null;
        $userpassword = $this->request->userpassword??null;
        if (empty($username) || empty($useremail) || empty($userpassword) || empty($codeString)) error(['error' => '错误的参数']);
        $user = User::findByUserName($username);
        if(!$user->userId)error(['error' => '用户名不存在']);
        if($user->userEmail != $useremail)error(['error' => '用户名与邮箱不匹配']);
        $randCode = UserRandCode::findByTargetAndType($useremail,'findpassword');
        if($randCode->urcSendTime + 300 < TIME)error(['error' => '验证码已过期']);
        if($randCode->urcString == $codeString)
        {
            $userpassword = password_hash($userpassword, PASSWORD_DEFAULT);
            if($userpassword == $user->userpassword)error(['error' => '密码不能与原密码一样']);
            $user->userpassword = $userpassword;
            if($user->save())
            {
                $randCode->delete();
                return ['msg' => '密码修改成功'];
            }
            else error(['error' => '密码修改失败，请稍后尝试']);
        }
        else error(['error' => '验证码对比失败']);
    }

    public function index(): array
    {
        return [
            'tpl' => 'Forgot'
        ];
    }
}