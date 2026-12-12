<?php

namespace PHPEMS\Lib\Core\Flow;

use PHPEMS\App\Course\Service\Model\CourseSession;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\Lib\Core\Request\RequestInterface;


readonly class Course
{
    public function __construct(
        private RequestInterface $request
    ){}
    private function init(): void
    {
        $user = $this->request->getUser();
        // 未登录时不继续，避免 $user 为空导致 findByPassport 类型错误
        if(!$user?->userpassport)error(['error' => '请先登录后进入课程','code' => 401]);
        $session = CourseSession::findByPassport($user->userpassport);
        if(!$session->csnid) {
            error(['error' => '会话不存在']);
        }
        $subject = CourseSubject::find($session->csncsid);
        if(!$subject->csid) {
            error(['error' => '课程不存在']);
        }
        $this->request->setStore('session', $session);
        $this->request->setStore('subject', $subject);
    }

    public function handle(callable $next)
    {
        $this->init();
        return $next();
    }
}