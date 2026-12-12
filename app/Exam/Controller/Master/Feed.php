<?php

namespace PHPEMS\App\Exam\Controller\Master;

use PHPEMS\App\Exam\Service\Model\FeedBack;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\Core\Request\Json;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Feed extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'sign' => 'Sign',
            'delete' => 'Delete'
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

    /**
     * 修改操作
     */
    public function Sign():array
    {
        // TODO: 实现修改逻辑
        // 示例：
        $ids = $this->request->ids??null;
        if(!$ids)error(['error' => '参数错误']);
        FeedBack::getQuery()->whereIn('fbid', $ids)->update([
            'fbstatus' => 1,
            'fbdonetime' => TIME,
            'fbdoneuserid' => $this->request->getUser()->userid,
        ]);
        return ['msg' => '标记成功'];
    }

    /**
     * 删除操作
     */
    public function delete():array
    {
        // TODO: 实现删除逻辑
        // 示例：
        $ids = $this->request->ids;
        if(empty($ids)) error(['error' => '未选择要删除的记录']);
        FeedBack::getQuery()->whereIn('fbid', $ids)->delete();
        return ['msg' => '删除成功'];
    }

    /**
     * 获取数据列表
     */
    public function Data(): array
    {
        // TODO: 实现数据查询逻辑
        // 示例：
        $query = FeedBack::getQuery()->orderBy('fbid', 'DESC');
        $page = $this->request->page ?? 1;
        $limit = $this->request->limit ?? 20;
        $search = $this->request->search??null;
        if($search) {
            if($search['fbquestionid']??false)$query->where('fbquestionid', $search['fbquestionid']);
            if(($search['fbstatus']??'') !== '')$query->where('fbstatus', intval($search['fbstatus']));
        }
        $data = $query->paginate($page, $limit);
        $userIds = [];
        foreach($data['data'] as $item) {
            if($item['fbuserid'])$userIds[] = $item['fbuserid'];
            if($item['fbdoneuserid'])$userIds[] = $item['fbdoneuserid'];
        }
        $userIds = array_unique($userIds);
        $userNames = [];
        if(!empty($userIds)) {
            $users = User::getQuery()->select(['userid','username','userpassport','usertruename'])
                ->whereIn('userid', $userIds)->get();
            foreach($users as $user) {
                $userNames[$user['userid']] = $user['username'] ?: ($user['usertruename'] ?: $user['userpassport']);
            }
        }
        array_walk($data['data'], function (&$item) use ($userNames) {
            $item['fbtime'] = RenderService::dateText($item['fbtime'] ? intval($item['fbtime']) : null, 'Y-m-d H:i:s', '');
            $item['fbdonetime'] = RenderService::dateText($item['fbdonetime'] ? intval($item['fbdonetime']) : null, 'Y-m-d H:i:s', '');
            $item['fbusername'] = $userNames[$item['fbuserid']]??'';
            $item['fbdoneusername'] = $userNames[$item['fbdoneuserid']]??'';
        });
        return $data;
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Feed',
            'data' => []
        ];
    }
}
