<?php

namespace PHPEMS\Lib\Core\Flow;

use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Plugin\Hook\Hook;


class Auth {

    public function __construct(
        private readonly RequestInterface $request
    ){}
    public function handle(callable $next)
    {
        if (\PHPEMS\Lib\Auth\Auth::check()) {
            $token = $_COOKIE['token']??null;
            if ($token && \PHPEMS\Lib\Auth\Auth::validateRequestToken($token)) {
                $userid = \PHPEMS\Lib\Auth\Auth::id();
                if($userid) {
                    $this->request->setUser(User::find($userid));
                    Hook::doAction('auth.after_user', $this->request->getUser());
                }
            }
        }
        return $next();
    }

    public function user(callable $next)
    {
        $user = $this->check();
        if($user)
        {
            $this->request->setUser($user);
            Hook::doAction('auth.after_user', $user);
        }
        return $next();
    }

    public function admin(callable $next)
    {
        $user = $this->check();
		if($user)
		{
			if($user->isAdmin())
			{
				$this->request->setUser($user);
                Hook::doAction('auth.after_user', $user);
			}
			else
			{
				error(['error' => '当前账号没有后台权限','code' => 403]);
			}
		}
		return $next();
    }

    protected function check():User | false
    {
        // 2. 检查登录状态
        if (!\PHPEMS\Lib\Auth\Auth::check()) {
            error(['error' => '请您先登录','code' => 401]);
        }

        // 3. 验证 AuthToken（防止 Session ID 单独被盗用）
        //$token = $_SERVER['HTTP_X_AUTH_TOKEN'] ?? null;
        $token = $_COOKIE['token'];
        if (!$token || !\PHPEMS\Lib\Auth\Auth::validateRequestToken($token)) {
            \PHPEMS\Lib\Auth\Auth::logout(); // 失效会话
            error(['error' => '请您再次登录','code' => 401]);
        }
        $userid = \PHPEMS\Lib\Auth\Auth::id();
        if($userid) {
            return User::find($userid);
        }
        return false;
    }
}