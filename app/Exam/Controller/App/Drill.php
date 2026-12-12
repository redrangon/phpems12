<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\AnswerModeService;
use PHPEMS\App\Exam\Service\AnswerService;
use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamSession;
use PHPEMS\App\Exam\Service\Model\Favor as FavorModel;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\App\Exam\Service\ReviewService;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 强化训练：按复习排期展示今日复习题，并记录每次复习结果。
 *
 * 错题本仍独立保留，本控制器只处理复习队列和复习记录。
 */
class Drill extends Controller implements ControllerInterface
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
            'submit' => 'Submit',
            'history' => 'History',
            'historydata' => 'HistoryData',
        ];
    }

    static public function withFlows($action = 'index'): array
    {
        $flows = [
            'index' => ['Auth','Exam','Tpl'],
            'history' => ['Auth','Exam','Tpl'],
            'data' => ['Auth','Exam','Json'],
            'historydata' => ['Auth','Exam','Json'],
            'submit' => ['Auth','Exam','Json'],
        ];
        return $flows[$action] ?? static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'): array
    {
        return [];
    }

    public function Index(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能进入强化训练']);
        $basic = $this->basic;
        $userId = intval($this->request->getUser()?->userid ?? 0);
        $basicId = intval($basic?->basicid ?? 0);
        $due = ReviewService::dueRows($userId, $basicId);
        $dueRows = $this->formatRows((array)($due['data'] ?? []));
        $stats = $this->stats($userId, $basicId);
        return [
            'tpl' => 'Drill',
            'data' => [
                'pageTitle' => '强化训练',
                'metaDescription' => (string)($basic?->basicdescribe ?? ''),
                'catId' => intval($basic?->basiccatid ?? 0),
                'basicId' => $basicId,
                'basic' => [
                    'basicid' => $basicId,
                    'basic' => (string)($basic?->basic ?? ''),
                ],
                'menu' => ExamService::appMenu('drill', intval($basic?->basicexam['model'] ?? 0)),
                'questions' => $dueRows,
                'dueTotal' => intval($due['total'] ?? 0),
                'dueShown' => count($dueRows),
                'stats' => $stats
            ]
        ];
    }

    public function Data(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能进入强化训练']);
        $page = max(1, intval($this->request->page ?? 1));
        $limit = max(0, intval($this->request->limit ?? 0));
        $userId = intval($this->request->getUser()?->userid ?? 0);
        $basicId = intval($this->basic?->basicid ?? 0);
        $result = $limit > 0
            ? ReviewService::dueQuery($userId, $basicId)->paginate($page, $limit)
            : ReviewService::dueRows($userId, $basicId);
        $result['data'] = $this->formatRows((array)($result['data'] ?? []));
        return $result;
    }

    public function History(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能进入强化训练']);
        $basic = $this->basic;
        $userId = intval($this->request->getUser()?->userid ?? 0);
        $basicId = intval($basic?->basicid ?? 0);
        $result = ReviewService::historyRows($userId, $basicId, 1, 20);
        return [
            'tpl' => 'Drill_history',
            'data' => [
                'pageTitle' => '复习记录',
                'metaDescription' => (string)($basic?->basicdescribe ?? ''),
                'catId' => intval($basic?->basiccatid ?? 0),
                'basicId' => $basicId,
                'basic' => [
                    'basicid' => $basicId,
                    'basic' => (string)($basic?->basic ?? ''),
                ],
                'menu' => ExamService::appMenu('drill', intval($basic?->basicexam['model'] ?? 0)),
                'logs' => $this->formatLogs((array)($result['data'] ?? [])),
                'total' => intval($result['total'] ?? 0),
                'backUrl' => 'index.php/exam/app/drill/index',
            ]
        ];
    }

    public function HistoryData(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能进入强化训练']);
        $page = max(1, intval($this->request->page ?? 1));
        $limit = max(1, min(50, intval($this->request->limit ?? 20)));
        $userId = intval($this->request->getUser()?->userid ?? 0);
        $basicId = intval($this->basic?->basicid ?? 0);
        $result = ReviewService::historyRows($userId, $basicId, $page, $limit);
        $result['data'] = $this->formatLogs((array)($result['data'] ?? []));
        return $result;
    }

    /**
     * 提交一道复习题的作答，并推进复习排期。
     */
    public function Submit(): array
    {
        if($this->isFormal())error(['error' => '正式考试期间不能进入强化训练']);
        $userId = intval($this->request->getUser()?->userid ?? 0);
        $basicId = intval($this->basic?->basicid ?? 0);
        $questionId = intval($this->request->questionId ?? 0);
        $userAnswer = trim((string)($this->request->answer ?? ''));
        if(!$questionId)error(['error' => '缺少题目']);

        $review = \PHPEMS\App\Exam\Service\Model\Review::getQuery()
            ->where('reviewuserid', $userId)
            ->where('reviewbasicid', $basicId)
            ->where('reviewquestionid', $questionId)
            ->first();
        if(!$review)error(['error' => '该题不在复习队列中']);
        if(intval($review['reviewnexttime'] ?? 0) > time())error(['error' => '该题还未到复习时间']);

        $question = Question::find($questionId);
        if(!$question)error(['error' => '题目不存在']);
        $type = intval($question->questiontype ?? 0);
        $meta = $this->typeMeta()[$type] ?? AnswerModeService::meta($type);
        $answerText = trim((string)($question->questionanswer ?? ''));
        $mode = $meta['mode'];
        $options = AnswerModeService::optionsFor($meta, RenderService::optionList((string)($question->questionhtml ?? '')), $answerText);
        $answerLetters = $mode === AnswerModeService::MODE_MASTERY
            ? 'A'
            : AnswerModeService::answerLetters($meta, $answerText);
        $target = [
            'id' => $questionId,
            'type' => $type,
            'answerMode' => $mode,
            'questsort' => $meta['sort'],
            'questchoice' => $meta['choice'],
            'choice' => $meta['isChoice'],
            'multi' => $meta['multi'],
            'exact' => $meta['isExact'],
            'mastery' => $meta['isMastery'],
            'essay' => $meta['isMastery'],
            'answer' => $answerText,
            'answerLetters' => $answerLetters,
            'options' => $options,
            'material' => [],
        ];

        if($mode === AnswerModeService::MODE_MASTERY)
        {
            if(!in_array(strtoupper($userAnswer), ['A', 'B'], true))
            {
                error(['error' => '请选择掌握情况']);
            }
            $correct = strtoupper($userAnswer) === 'A';
        }
        elseif($mode === AnswerModeService::MODE_EXACT)
        {
            if($answerText === '')error(['error' => '该题未配置标准答案']);
            $correct = AnswerModeService::judge($meta, $answerText, $userAnswer);
        }
        else
        {
            $correct = $this->judgeAnswer($target, $userAnswer);
        }
        if($correct === null)error(['error' => '无法判定该题答案']);

        Basic::getDB()->transaction(function() use ($userId, $basicId, $review, $questionId, $target, $userAnswer, $correct) {
            AnswerService::record(
                $userId,
                $basicId,
                intval($review['reviewpointid'] ?? 0),
                $target,
                $userAnswer,
                $correct
            );
        });

        $updated = \PHPEMS\App\Exam\Service\Model\Review::getQuery()
            ->where('reviewid', intval($review['reviewid']))
            ->first();
        $point = Point::find(intval($review['reviewpointid'] ?? 0));
        return [
            'correct' => $correct,
            'answer' => $mode === AnswerModeService::MODE_MASTERY ? '' : $answerText,
            'answerLetters' => $answerLetters,
            'answerMode' => $mode,
            'essay' => $meta['isMastery'],
            'choice' => $meta['isChoice'],
            'multi' => $meta['multi'],
            'exact' => $meta['isExact'],
            'explain' => trim((string)($question->questiondescribe ?? '')),
            'stage' => intval($updated['reviewstage'] ?? 0),
            'streak' => intval($updated['reviewstreak'] ?? 0),
            'nextTime' => intval($updated['reviewnexttime'] ?? 0),
            'nextTimeText' => RenderService::dateText(intval($updated['reviewnexttime'] ?? 0) ?: null, 'Y-m-d H:i'),
            'pointName' => (string)($point->point ?? ''),
        ];
    }

    private function formatRows(array $rows): array
    {
        $types = $this->typeMeta();
        $questionIds = [];
        foreach($rows as $row)
        {
            if(!empty($row['questionid']))$questionIds[] = intval($row['questionid']);
        }
        $favoriteIds = [];
        $user = $this->request->getUser();
        if($questionIds && $user)
        {
            $favorites = FavorModel::getQuery()
                ->where('favorpassport', (string)($user->userpassport ?? ''))
                ->whereIn('favorquestionid', $questionIds)
                ->get();
            foreach($favorites as $favorite)
            {
                $favoriteIds[intval($favorite['favorquestionid'] ?? 0)] = true;
            }
        }

        $result = [];
        foreach($rows as $row)
        {
            if(empty($row['questionid']))continue;
            $questionId = intval($row['questionid'] ?? 0);
            $type = intval($row['questiontype'] ?? 0);
            $meta = $types[$type] ?? AnswerModeService::meta($type);
            $answerText = trim((string)($row['questionanswer'] ?? ''));
            $options = AnswerModeService::optionsFor($meta, RenderService::optionList((string)($row['questionhtml'] ?? '')), $answerText);
            $answerLetters = $meta['isMastery']
                ? 'A'
                : AnswerModeService::answerLetters($meta, $answerText);
            $optionList = [];
            foreach($options as $option)
            {
                $optionList[] = [
                    'letter' => (string)($option['value'] ?? ''),
                    'text' => (string)($option['text'] ?? ''),
                ];
            }
            $parentId = intval($row['questionparent'] ?? 0);
            $parent = '';
            if($parentId > 0)
            {
                $parentQuestion = Question::find($parentId);
                $parent = trim((string)($parentQuestion->question ?? ''));
            }
            $point = Point::find(intval($row['reviewpointid'] ?? 0));
            $result[] = [
                'no' => count($result) + 1,
                'index' => count($result),
                'id' => $questionId,
                'pointId' => intval($row['reviewpointid'] ?? 0),
                'pointName' => (string)($point->point ?? ''),
                'typeId' => $type,
                'typeName' => $meta['name'],
                'tagClass' => RenderService::typeTagClass($type),
                'levelName' => RenderService::levelName(intval($row['questionlevel'] ?? 1)),
                'content' => trim((string)($row['question'] ?? '')),
                'contentHtml' => nl2br(e(trim((string)($row['question'] ?? '')))),
                'hasParent' => $parent !== '',
                'material' => $parent,
                'parentHtml' => $parent !== '' ? nl2br(e($parent)) : '',
                'options' => $optionList,
                'answer' => $meta['isMastery'] ? '' : $answerText,
                'answerLetters' => $answerLetters,
                'explain' => trim((string)($row['questiondescribe'] ?? '')),
                'answerMode' => $meta['mode'],
                'questsort' => $meta['sort'],
                'questchoice' => $meta['choice'],
                'isChoice' => $meta['isChoice'],
                'isMulti' => $meta['multi'],
                'isEssay' => $meta['isMastery'],
                'choice' => $meta['isChoice'],
                'multi' => $meta['multi'],
                'essay' => $meta['isMastery'],
                'exact' => $meta['isExact'],
                'mastery' => $meta['isMastery'],
                'favorited' => isset($favoriteIds[$questionId]),
                'stage' => intval($row['reviewstage'] ?? 0),
                'streak' => intval($row['reviewstreak'] ?? 0),
                'wrongCount' => intval($row['reviewwrongcount'] ?? 0),
                'nextTimeText' => RenderService::dateText(intval($row['reviewnexttime'] ?? 0) ?: null, 'Y-m-d H:i'),
                'mastered' => ReviewService::isMastered($row),
                'masteredText' => ReviewService::isMastered($row) ? '已掌握' : '复习中',
            ];
        }
        return $result;
    }

    private function formatLogs(array $rows): array
    {
        $result = [];
        foreach($rows as $row)
        {
            if(empty($row['questionid']))continue;
            $type = intval($row['questiontype'] ?? 0);
            $point = Point::find(intval($row['reviewlogpointid'] ?? 0));
            $result[] = [
                'id' => intval($row['reviewlogid'] ?? 0),
                'questionId' => intval($row['questionid'] ?? 0),
                'pointId' => intval($row['reviewlogpointid'] ?? 0),
                'pointName' => (string)($point->point ?? ''),
                'content' => trim((string)($row['question'] ?? '')),
                'typeName' => (string)($this->typeMeta()[intval($row['questiontype'] ?? 0)]['name'] ?? ('题型' . $type)),
                'timeText' => RenderService::dateText(intval($row['reviewlogtime'] ?? 0) ?: null, 'Y-m-d H:i'),
                'resultText' => intval($row['reviewlogresult'] ?? 0) === 1 ? '答对' : '答错',
                'isCorrect' => intval($row['reviewlogresult'] ?? 0) === 1,
                'stageBefore' => intval($row['reviewlogstagebefore'] ?? 0),
                'stageAfter' => intval($row['reviewlogstageafter'] ?? 0),
                'nextTimeText' => RenderService::dateText(intval($row['reviewlognexttime'] ?? 0) ?: null, 'Y-m-d H:i'),
                'answer' => trim((string)($row['questionanswer'] ?? '')),
            ];
        }
        return $result;
    }

    private function stats(int $userId, int $basicId): array
    {
        $due = ReviewService::dueCount($userId, $basicId);
        $total = \PHPEMS\App\Exam\Service\Model\Review::getQuery()
            ->where('reviewuserid', $userId)
            ->where('reviewbasicid', $basicId)
            ->count('reviewid');
        $mastered = \PHPEMS\App\Exam\Service\Model\Review::getQuery()
            ->where('reviewuserid', $userId)
            ->where('reviewbasicid', $basicId)
            ->where('reviewstage', '>=', ReviewService::MASTERED_STAGE)
            ->count('reviewid');
        return ['due' => $due, 'total' => $total, 'mastered' => $mastered];
    }

    private function typeMeta(): array
    {
        return AnswerModeService::typeMap();
    }

    private function judgeAnswer(array $question, string $userAnswer): ?bool
    {
        $mode = (string)($question['answerMode'] ?? AnswerModeService::MODE_CHOICE);
        $meta = ['mode' => $mode, 'choice' => intval($question['questchoice'] ?? 0)];
        if($mode === AnswerModeService::MODE_MASTERY)
        {
            $expected = 'A';
        }
        elseif($mode === AnswerModeService::MODE_EXACT)
        {
            $expected = (string)($question['answer'] ?? '');
        }
        else
        {
            $expected = (string)($question['answerLetters'] ?? '');
        }
        return AnswerModeService::judge($meta, $expected, $userAnswer);
    }

    private function isFormal(): bool
    {
        return $this->basic && intval($this->basic->basicexam['model'] ?? 0) === 2;
    }
}
