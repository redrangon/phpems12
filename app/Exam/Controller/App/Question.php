<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\App\Exam\Service\Model\Basic as BasicModel;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Question as QuestionModel;
use PHPEMS\App\Exam\Service\Model\QuestionType;
use PHPEMS\App\Exam\Service\Model\Relation;
use PHPEMS\App\Exam\Service\Model\Section;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


/**
 * 试题库：页面直出、题目分页、题目详情、板块/知识点选项
 * 全组动作都依赖考场会话（Exam 流写入 store 的 basic），所以默认流统一为登录 + 考场 + Json
 */
class Question extends Controller implements ControllerInterface
{

    static protected array $publicFlows = ['Auth@user','Exam','Json'];

    protected BasicModel $basic;

    public function __construct(protected RequestInterface $request)
    {
        parent::__construct($this->request);
        // Exam 流程会把考场数据写入 store，试题范围由 basicpoint / basicexam 决定
        $basic = $this->request->getStore('basic');
        if($basic instanceof BasicModel)
        {
            if(!is_array($basic->basicexam))$basic->basicexam = json_decode((string)$basic->basicexam, true) ?: [];
            if(!is_array($basic->basicpoint))$basic->basicpoint = json_decode((string)$basic->basicpoint, true) ?: [];
            $this->basic = $basic;
        }
    }

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'detail' => 'QuestionDetail',
            'point' => 'SectionPoint',
            'subject' => 'Subject'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            // 试题库页面是服务端直出的 HTML，覆盖响应层
            'index' => ['Auth@user','Exam','Tpl']
        ];
        return $flows[$action]??self::$publicFlows;
    }

    /**
     * 试题库页面（服务端直出）：筛选条件 + 题型选项，题目列表由 data 分页接口提供
     * 试题范围与 data 一致：本考场知识点下的题目
     */
    public function Index(): array
    {
        if(intval($this->basic->basicexam['model'] ?? 0) !== 0)
        {
            error(['error' => '管理员设置了不能浏览试题库']);
        }
        $types = [];
        foreach(QuestionType::getQuery()->select(['questid','questype'])->get() as $row)
        {
            $types[] = [
                'id' => intval($row['questid'] ?? 0),
                'name' => (string)($row['questype'] ?? '')
            ];
        }
        $basic = $this->basic;
        return [
            'tpl' => 'Question',
            'data' => [
                'pageTitle' => '试题库',
                'metaDescription' => (string)($basic->basicdescribe ?? ''),
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid ?? 0),
                'basic' => [
                    'basicid' => intval($basic->basicid ?? 0),
                    'basic' => (string)($basic->basic ?? ''),
                ],
                'menu' => ExamService::appMenu('question',intval($basic->basicexam['model'] ?? 0)),
                'types' => $types,
                'typesJson' => json_encode($types, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT),
                'sectionsJson' => json_encode($this->buildSectionPoint(), JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT),
            ]
        ];
    }

    /**
     * 题目分页 JSON：仅模拟考试（model=0）开放，范围限定在本考场知识点
     */
    public function Data(): array
    {
        if(intval($this->basic->basicexam['model'] ?? 0) !== 0)
        {
            error(['error' => '错误的模式']);
        }
        $points = $this->basicPointIds();
        $query = ExamService::getQuestionQueryWithRelation()->select(['DISTINCT questionid','question','questiontype','questionlevel','questionisparent'])
            ->whereIn('qkpointid',$points)
            ->where('questionparent',0)
            ->orderBy('questionid','ASC');
        $search = $this->request->search;
        $page = intval($this->request->page) ?: 1;
        $limit = intval($this->request->limit) ?: 20;
        if($search['questionid']??false)$query->where('questionid',$search['questionid']);
        if($search['keyword']??false)$query->where('question','like','%'.$search['keyword'].'%');
        if($search['questiontype']??false)$query->where('questiontype',$search['questiontype']);
        if($search['questionlevel']??false)$query->where('questionlevel',$search['questionlevel']);
        if($search['questionisparent']??false)$query->where('questionisparent',$search['questionisparent'] - 1);
        if($search['points']??false){
            $query->whereIn('qkpointid',$search['points']);
        }
        elseif($search['sections']??false){
            $points = [];
            foreach($search['sections'] as $section)
            {
                $points = array_merge($points,$this->basic->basicpoint[$section]??[]);
            }
            $query->whereIn('qkpointid',$points);
        }
        $result = $query->paginate($page,$limit);
        array_walk($result['data'], function (&$item) {
            $item['levelName'] = RenderService::levelName(intval($item['questionlevel'] ?? 1));
        });
        return $result;
    }

    /**
     * 题目详情 JSON：题帽题展开子题，题干 HTML 解码
     */
    public function QuestionDetail(): array
    {
        if(intval($this->basic->basicexam['model'] ?? 0) !== 0)
        {
            error(['error' => '错误的模式']);
        }
        $questionId = intval($this->request->questionid ?? 0);
        if($questionId < 1)error(['error' => '试题不存在或不在当前考场范围内', 'code' => 404]);
        $question = QuestionModel::find($questionId)->getRaw();
        if(!($question['questionid'] ?? false))error(['error' => '试题不存在或不在当前考场范围内', 'code' => 404]);

        // 子题本身没有独立知识点关系，跟随父题校验；普通题、题帽题校验自身
        $scopeQuestionId = intval($question['questionparent'] ?? 0) ?: $questionId;
        $allowedPoints = $this->basicPointIds();
        $inRange = $allowedPoints && Relation::getQuery()
            ->where('qkquestionid', $scopeQuestionId)
            ->whereIn('qkpointid', $allowedPoints)
            ->count();
        if(!$inRange)error(['error' => '试题不存在或不在当前考场范围内', 'code' => 404]);

        if($question['questionisparent'])
        {
            $children = QuestionModel::getQuery()->orderBy('questionsequence','desc')->groupBy('questionid','ASC')
                ->select(['questionid','questiontype','question','questionselect','questionselectnumber','questionselecttype','questionanswer','questiondescribe','questionsequence','questionlevel','questionhtml'])
                ->where('questionparent', '=', $questionId)
                ->get();
            array_walk($children,function(&$item){
                $item['questionhtml'] = json_decode($item['questionhtml'],true)??[];
                $item['levelName'] = RenderService::levelName(intval($item['questionlevel'] ?? 1));
            });
            $question['data'] = $children;
        }
        else $question['questionhtml'] = json_decode($question['questionhtml'],true)??[];
        $question['levelName'] = RenderService::levelName(intval($question['questionlevel'] ?? 1));
        return $question;
    }

    /**
     * 板块 / 知识点选项 JSON：试题库筛选面板用，范围来自考场配置的 basicpoint
     */
    public function SectionPoint(): array
    {
        return $this->buildSectionPoint();
    }

    /**
     * 当前考场 basicpoint 里全部知识点 ID（去重、统一为 int）。
     */
    private function basicPointIds(): array
    {
        $points = [];
        foreach((array)$this->basic->basicpoint as $ids)
        {
            foreach((array)$ids as $id)
            {
                $id = intval($id);
                if($id > 0)$points[$id] = $id;
            }
        }
        return array_values($points);
    }

    /**
     * 板块 + 知识点选项：页面直出与接口共用，保证下拉与接口口径一致
     * 返回 ['sections' => 板块列表, 'points' => [板块id => 知识点列表]]
     */
    private function buildSectionPoint(): array
    {
        $basicpoint = $this->basic->basicpoint;
        if(!$basicpoint)return ['sections' => [],'points' => []];
        $sectionIds = array_keys($basicpoint);
        $pointIds = $this->basicPointIds();
        $sections = Section::getQuery()->select(['sectionid','section'])->whereIn('sectionid', $sectionIds)
            ->orderBy('sectionsequence','ASC')->orderBy('sectionid','ASC')->get();
        $tmpPoints = Point::getQuery()->select(['pointid','point','pointsectionid'])->whereIn('pointid', $pointIds)
            ->orderBy('pointid','ASC')->get();
        $points = [];
        foreach($tmpPoints as $point)
        {
            $points[$point['pointsectionid']][] = [
                'pointid' => $point['pointid'],
                'point' => $point['point'],
            ];
        }
        return ['sections' => $sections,'points' => $points];
    }

    /**
     * 科目 JSON：用于试题库筛选面板显示所属科目
     */
    public function Subject(): array
    {
        $subject = Subject::find(intval($this->basic->basicsubjectid));
        return $subject->getRaw();
    }
}
