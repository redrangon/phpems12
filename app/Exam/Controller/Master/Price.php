<?php

namespace PHPEMS\App\Exam\Controller\Master;

use PHPEMS\App\Exam\Service\Model\ExamPrice;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

use PHPEMS\App\Exam\Service\Model\Basic;
class Price extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'add' => 'Add',
            'modify' => 'Modify',
            'delete' => 'Delete',
            'data' => 'Data'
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

    public function Data():array
    {
        $basicId = $this->request->basicId??null;
        if(!$basicId) error(['error' => '参数错误']);
        $basic = Basic::find($basicId);
        if(!$basic->basicId) error(['error' => '考场不存在']);
        $page = $this->request->page??1;
        if($page < 1)$page = 1;
        $limit = $this->request->limit??20;
        return ExamPrice::getQuery()
            ->where('epbasicid', $basicId)
            ->orderBy('epdays', 'ASC')
            ->orderBy('epid', 'ASC')
            ->paginate($page, $limit);
    }

    public function Delete():array
    {
        $ids = $this->request->ids??[];
        if(empty($ids)) error(['error' => '未选择要删除的记录']);
        ExamPrice::getQuery()->whereIn('epid', $ids)->delete();
        return ['msg' => '删除成功'];
    }

    public function Modify():array
    {
        $epId = $this->request->epid??null;
        if(!$epId) error(['error' => '参数错误']);
        $model = ExamPrice::find($epId);
        if(!$model->epId) error(['error' => '记录不存在']);
        $data = [
            'epbasicid' => $this->request->epbasicid??null,
            'epdays' => $this->request->epdays??null,
            'epamount' => $this->request->epamount??null,
        ];
        $data = array_filter($data,function($item){
            return $item !== null;
        });
        foreach ($data as $key => $value) {
            $model->$key = $value;
        }
        if(!$model->save()) error(['error' => '修改失败']);
        return ['msg' => '修改成功'];
    }

    public function Add():array
    {
        $data = [
            'epbasicid' => $this->request->epbasicid??null,
            'epdays' => $this->request->epdays??null,
            'epamount' => $this->request->epamount??null,
        ];
        $model = ExamPrice::fillWithInit($data);
        $result = $model->toValidate();
        if($result !== true)return $result;
        if(!$model->save()) error(['error' => '添加失败']);
        return ['msg' => '添加成功'];
    }
    public function Index():array
    {
        $basicId = intval($_GET['basicId']??0);
        if(!$basicId)error('考场不存在');
        $basic = Basic::find($basicId);
        if(!$basic->basicId)error('考场不存在');
        return [
            'tpl' => 'Price',
            'data' => [
                'basic' => $basic->getRaw()??[],
            ]
        ];
    }
}