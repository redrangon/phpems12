<?php

namespace PHPEMS\App\User\Controller\App;

use PHPEMS\App\Course\Service\CourseService;
use PHPEMS\App\Course\Service\Model\CourseMember;
use PHPEMS\App\Course\Service\Model\CourseSession;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\App\User\Service\UserService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Course extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'session' => 'SetSession',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => ['Auth@user','Tpl'],
        ];
        return $flows[$action]??static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    /**
     * 我的课程列表（模板直出，卡片数据由 data 接口异步接管）
     */
    public function index(): array
    {
        return [
            'tpl' => 'Course',
            'data' => [
                'menu' => UserService::appMenu('course')
            ]
        ];
    }

    /**
     * 我的课程 JSON：按课程授权到期时间过滤，分页返回
     */
    public function Data(): array
    {
        $page = intval($this->request->page ?? 1);
        $limit = intval($this->request->limit ?? 9);
        $user = $this->request->getUser();
        $data = CourseService::getCourseSubjectQueryWithMember()
            ->select(['csid', 'cstitle', 'csthumb', 'csdescribe', 'cmendtime'])
            ->where('cmpassport', $user->userpassport)
            ->where('cmendtime', '>', TIME)
            ->orderBy('cmid', 'DESC')
            ->paginate($page, $limit);
        array_walk($data['data'], function (&$item) {
            $item['cmendtime'] = date('Y-m-d', intval($item['cmendtime']));
        });
        return $data;
    }

    /**
     * 进入学习：设置当前课程会话
     */
    public function SetSession(): array
    {
        $csId = intval($this->request->csId ?? 0);
        if (!$csId) error(['error' => '参数错误']);
        $subject = CourseSubject::find($csId);
        if (!$subject->csid) error(['error' => '课程不存在']);
        $user = $this->request->getUser();
        if (!CourseMember::findByPassportAndSubjectIdWithTime($user->userpassport, $csId)->cmid) {
            error(['error' => '您没有开通本课程']);
        }
        $session = CourseSession::findByPassport($user->userpassport);
        if (!$session->csnid) {
            $session = CourseSession::fillWithInit([
                'csnpassport' => $user->userpassport,
                'csncsid' => $csId,
            ]);
            $session->save();
        } elseif (intval($session->csncsid) != $csId) {
            $session->csncsid = $csId;
            $session->save();
        }
        return ['msg' => '设置成功'];
    }
}