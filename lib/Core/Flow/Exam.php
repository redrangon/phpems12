<?php

namespace PHPEMS\Lib\Core\Flow;

use PHPEMS\App\Exam\Service\Model\ExamSession;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\Lib\Core\Request\RequestInterface;


class Exam
{
    public function __construct(
        private readonly RequestInterface $request
    ){}
    private function init():ExamSession | Error
    {
        $user = $this->request->getUser();
        // 未登录时不继续，避免 $user 为空导致 findByPassport 类型错误
        if(!$user?->userpassport)error(['error' => '请先登录后进入考场','code' => 401]);
        $session = ExamSession::findByPassport($user->userpassport);
        if(!$session->esid) {
            error(['error' => '会话不存在']);
        }
        $basic = Basic::find($session->esbasicid);
        if(!$basic->basicid) {
            error(['error' => '课程不存在']);
        }
        $basic->basicexam = json_decode($basic->basicexam, true);
        $basic->basicpoint = json_decode($basic->basicpoint, true);
        $intime = 1;
        if(($basic->basicexam['opentime']??false) && strtotime($basic->basicexam['opentime']) > TIME)
        {
            $intime = 0;
        }
        if(($basic->basicexam['closetime']??false) && strtotime($basic->basicexam['closetime']) < TIME)
        {
            $intime = 0;
        }
        $basic->intime = $intime;
        $this->request->setStore('session', $session);
        $this->request->setStore('basic', $basic);
        return $session;
    }

    public function handle(callable $next)
    {
        $result = $this->init();
        if($result instanceof Error)
        {
            return $result;
        }
        else
        {
            return $next();
        }
    }
}