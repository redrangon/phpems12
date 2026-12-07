<?php

namespace PHPEMS\App\Core\Controller\Phone;

use PHPEMS\App\Cert\Service\Model\CertMember;
use PHPEMS\App\Core\Service\HomeService;
use PHPEMS\App\Course\Service\Model\CourseMember;
use PHPEMS\App\Exam\Service\Model\ExamMember;
use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\Auth\Auth;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth','Tpl'];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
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
        $data = HomeService::getHomeData();
        // 首页「我的」概览：游客与已登录用户共用同一套卡片
        $mine = [
            'loggedin' => false,
            'displayname' => '未登录用户',
            'subtitle' => '登录后同步学习与考试记录',
            'actionText' => '登录',
            'actionUrl' => 'index.php/user/phone/login?redirect=' . rawurlencode($_SERVER['REQUEST_URI'] ?? ''),
            'avatar' => '',
            'courseCount' => 0,
            'examCount' => 0,
            'certCount' => 0,
        ];

        $user = $this->request->getUser();
        if ($user->userid) {
            $passport = (string)$user->userpassport;
            $mine['loggedin'] = true;
            $mine['displayname'] = trim((string)($user->usertruename ?: $user->username)) ?: '用户';
            $mine['subtitle'] = '学习与考试记录已同步';
            $mine['avatar'] = (string)$user->userphoto;
            $mine['courseCount'] = CourseMember::getQuery()
                ->where('cmpassport', $passport)
                ->where('cmendtime', '>', TIME)
                ->count();
            $mine['examCount'] = ExamMember::getQuery()
                ->where('empassport', $passport)
                ->where('emendtime', '>', TIME)
                ->count();
            $mine['certCount'] = CertMember::getQuery()
                ->where('cempassport', $passport)
                ->where('cemexpirytime', '>', TIME)
                ->count();
        }
        $data['mine'] = $mine;

        return [
            'tpl' => 'Index',
            'data' => $data,
        ];
    }
}
