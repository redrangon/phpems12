<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\AnswerService;
use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamSession;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\Model\QuestionType;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 错题本：按当前考场展示最近答错、已掌握的题目
 */
class Wrong extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user','Exam','Json'];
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
            if(!is_array($basic->basicexam))$basic->basicexam = json_decode((string)$basic->basicexam, true) ?: [];
            $this->basic = $basic;
        }
    }

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
        ];
    }

    static public function withFlows($action = 'index'): array
    {
        $flows = [
            'index' => ['Auth','Exam','Tpl']
        ];
        return $flows[$action] ?? static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'): array
    {
        return [];
    }

    public function Index(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能查看错题本']);
        $status = $this->status();
        $typeId = intval($this->request->typeId ?? $_GET['typeId'] ?? 0);
        $result = $this->loadWrongs(1, 10, $status, $typeId);
        $basic = $this->basic;
        return [
            'tpl' => 'Wrong',
            'data' => [
                'pageTitle' => '错题重做',
                'metaDescription' => (string)($basic->basicdescribe ?? ''),
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid ?? 0),
                'basic' => [
                    'basicid' => intval($basic->basicid ?? 0),
                    'basic' => (string)($basic->basic ?? ''),
                ],
                'menu' => ExamService::appMenu('wrong'),
                'types' => $this->typeTabs($typeId),
                'status' => $status,
                'typeId' => $typeId,
                'wrongs' => $result['data'],
                'total' => intval($result['total'] ?? 0),
                'limit' => 10,
                'stats' => AnswerService::wrongStats(intval($this->request->getUser()?->userid), intval($basic->basicid ?? 0)),
            ]
        ];
    }

    public function Data(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能查看错题本']);
        $page = max(1, intval($this->request->page ?? 1));
        $limit = max(1, min(50, intval($this->request->limit ?? 10)));
        $status = $this->status();
        $typeId = intval($this->request->typeId ?? 0);
        return $this->loadWrongs($page, $limit, $status, $typeId);
    }

    private function status(): string
    {
        $status = (string)($this->request->status ?? $_GET['status'] ?? 'pending');
        return in_array($status, ['pending','mastered'], true) ? $status : 'pending';
    }

    private function loadWrongs(int $page, int $limit, string $status, int $typeId): array
    {
        $user = $this->request->getUser();
        $basicId = intval($this->basic?->basicid ?? 0);
        $query = AnswerService::wrongQuery(intval($user?->userid), $basicId, $status, $typeId);
        $result = $query->paginate($page, $limit);
        $types = $this->typeMeta();
        $rows = [];
        foreach((array)($result['data'] ?? []) as $row)
        {
            $type = intval($row['questiontype'] ?? 0);
            $options = RenderService::optionList($row['questionhtml'] ?? []);
            $answer = trim((string)($row['questionanswer'] ?? ''));
            $letters = strtoupper((string)preg_replace('/[^A-Za-z]/', '', $answer));
            $lastAnswer = trim((string)($row['eanswerlasttext'] ?? ''));
            $displayLast = RenderService::answerLettersText($lastAnswer);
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
            $point = Point::find(intval($row['eanswerpointid'] ?? 0));
            $rows[] = [
                'answerid' => intval($row['eanswerid'] ?? 0),
                'id' => intval($row['eanswerquestionid'] ?? 0),
                'pointId' => intval($row['eanswerpointid'] ?? 0),
                'pointName' => (string)($point->point ?? ''),
                'typeId' => $type,
                'typeName' => (string)($types[$type]['name'] ?? ('题型' . $type)),
                'tagClass' => RenderService::typeTagClass($type),
                'levelName' => RenderService::levelName(intval($row['questionlevel'] ?? 1)),
                'timeText' => RenderService::dateText(intval($row['eanswerlasttime'] ?? 0) ?: null, 'Y-m-d H:i'),
                'attempts' => intval($row['eanswertimes'] ?? 0),
                'wrongCount' => intval($row['eanswerwrongcount'] ?? 0),
                'contentHtml' => nl2br(e(trim((string)($row['question'] ?? '')))),
                'hasParent' => $parent !== '',
                'parentHtml' => $parent !== '' ? nl2br(e($parent)) : '',
                'options' => $optionList,
                'isChoice' => (bool)$optionList,
                'lastAnswer' => $displayLast,
                'lastAnswerEmpty' => $displayLast === '',
                'answer' => $answer,
                'explainHtml' => nl2br(e(trim((string)($row['questiondescribe'] ?? '')))),
                'hasExplain' => trim((string)($row['questiondescribe'] ?? '')) !== '',
                'mastered' => intval($row['eanswerlastcorrect'] ?? 0) === 1,
                'statusText' => intval($row['eanswerlastcorrect'] ?? 0) === 1 ? '已掌握' : '待重做',
                'redoUrl' => 'index.php/exam/app/exercise/paper?pointId=' . intval($row['eanswerpointid'] ?? 0)
                    . '&qid=' . intval($row['eanswerquestionid'] ?? 0)
                    . '&redo=1',
            ];
        }
        $result['data'] = $rows;
        return $result;
    }

    private function isFormal(): bool
    {
        return $this->basic && intval($this->basic->basicexam['model'] ?? 0) === 2;
    }

    private function typeMeta(): array
    {
        $map = [];
        foreach(QuestionType::getQuery()->get() as $row)
        {
            $map[intval($row['questid'] ?? 0)] = ['name' => (string)($row['questype'] ?? '')];
        }
        return $map;
    }

    private function typeTabs(int $activeId): array
    {
        $items = [['id' => 0, 'name' => '全部题型', 'active' => $activeId === 0]];
        foreach($this->typeMeta() as $id => $meta)
        {
            $items[] = [
                'id' => intval($id),
                'name' => (string)$meta['name'],
                'active' => intval($id) === $activeId,
            ];
        }
        return $items;
    }
}
