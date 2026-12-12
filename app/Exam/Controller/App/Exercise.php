<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\AnswerModeService;
use PHPEMS\App\Exam\Service\AnswerService;
use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\Exercise as ExerciseModel;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\Model\Relation;
use PHPEMS\App\Exam\Service\Model\Section;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Exercise extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Tpl'];
    protected Basic $basic;

    /**
     * 题目字段清单（材料题与子题共用）
     */
    private const QUESTION_FIELDS = [
        'questionid', 'questiontype', 'question', 'questionhtml', 'questionanswer',
        'questiondescribe', 'questionisparent', 'questionparent', 'questionsequence',
    ];

    /**
     * Exam 流程已把当前考场（basic）与会话写入 request store，这里取出来用
     */
    public function __construct(protected RequestInterface $request)
    {
        parent::__construct($this->request);
        $this->basic = $this->request->getStore('basic');
    }

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'page' => 'Index',
            'data' => 'Data',
            'progress' => 'Progress',
            'paper' => 'Paper',
            'answer' => 'Answer',
            'clear' => 'Clear',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => ['Auth','Exam','Tpl'],
            'page' => ['Auth','Exam','Tpl'],
            'paper' => ['Auth','Exam','Tpl'],
            'data' => ['Auth','Exam','Json'],
            'progress' => ['Auth','Exam','Json'],
            'answer' => ['Auth','Exam','Json'],
            'clear' => ['Auth','Exam','Json'],
        ];
        return $flows[$action]??static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    /**
     * 练习中心页（服务端直出）：左侧公共菜单 + 章节/知识点树 + 练习进度
     */
    public function Index(): array
    {
        $basic = $this->basic;
        $sections = $this->buildTree();
        $summary = ['points' => 0, 'donepoints' => 0, 'numbers' => 0, 'practiced' => 0];
        foreach($sections as $section)
        {
            $summary['points'] += count($section['points']);
            $summary['numbers'] += $section['total'];
            foreach($section['points'] as $point)
            {
                $summary['practiced'] += $point['progress'];
                if($point['progress'] > 0)$summary['donepoints']++;
            }
        }
        $user = $this->request->getUser();
        $answerStats = AnswerService::stats(intval($user?->userid), intval($basic->basicid));
        $summary = array_merge($summary, [
            'answered' => $answerStats['answered'],
            'right' => $answerStats['right'],
            'wrong' => $answerStats['wrong'],
            'accuracy' => $answerStats['accuracy'],
            'accuracyText' => $answerStats['accuracyText'],
        ]);
        $subject = Subject::find(intval($basic->basicsubjectid))->subject ?? '';
        return [
            'tpl' => 'Exercise',
            'data' => [
                'pageTitle' => '练习中心',
                'metaDescription' => $basic->basicdescribe ?? '',
                'catId' => intval($basic->basiccatid ?? 0),
                'basic' => [
                    'basic' => $basic->basic,
                    'basicdescribe' => $basic->basicdescribe,
                    'basicnumber' => intval($basic->basicnumber),
                    'model' => intval($basic->basicexam['model'] ?? 0),
                    'intime' => intval($basic->intime ?? 1),
                ],
                'basicId' => $basic->basicId,
                'subject' => $subject,
                'sections' => $sections,
                'summary' => $summary,
                'menu' => ExamService::appMenu('exercise',intval($basic->basicexam['model'] ?? 0))
            ]
        ];
    }

    /**
     * 章节 → 知识点树（含每个知识点的题目总数与当前进度）
     * 页面首屏与 data 接口共用同一份数据，保证刷新后一致
     */
    public function Data(): array
    {
        return $this->buildTree();
    }

    /**
     * 开始练习：登记该知识点的练习进度，已登记则返回当前题号
     */
    public function Progress(): array
    {
        $user = $this->request->getUser();
        $basic = $this->basic;
        $pointId = intval($this->request->pointId ?? $this->request->pointid ?? 0);
        $pointIds = $this->allPointIds();
        if(!$pointId || !in_array($pointId, $pointIds, true))error(['error' => '不存在的知识点']);
        $progress = ExerciseModel::getQuery()->select(['exerid','exerpointid','exernumber'])
            ->where('exerpointid', $pointId)
            ->where('exerbasicid', intval($basic->basicid))
            ->where('exeruserid', intval($user->userid))
            ->first();
        if($progress)return ['pointid' => $pointId, 'number' => intval($progress['exernumber'])];
        ExerciseModel::getQuery()->insert([
            'exerpointid' => $pointId,
            'exerplanid' => 0,
            'exeruserid' => $user->userid,
            'exerbasicid'=> $basic->basicid,
            'exernumber' => 0,
            'exerqutype' => 0
        ]);
        return ['pointid' => $pointId, 'number' => 0];
    }

    /**
     * 练习题页（服务端直出）：按知识点取题，带上次已练题量用于断点续做
     */
    public function Paper():array
    {
        $basic = $this->basic;
        $pointId = intval($_GET['pointId'] ?? 0);
        $focusQuestionId = intval($_GET['qid'] ?? 0);
        $redo = intval($_GET['redo'] ?? 0) === 1;
        if($pointId && !in_array($pointId, $this->allPointIds(), true))$pointId = 0;
        $point = $pointId ? Point::find($pointId) : null;
        $questions = $pointId ? $this->loadQuestions($pointId) : [];
        $total = count($questions);
        $user = $this->request->getUser();
        $userId = intval($user?->userid);
        $progress = 0;
        $states = [];
        if($pointId && $total)
        {
            $progress = intval(ExerciseModel::getQuery()->select(['exernumber'])
                ->where('exerpointid', $pointId)
                ->where('exerbasicid', intval($basic->basicid))
                ->where('exeruserid', $userId)
                ->first()['exernumber'] ?? 0);
            $states = AnswerService::pointStates($userId, intval($basic->basicid), $pointId);
            foreach($questions as &$question)
            {
                $state = $states[intval($question['id'])] ?? null;
                $question['attempts'] = intval($state['attempts'] ?? 0);
                $question['lastAnswer'] = (string)($state['answer'] ?? '');
                if(($question['answerMode'] ?? '') === AnswerModeService::MODE_MASTERY)
                {
                    $legacy = trim((string)$question['lastAnswer']);
                    if($legacy === '1')$question['lastAnswer'] = 'A';
                    elseif($legacy === '0')$question['lastAnswer'] = 'B';
                }
                $question['lastCorrect'] = $state['correct'] ?? null;
                $question['firstCorrect'] = $state['firstCorrect'] ?? null;
                $question['lastTime'] = intval($state['lastTime'] ?? 0);
            }
            unset($question);
            $progress = min($total, max($progress, count($states)));
            if($redo && $focusQuestionId > 0)
            {
                foreach($questions as &$question)
                {
                    if(intval($question['id']) === $focusQuestionId)
                    {
                        $question['attempts'] = 0;
                        $question['lastAnswer'] = '';
                        $question['lastCorrect'] = null;
                        $question['firstCorrect'] = null;
                        $question['lastTime'] = 0;
                        break;
                    }
                }
                unset($question);
            }
        }
        // 已练完则从头查看；有答题记录时定位到第一道未答题，错题重做时定位到指定题
        $finished = $total > 0 && $progress >= $total;
        if($redo)$finished = false;
        $start = $finished ? 0 : $progress;
        if($states)
        {
            $firstUnanswered = 0;
            foreach($questions as $question)
            {
                if(intval($question['attempts']) <= 0)
                {
                    $firstUnanswered = intval($question['index']);
                    break;
                }
            }
            $start = $firstUnanswered;
        }
        if($focusQuestionId > 0)
        {
            foreach($questions as $question)
            {
                if(intval($question['id']) === $focusQuestionId)
                {
                    $start = intval($question['index']);
                    break;
                }
            }
        }
        $start = max(0, min($start, max($total - 1, 0)));
        $pointStats = AnswerService::stats($userId, intval($basic->basicid), $pointId);
        return [
            'tpl' => 'Exercise_paper',
            'data' => [
                'pageTitle' => $point->point ?? '试题练习',
                'metaDescription' => $basic->basicdescribe ?? '',
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid),
                'basic' => [
                    'basicid' => intval($basic->basicid),
                    'basic' => $basic->basic,
                    'intime' => intval($basic->intime ?? 1),
                ],
                'point' => [
                    'pointid' => $pointId,
                    'point' => $point->point ?? '',
                    'pointdescribe' => $point->pointdescribe ?? ''
                ],
                'questions' => $questions,
                'total' => $total,
                'progress' => $progress,
                'progressPercent' => $total > 0 ? intval(round($progress / $total * 100)) : 0,
                'start' => $start,
                'startNo' => $start + 1,
                'finished' => $finished,
                'pointStats' => $pointStats,
                'menu' => ExamService::appMenu('homework')
            ]
        ];
    }

    /**
     * 判题：答完一题即回判对错，并把该知识点的已练题量同步到答题记录数（不超过总题量）
     */
    public function Answer():array
    {
        $user = $this->request->getUser();
        $basic = $this->basic;
        $pointId = intval($this->request->pointId ?? 0);
        $questionId = intval($this->request->questionId ?? 0);
        $userAnswer = trim((string)($this->request->answer ?? ''));
        if(!$pointId || !in_array($pointId, $this->allPointIds(), true))error(['error' => '不存在的知识点']);
        $questions = $this->loadQuestions($pointId);
        if(!$questions)error(['error' => '该知识点暂无练习题']);
        $target = null;
        foreach($questions as $question)
        {
            if($question['id'] === $questionId){ $target = $question; break; }
        }
        if(!$target)error(['error' => '该题不属于当前知识点']);
        $mode = (string)($target['answerMode'] ?? AnswerModeService::MODE_CHOICE);
        if($mode === AnswerModeService::MODE_MASTERY && !in_array(strtoupper($userAnswer), ['A', 'B'], true))
        {
            error(['error' => '请选择掌握情况']);
        }
        if($mode === AnswerModeService::MODE_EXACT && trim((string)($target['answer'] ?? '')) === '')
        {
            error(['error' => '该题未配置标准答案']);
        }
        $correct = $this->judgeAnswer($target, $userAnswer);
        if($correct === null)error(['error' => '无法判定该题答案']);
        $total = count($questions);
        $record = ['attempts' => 0, 'lastCorrect' => $correct, 'firstCorrect' => $correct];
        $number = 0;
        Basic::getDB()->transaction(function() use (&$record, &$number, $user, $basic, $pointId, $target, $userAnswer, $correct, $total) {
            $record = AnswerService::record(
                intval($user->userid),
                intval($basic->basicid),
                $pointId,
                $target,
                $userAnswer,
                $correct
            );
            $row = ExerciseModel::getQuery()->select(['exerid','exernumber'])
                ->where('exerpointid', $pointId)
                ->where('exerbasicid', intval($basic->basicid))
                ->where('exeruserid', intval($user->userid))
                ->first();
            if($row)
            {
                $number = min($total, max(intval($row['exernumber']), AnswerService::answeredCount(intval($user->userid), intval($basic->basicid), $pointId)));
                if($number > intval($row['exernumber']))ExerciseModel::getQuery()->where('exerid', intval($row['exerid']))->update(['exernumber' => $number]);
            }
            else
            {
                $number = AnswerService::answeredCount(intval($user->userid), intval($basic->basicid), $pointId);
                ExerciseModel::getQuery()->insert([
                    'exerpointid' => $pointId,
                    'exerplanid' => 0,
                    'exeruserid' => $user->userid,
                    'exerbasicid' => $basic->basicid,
                    'exernumber' => $number,
                    'exerqutype' => 0
                ]);
            }
        });
        $pointStats = AnswerService::stats(intval($user->userid), intval($basic->basicid), $pointId);
        return [
            'correct' => $correct,
            'answer' => $mode === AnswerModeService::MODE_MASTERY ? '' : $target['answer'],
            'answerLetters' => $target['answerLetters'],
            'answerMode' => $mode,
            'explain' => $target['explain'],
            'essay' => (bool)$target['essay'],
            'choice' => (bool)$target['choice'],
            'multi' => (bool)($target['multi'] ?? false),
            'exact' => (bool)($target['exact'] ?? false),
            'number' => $number,
            'total' => $total,
            'attempts' => intval($record['attempts'] ?? 0),
            'firstCorrect' => $record['firstCorrect'] ?? $correct,
            'lastCorrect' => $record['lastCorrect'] ?? $correct,
            'stats' => $pointStats
        ];
    }

    /**
     * 清空当前考场或指定知识点的练习记录（答题、练习进度、强化训练排期和记录）
     */
    public function Clear(): array
    {
        $user = $this->request->getUser();
        $basic = $this->basic;
        $rawPointId = $this->request->pointId ?? null;
        $pointId = $rawPointId === null ? 0 : intval($rawPointId);
        if($rawPointId !== null && (!ctype_digit((string)$rawPointId) || $pointId <= 0))error(['error' => '不存在的知识点']);
        $pointName = '';
        if($pointId > 0)
        {
            if(!in_array($pointId, $this->allPointIds(), true))error(['error' => '不存在的知识点']);
            $pointName = (string)(Point::find($pointId)->point ?? '');
        }
        try {
            $result = AnswerService::clearPractice(intval($user->userid), intval($basic->basicid), $pointId);
        } catch (\Throwable $e) {
            error(['error' => '清空失败：' . $e->getMessage()]);
        }
        return [
            'message' => $pointId > 0
                ? '已清空「' . $pointName . '」的练习记录'
                : '已清空当前考场的练习记录',
            'pointId' => $pointId,
            'data' => $result
        ];
    }

    /**
     * 取某个知识点的练习题
     * 材料题（questionisparent=1）展开成子题，每个子题共用同一段材料
     */
    private function loadQuestions(int $pointId): array
    {
        $ids = array_column(Relation::getQuery()->select(['qkquestionid'])->where('qkpointid', $pointId)->get(), 'qkquestionid');
        if(!$ids)return [];
        $types = AnswerModeService::typeMap();
        $rows = Question::getQuery()
            ->select(self::QUESTION_FIELDS)
            ->whereIn('questionid', $ids)
            ->where('questionparent', 0)
            ->orderBy('questionsequence', 'ASC')
            ->orderBy('questionid', 'ASC')
            ->get();
        $parentIds = array_column(array_filter($rows, fn($row) => intval($row['questionisparent']) === 1), 'questionid');
        $children = [];
        if($parentIds)
        {
            foreach(Question::getQuery()->select(self::QUESTION_FIELDS)
                ->whereIn('questionparent', $parentIds)
                ->orderBy('questionparent', 'ASC')
                ->orderBy('questionsequence', 'ASC')
                ->orderBy('questionid', 'ASC')
                ->get() as $child)
            {
                $children[intval($child['questionparent'])][] = $child;
            }
        }
        $questions = [];
        foreach($rows as $row)
        {
            if(intval($row['questionisparent']) !== 1)
            {
                $questions[] = $this->questionItem($row, $types);
                continue;
            }
            // 材料题：材料题干 + 逐个子题
            $material = ['id' => intval($row['questionid']), 'content' => $row['question']];
            foreach($children[intval($row['questionid'])] ?? [] as $child)
            {
                $questions[] = $this->questionItem($child, $types, $material);
            }
        }
        // 题号按知识点内的实际顺序生成（index 从 0 开始，供前端定位）
        foreach($questions as $index => &$question)
        {
            $question['index'] = $index;
            $question['no'] = $index + 1;
        }
        unset($question);
        return $questions;
    }

    /**
     * 单题数据结构，供模板直出
     */
    private function questionItem(array $row, array $types, ?array $material = null): array
    {
        $typeId = intval($row['questiontype'] ?? 0);
        $meta = $types[$typeId] ?? AnswerModeService::meta($typeId);
        $answer = trim((string)($row['questionanswer'] ?? ''));
        $options = AnswerModeService::optionsFor($meta, RenderService::optionList($row['questionhtml'] ?? ''), $answer);
        $letters = $meta['mode'] === AnswerModeService::MODE_MASTERY
            ? 'A'
            : AnswerModeService::answerLetters($meta, $answer);
        // 题型标签配色：1 单选 / 2 多选 / 3 不定项 / 4 判断 / 5、6 填空 / 7 问答
        $tagClass = RenderService::typeTagKey($typeId);
        return [
            'id' => intval($row['questionid']),
            'type' => $typeId,
            'typeName' => $meta['name'],
            'tagClass' => $tagClass,
            'content' => $row['question'],
            'options' => $options,
            'answer' => $answer,
            'answerLetters' => $letters,
            'explain' => trim((string)($row['questiondescribe'] ?? '')),
            'material' => $material,
            'answerMode' => $meta['mode'],
            'questsort' => $meta['sort'],
            'questchoice' => $meta['choice'],
            'choice' => $meta['isChoice'],
            'multi' => $meta['multi'],
            'exact' => $meta['isExact'],
            'mastery' => $meta['isMastery'],
            'essay' => $meta['isMastery'],
        ];
    }

    /**
     * 按作答模式判题：选择题按字母、定值填空按文本、主观题按 A/B。
     */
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

    /**
     * 当前考场配置的全部知识点 id
     */
    private function allPointIds(): array
    {
        $sectionPoints = (array)($this->basic->basicpoint ?? []);
        if(!$sectionPoints)return [];
        return array_values(array_map('intval', array_merge(...array_values($sectionPoints))));
    }

    private function buildTree(): array
    {
        $sectionPoints = (array)($this->basic->basicpoint ?? []);
        if(!$sectionPoints)return [];
        $sectionIds = array_keys($sectionPoints);
        $pointIds = $this->allPointIds();
        $sections = array_column(Section::getQuery()->select(['sectionid','section'])->whereIn('sectionid', $sectionIds)->get(), null, 'sectionid');
        $points = $pointIds ? array_column(Point::getQuery()->select(['pointid','point','pointnumber'])->whereIn('pointid', $pointIds)->get(), null, 'pointid') : [];
        // 知识点实际挂的题目数（以关系表为准，和答题页真正能练到的题量一致）
        $questionCounts = [];
        if($pointIds)
        {
            foreach(Relation::getQuery()->select(['qkpointid'])->whereIn('qkpointid', $pointIds)->get() as $relation)
            {
                $questionCounts[intval($relation['qkpointid'])] = ($questionCounts[intval($relation['qkpointid'])] ?? 0) + 1;
            }
        }
        $user = $this->request->getUser();
        $progress = $pointIds ? array_column(ExerciseModel::getQuery()->select(['exerpointid','exernumber'])
            ->whereIn('exerpointid', $pointIds)
            ->where('exerbasicid', intval($this->basic->basicid))
            ->where('exeruserid', intval($user?->userid))
            ->get(), 'exernumber', 'exerpointid') : [];
        $tree = [];
        foreach($sectionPoints as $sectionId => $ids)
        {
            $items = [];
            foreach((array)$ids as $pointId)
            {
                $point = $points[intval($pointId)] ?? null;
                if(!$point)continue;
                // 关系表里有题就用实际题量，没有则退回 pointnumber 缓存
                $total = $questionCounts[intval($pointId)] ?? array_sum((array)(json_decode($point['pointnumber'] ?? '', true) ?: []));
                $done = intval($progress[$pointId] ?? 0);
                $items[] = [
                    'pointid' => intval($pointId),
                    'point' => $point['point'],
                    'total' => $total,
                    'progress' => $done,
                    // 进度状态：未练习 / 练习中 / 已练完，模板据此给徽标上色
                    'state' => $done <= 0 ? 'none' : ($total > 0 && $done >= $total ? 'done' : 'part')
                ];
            }
            $tree[] = [
                'sectionid' => intval($sectionId),
                'section' => $sections[$sectionId]['section'] ?? '未分章知识点',
                'total' => array_sum(array_column($items, 'total')),
                'points' => $items
            ];
        }
        return $tree;
    }
}
