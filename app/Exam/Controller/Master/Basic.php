<?php

namespace PHPEMS\App\Exam\Controller\Master;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\ExamCategory;
use PHPEMS\App\Exam\Service\Model\ExamPaper;
use PHPEMS\App\Exam\Service\Model\ExamPaperSession;
use PHPEMS\App\Exam\Service\Model\History;
use PHPEMS\App\Exam\Service\Model\HistoryDetail;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\App\Exam\Service\Model\Section;
use PHPEMS\Lib\AI\AIClient;
use PHPEMS\App\Exam\Service\Model\Point;

use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Basic extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'modify' => 'Modify',
            'delete' => 'Delete',
            'add' => 'Add',
            'item' => 'Item'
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
     * 添加操作
     */
    public function Add(): array
    {
        // 获取请求数据
        $data = [
            'basic' => $this->request->basic??null,
            'basicthumb' => $this->request->basicthumb??"",
            'basiccatid' => $this->request->basiccatid??null,
            'basicsubjectid' => $this->request->basicsubjectid??null,
            'basicfacetime' => $this->request->basicfacetime??0,
            'basicdescribe' => $this->request->basicdescribe??"",
            'basictext' => $this->request->basictext??"",
        ];
        $model = \PHPEMS\App\Exam\Service\Model\Basic::fillWithInit($data);
        $result = $model->toValidate();
        if(!$model->save()) error(['error' => '添加失败']);
        return ['msg' => '添加成功'];
    }

    /**
     * 修改操作
     */
    public function Modify():array
    {
        // TODO: 实现修改逻辑
        // 示例：
        $basicId = $this->request->basicid??false;
        $model = \PHPEMS\App\Exam\Service\Model\Basic::find($basicId);
        if(!$model->basicid) error(['error' => '记录不存在']);
        $data = [
            'basic' => $this->request->basic??null,
            'basiccatid' => $this->request->basiccatid??null,
            'basicsubjectid' => $this->request->basicsubjectid??null,
            'basicfacetime' => $this->request->basicfacetime??null,
            'basicthumb' => $this->request->basicthumb??null,
            'basicdescribe' => $this->request->basicdescribe??null,
            'basicpoint' => $this->request->basicpoint??null,
            'basicexam' => $this->request->basicexam??null,
            'basictext' => $this->request->basictext??null,
        ];
        if($data['basicpoint'])
        {
            $points = Point::getQuery()->select(['pointid','pointsectionid'])
                ->whereIn('pointid',$data['basicpoint'])
                ->orderBy('pointsequence','desc')
                ->orderBy('pointid','asc')
                ->get();
            $tmpData = [];
            foreach($points as $point)
            {
                $tmpData[$point['pointsectionid']][] = $point['pointid'];
            }
            $data['basicpoint'] = $tmpData;
        }
        $data = array_filter($data,function($item){
            return $item !== null;
        });
        foreach ($data as $key => $value) {
            if(in_array($key, ['basicpoint','basicexam'])){
                $model->$key = json_encode($value,JSON_UNESCAPED_UNICODE);
            }
            else $model->$key = $value;
        }
        if(!$model->save()) error('修改失败');
        return ['msg' => '修改成功'];
    }

    /**
     * 删除操作
     */
    public function delete():array
    {
        // TODO: 实现删除逻辑
        // 示例：
        $ids = $this->request->ids??[];
        if(empty($ids)) error('未选择要删除的记录');
        \PHPEMS\App\Exam\Service\Model\Basic::getQuery()->whereIn('basicid', $ids)->delete();

        return ['msg' => '删除成功'];
    }

    /**
     * 获取数据列表
     */
    public function Data(): array
    {
        // TODO: 实现数据查询逻辑
        // 示例：
        $query = \PHPEMS\App\Exam\Service\Model\Basic::getQuery()->select(['basicid','basic','basiccatid','basicfacetime','basicnumber','basicsubjectid','basicthumb','basicdescribe','basictext'])->orderBy('basicid', 'DESC');
        $page = $this->request->page ?? 1;
        $limit = $this->request->limit ?? 20;
        $search = $this->request->search;
        if($search) {
            if($search['basicid']??false)$query->where('basicid', $search['basicid']);
            if($search['keyword']??false)$query->where('basic', 'like', '%'.$search['keyword'].'%');
            if($search['basicsubjectid']??false)$query->where('basicsubjectid', $search['basicsubjectid']);
            if($search['basiccatid']??false)$query->where('basiccatid', $search['basiccatid']);
        }
        $data = $query->paginate($page, $limit);
        array_walk($data['data'],function(&$item){
            $category = ExamCategory::find($item['basiccatid']);
            $subject = Subject::find($item['basicsubjectid']);
            $item['category'] = $category->catName;
            $item['subject'] = $subject->subject;
        });
        return $data;
    }

    public function Item(): array
    {
        $basicid = $this->request->basicid;
        $basic = \PHPEMS\App\Exam\Service\Model\Basic::find($basicid)->getRaw();
        if($basic??false){
            $sections = Section::getQuery()->select(['sectionid','section'])
                ->where('sectionsubjectid',$basic['basicsubjectid'])
                ->orderBy('sectionsequence', 'DESC')
                ->orderBy('sectionid', 'DESC')
                ->get();
            $sectionIds = array_column($sections,'sectionid');
            $sections = array_column($sections,'section','sectionid');
            $points = Point::getQuery()->select(['pointid','point','pointsectionid'])
                ->whereIn('pointsectionid',$sectionIds)
                ->orderBy('pointsequence', 'DESC')
                ->orderBy('pointid', 'DESC')
                ->get();
            $children = [];
            foreach($points as $point)
            {
                $children[$point['pointsectionid']][] = [
                    'id' => $point['pointid'],
                    'label' => $point['point']
                ];
            }
            $basic['points'] = [];
            foreach($sections as $key => $section)
            {
                $basic['points'][] = [
                    'id' => 'section_'.$key,
                    'label' => $section,
                    'children' => $children[$key]
                ];
            }
            $papers = ExamPaper::getQuery()->select(['examid','exam'])->where('examsubject',$basic['basicsubjectid'])->get();
            $basic['papers'] = [];
            foreach($papers as $paper)
            {
                $basic['papers'][] = [
                    'label' => $paper['exam'],
                    'value' => $paper['examid']
                ];
            }
            $basic['basicpoint'] = json_decode($basic['basicpoint'])??(object)[];
            $basic['basicexam'] = json_decode($basic['basicexam'])??(object)[];
        }
        return $basic??[];
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Basic',
        ];
    }
}
