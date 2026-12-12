<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamSession;
use PHPEMS\App\Exam\Service\Model\Favor as FavorModel;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\Model\QuestionType;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 试题收藏
 * favor / unfavor 只依赖登录态，练习题、阅卷详情都能直接调用
 * index 为收藏列表页（SSR），data 为列表接口（分页）
 */
class Favor extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth','Json'];
    protected ?ExamSession $session = null;
    protected ?Basic $basic = null;

    public function __construct(protected RequestInterface $request)
    {
        parent::__construct($this->request);
        $session = $this->request->getStore('session');
        $this->session = $session instanceof ExamSession ? $session : null;
        $basic = $this->request->getStore('basic');
        if($basic instanceof Basic)
        {
            // Exam 流程里 basicexam 已解码，这里统一兜底成数组
            if(!is_array($basic->basicexam))$basic->basicexam = json_decode((string)$basic->basicexam, true) ?: [];
            $this->basic = $basic;
        }
    }

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'favor' => 'Favor',
            'unfavor' => 'UnFavor'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => ['Auth','Exam','Tpl'],
            'data' => ['Auth','Exam','Json'],
            // 收藏/取消收藏不要求存在考试会话，阅卷页也能直接操作
            'favor' => ['Auth@user','Json'],
            'unfavor' => ['Auth@user','Json'],
        ];
        return $flows[$action] ?? static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    /**
     * 正式考试期间不允许使用练习类功能
     */
    private function isFormal(): bool
    {
        return $this->basic && intval($this->basic->basicexam['model'] ?? 0) === 2;
    }

    public function UnFavor(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能取消收藏']);
        $questionId = intval($this->request->questionId ?? 0);
        if(!$questionId)error(['error' => '错误的试题ID']);
        $user = $this->request->getUser();
        if(!$user?->userpassport)error(['error' => '请您先登录','code' => 401]);
        FavorModel::getQuery()->where('favorquestionid', $questionId)
            ->where('favorpassport', $user->userpassport)
            ->delete();
        return ['msg' => '已取消收藏'];
    }

    public function Favor(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能收藏试题']);
        $questionId = intval($this->request->questionId ?? 0);
        if(!$questionId)error(['error' => '错误的试题ID']);
        $user = $this->request->getUser();
        if(!$user?->userpassport)error(['error' => '请您先登录','code' => 401]);
        $favor = FavorModel::getQuery()->where('favorquestionid', $questionId)
            ->where('favorpassport', $user->userpassport)
            ->first();
        if($favor)return ['msg' => '已在收藏中'];
        $favor = new FavorModel([
            'favorpassport' => $user->userpassport,
            'favorsubjectid' => intval($this->basic?->basicsubjectid ?? 0),
            'favorquestionid' => $questionId,
            'favortime' => TIME
        ]);
        $favor->save();
        return ['msg' => '收藏成功'];
    }

    /**
     * 收藏列表接口：当前账号的全部收藏（跨考场），按收藏时间倒序
     */
    public function Data(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能查看收藏']);
        $page = max(1, intval($this->request->page ?? 1));
        $limit = max(1, intval($this->request->limit ?? 10));
        return $this->loadFavors($page, $limit);
    }

    /**
     * 收藏列表页（服务端直出第一页，翻页与取消收藏走接口）
     */
    public function Index(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能查看收藏']);
        $limit = 10;
        $result = $this->loadFavors(1, $limit);
        $basic = $this->basic;
        return [
            'tpl' => 'Favor',
            'data' => [
                'pageTitle' => '习题收藏',
                'metaDescription' => (string)($basic->basicdescribe ?? ''),
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid ?? 0),
                'basic' => [
                    'basicid' => intval($basic->basicid ?? 0),
                    'basic' => (string)($basic->basic ?? ''),
                ],
                'menu' => ExamService::appMenu('favorite',intval($basic->basicexam['model'] ?? 0)),
                'types' => $this->typeTabs(),
                'favors' => $result['data'],
                'total' => intval($result['total'] ?? 0),
                'limit' => $limit,
            ]
        ];
    }

    /**
     * 收藏记录 + 题目快照，统一整理成模板/接口字段
     */
    private function loadFavors(int $page, int $limit): array
    {
        $user = $this->request->getUser();
        $query = ExamService::getFavorQueryWithQuestion()
            ->select([
                'favorid','favorquestionid','favortime','favorsubjectid',
                'question','questiontype','questionhtml','questionanswer','questiondescribe','questionparent','questionlevel'
            ])
            ->where('favorpassport', (string)($user?->userpassport ?? ''))
            ->orderBy('favorid', 'DESC');
        $result = $query->paginate($page, $limit);
        $types = $this->typeMeta();
        $rows = [];
        foreach((array)($result['data'] ?? []) as $row)
        {
            $typeId = intval($row['questiontype'] ?? 0);
            $options = RenderService::optionList($row['questionhtml'] ?? []);
            $answer = trim((string)($row['questionanswer'] ?? ''));
            $letters = strtoupper((string)preg_replace('/[^A-Za-z]/', '', $answer));
            $optionList = [];
            foreach($options as $option)
            {
                $optionList[] = [
                    'letter' => $option['value'],
                    'text' => $option['text'],
                    'correct' => $letters !== '' && str_contains($letters, $option['value']),
                ];
            }
            $parentId = intval($row['questionparent'] ?? 0);
            $parent = '';
            if($parentId > 0)
            {
                $parentQuestion = Question::find($parentId);
                $parent = trim((string)($parentQuestion->question ?? ''));
            }
            $rows[] = [
                'favorid' => intval($row['favorid'] ?? 0),
                'id' => intval($row['favorquestionid'] ?? 0),
                'typeId' => $typeId,
                'typeName' => (string)($types[$typeId]['name'] ?? ('题型' . $typeId)),
                'tagClass' => RenderService::typeTagClass($typeId),
                'levelName' => RenderService::levelName(intval($row['questionlevel'] ?? 1)),
                'timeText' => RenderService::dateText(intval($row['favortime'] ?? 0) ?: null, 'Y-m-d'),
                'contentHtml' => nl2br(e(trim((string)($row['question'] ?? '')))),
                'hasParent' => $parent !== '',
                'parentHtml' => $parent !== '' ? nl2br(e($parent)) : '',
                'options' => $optionList,
                'isChoice' => (bool)$optionList,
                'answer' => $answer,
                'explainHtml' => nl2br(e(trim((string)($row['questiondescribe'] ?? '')))),
                'hasExplain' => trim((string)($row['questiondescribe'] ?? '')) !== '',
            ];
        }
        $result['data'] = $rows;
        return $result;
    }

    /**
     * 题型 id => 名称
     */
    private function typeMeta(): array
    {
        $map = [];
        foreach(QuestionType::getQuery()->get() as $row)
        {
            $map[intval($row['questid'] ?? 0)] = ['name' => (string)($row['questype'] ?? '')];
        }
        return $map;
    }

    /**
     * 页面筛选用的题型选项
     */
    private function typeTabs(): array
    {
        $items = [];
        foreach($this->typeMeta() as $id => $meta)
        {
            $items[] = ['id' => $id, 'name' => $meta['name']];
        }
        return $items;
    }
}
