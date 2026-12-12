<?php

namespace PHPEMS\App\User\Controller\Master;

use PHPEMS\App\User\Service\Model\User as UserModel;
use PHPEMS\App\User\Service\Model\UserExpense;
use PHPEMS\App\User\Service\Model\UserMoney;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Coin extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'save' => 'Save'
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

    public function Save(): array
    {
        if (strtoupper((string)($_SERVER['REQUEST_METHOD'] ?? 'GET')) !== 'POST') {
            error(['error' => '请求方式错误，请使用 POST']);
        }

        $passport = trim((string)($this->request->passport ?? ''));
        $coin = (int)($this->request->coin ?? 0);
        if ($passport === '') error(['error' => '请选择用户']);
        if ($coin <= 0) error(['error' => '积分数必须大于0']);
        if ($coin > 1000000) error(['error' => '单次充值积分不能超过1000000']);

        $targetUser = UserModel::getQuery()->where('userpassport', $passport)->first();
        if (!$targetUser) error(['error' => '用户不存在']);

        $user = $this->request->getUser();
        $db = UserMoney::getDB();
        $db->beginTransaction();
        try {
            $row = UserMoney::getQuery()
                ->where('umpassport', $passport)
                ->lockForUpdate()
                ->first();
            $userMoney = new UserMoney($row ?? []);
            if (!$userMoney->umpassport) {
                $userMoney->umpassport = $passport;
                $userMoney->umamount = 0;
            }
            $userMoney->umamount = (int)$userMoney->umamount + $coin;
            if (!$userMoney->save()) throw new \RuntimeException('积分更新失败');

            $expense = UserExpense::fillWithInit([
                'uepassport' => $passport,
                'ueamount' => -1 * $coin,
                'uetime' => TIME,
                'ueuserid' => $user->userid,
                'uedescribe' => '管理员'.$user->username.'积分充值'
            ]);
            if (!$expense->save()) throw new \RuntimeException('消费日志写入失败');

            $result = [
                'umamount' => (int)$userMoney->umamount,
                'ueid' => (int)$expense->ueid
            ];
            $db->commit();
            return $result;
        } catch (\Throwable $e) {
            try {
                $db->rollBack();
            } catch (\Throwable $rollbackError) {
                // 事务已结束或连接已断开时，保留原始异常
            }
            throw $e;
        }
    }

    public function Data(): array
    {
        $search = $this->request->search??null;
        $page = $this->request->page??1;
        $limit = $this->request->limit??10;
        $passport = $this->request->passport??null;
        if(!$passport)error(['error' => '请选择用户']);
        $query = UserExpense::getQuery()
            ->where('uepassport' , $passport)
            ->orderBy('ueid', 'DESC');
        if($search['range']??false)
        {
            $query->where('uetime', '>=', strtotime($search['range'][0])??0);
            $query->where('uetime', '<=', strtotime($search['range'][1])??TIME);
        }
        $data = $query->paginate($page,$limit);
        array_walk($data['data'],function(&$item){
            $item['uetime'] = date('Y-m-d H:i:s',$item['uetime']);
        });
        return $data;
    }

    public function Index(): array
    {
        return [];
    }
}