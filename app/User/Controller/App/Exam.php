<?php

namespace PHPEMS\App\User\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\User\Service\UserService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Exam extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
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
     * 我的考场 JSON：按考场授权到期时间过滤，分页返回
     */
    public function Data(): array
    {
        $page = intval($this->request->page ?? 1);
        $limit = intval($this->request->limit ?? 9);
        $user = $this->request->getUser();
        $data = ExamService::getBasicQueryWithMember()
            ->select(['basicid', 'basic', 'basicthumb', 'basicdescribe', 'emendtime'])
            ->where('empassport', $user->userpassport)
            ->where('emendtime', '>', TIME)
            ->orderBy('emid', 'DESC')
            ->paginate($page, $limit);
        array_walk($data['data'], function (&$item) {
            $item['emendtime'] = date('Y-m-d', intval($item['emendtime']));
        });
        return $data;
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Exam',
            'data' => [
                'menu' => UserService::appMenu('exam')
            ]
        ];
    }
}
