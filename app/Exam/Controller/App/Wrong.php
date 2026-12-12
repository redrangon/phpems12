<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\AnswerModeService;
use PHPEMS\App\Exam\Service\AnswerService;
use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamSession;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\App\Exam\Service\WrongExportService;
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
    protected ?array $subjectTypeIds = null;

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
            'export' => 'Export',
        ];
    }

    static public function withFlows($action = 'index'): array
    {
        $flows = [
            'index' => ['Auth','Exam','Tpl'],
            'export' => ['Auth','Exam'],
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
        $typeId = $this->normalizeTypeId(intval($this->request->typeId ?? $_GET['typeId'] ?? 0));
        $result = $this->loadWrongs(1, 10, $status, $typeId);
        $basic = $this->basic;
        return [
            'tpl' => 'Wrong',
            'data' => [
                'pageTitle' => '错题本',
                'metaDescription' => (string)($basic->basicdescribe ?? ''),
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid ?? 0),
                'basic' => [
                    'basicid' => intval($basic->basicid ?? 0),
                    'basic' => (string)($basic->basic ?? ''),
                ],
                'menu' => ExamService::appMenu('wrong',intval($basic->basicexam['model'] ?? 0)),
                'types' => $this->typeTabs($typeId),
                'status' => $status,
                'typeId' => $typeId,
                'wrongs' => $result['data'],
                'total' => intval($result['total'] ?? 0),
                'limit' => 10,
                'stats' => AnswerService::wrongStats(intval($this->request->getUser()?->userid), intval($basic->basicid ?? 0), $this->allowedTypeIds()),
            ]
        ];
    }

    public function Data(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能查看错题本']);
        $page = max(1, intval($this->request->page ?? 1));
        $limit = max(1, min(50, intval($this->request->limit ?? 10)));
        $status = $this->status();
        $typeId = $this->normalizeTypeId(intval($this->request->typeId ?? 0));
        return $this->loadWrongs($page, $limit, $status, $typeId);
    }

    /**
     * 导出当前筛选条件下的错题本 Word，默认最多 100 题。
     */
    public function Export(): void
    {
        if($this->isFormal())error(['error' => '正式考试期间不能导出错题本']);
        $status = $this->status();
        $typeId = $this->normalizeTypeId(intval($this->request->typeId ?? $_GET['typeId'] ?? 0));
        $userId = intval($this->request->getUser()?->userid ?? 0);
        $basicId = intval($this->basic?->basicid ?? 0);
        $rows = AnswerService::wrongQuery($userId, $basicId, $status, $typeId, $this->allowedTypeIds())
            ->limit(100)
            ->get();
        if(!$rows)error(['error' => '当前没有可导出的错题']);

        $typeText = '全部题型';
        if($typeId > 0)
        {
            $typeText = (string)($this->typeMeta()[$typeId]['name'] ?? ('题型' . $typeId));
        }

        $content = WrongExportService::build($rows, [
            'basic' => (string)($this->basic?->basic ?? ''),
            'statusText' => $status === 'mastered' ? '已掌握' : '待重做',
            'typeText' => $typeText,
            'exportTime' => date('Y-m-d H:i'),
        ]);

        $filename = '错题本-' . date('Ymd-Hi') . '.docx';
        header('Content-Type: application/vnd.openxmlformats-officedocument.wordprocessingml.document');
        header("Content-Disposition: attachment; filename=\"wrong-book.docx\"; filename*=UTF-8''" . rawurlencode($filename));
        header('Content-Length: ' . strlen($content));
        header('Cache-Control: no-store');
        file_put_contents('php://output', $content);
        exit();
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
        $query = AnswerService::wrongQuery(intval($user?->userid), $basicId, $status, $typeId, $this->allowedTypeIds());
        $result = $query->paginate($page, $limit);
        $types = $this->typeMeta();
        $rows = [];
        foreach((array)($result['data'] ?? []) as $row)
        {
            $type = intval($row['questiontype'] ?? 0);
            $meta = $types[$type] ?? AnswerModeService::meta($type);
            $answer = trim((string)($row['questionanswer'] ?? ''));
            $options = AnswerModeService::optionsFor($meta, RenderService::optionList($row['questionhtml'] ?? []), $answer);
            $letters = $meta['isMastery']
                ? 'A'
                : AnswerModeService::answerLetters($meta, $answer);
            $lastAnswer = trim((string)($row['eanswerlasttext'] ?? ''));
            $displayLast = AnswerModeService::displayAnswer($meta, $lastAnswer);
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
                'typeName' => $meta['name'],
                'tagClass' => RenderService::typeTagClass($type),
                'levelName' => RenderService::levelName(intval($row['questionlevel'] ?? 1)),
                'timeText' => RenderService::dateText(intval($row['eanswerlasttime'] ?? 0) ?: null, 'Y-m-d H:i'),
                'attempts' => intval($row['eanswertimes'] ?? 0),
                'wrongCount' => intval($row['eanswerwrongcount'] ?? 0),
                'contentHtml' => nl2br(e(trim((string)($row['question'] ?? '')))),
                'hasParent' => $parent !== '',
                'parentHtml' => $parent !== '' ? nl2br(e($parent)) : '',
                'options' => $optionList,
                'answerMode' => $meta['mode'],
                'questsort' => $meta['sort'],
                'questchoice' => $meta['choice'],
                'isChoice' => $meta['isChoice'],
                'lastAnswer' => $displayLast,
                'lastAnswerEmpty' => $displayLast === '',
                'answer' => $meta['isMastery'] ? '' : $answer,
                'showCorrectAnswer' => !$meta['isMastery'],
                'answerTip' => $meta['isMastery'] ? '本题为主观题，按掌握情况判定：掌握记为答对，未掌握记为答错。' : '',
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
        return AnswerModeService::typeMap();
    }

    /**
     * 当前考场科目配置的题型白名单；科目未配置或配置无效时回退为全部题型。
     */
    private function allowedTypeIds(): array
    {
        if($this->subjectTypeIds !== null)return $this->subjectTypeIds;
        $subjectId = intval($this->basic?->basicsubjectid ?? 0);
        $ids = ExamService::getSubjectQuestionTypeIds($subjectId);
        if(!$ids)$ids = array_keys($this->typeMeta());
        return $this->subjectTypeIds = array_values(array_map('intval', $ids));
    }

    /**
     * 只接受当前科目配置的题型，非法或已移除的题型回退到「全部题型」。
     */
    private function normalizeTypeId(int $typeId): int
    {
        if($typeId <= 0)return 0;
        return in_array($typeId, $this->allowedTypeIds(), true) ? $typeId : 0;
    }

    private function typeTabs(int $activeId): array
    {
        $items = [['id' => 0, 'name' => '全部题型', 'active' => $activeId === 0]];
        $types = $this->typeMeta();
        foreach($this->allowedTypeIds() as $id)
        {
            if(!isset($types[$id]))continue;
            $items[] = [
                'id' => intval($id),
                'name' => (string)$types[$id]['name'],
                'active' => intval($id) === $activeId,
            ];
        }
        return $items;
    }
}
