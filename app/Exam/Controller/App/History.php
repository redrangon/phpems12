<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\App\Exam\Service\StatsService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\History as HistoryModel;
use PHPEMS\App\Exam\Service\Model\HistoryDetail;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\Model\QuestionType;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class History extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Tpl'];
    protected ?Basic $basic = null;

    /**
     * Exam 流程会往 request store 写当前考场，这里取出来用；阅卷详情页不走 Exam 流程，回落到空考场
     */
    public function __construct(protected RequestInterface $request)
    {
        parent::__construct($this->request);
        $basic = $this->request->getStore('basic');
        $this->basic = $basic instanceof Basic ? $basic : new Basic([]);
    }

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'result' => 'Result',
            'detail' => 'Detail',
            'delete' => 'Delete',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => ['Auth','Exam','Tpl'],
            'data' => ['Auth','Exam','Json'],
            'delete' => ['Auth','Exam','Json'],
            // 阅卷详情随时可能查看历史记录，不再要求考场会话有效，只校验登录 + 记录归属
            'detail' => ['Auth@user','Tpl'],
            // 成绩单与阅卷详情一致：交卷后会话已删除，只校验登录 + 记录归属
            'result' => ['Auth@user','Tpl'],
        ];
        return $flows[$action]??static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    /**
     * 删除本人模拟考试记录（正式考试记录需老师端处理）
     */
    public function Delete(): array
    {
        $ehId = intval($this->request->ehId ?? 0);
        if(!$ehId)error(['error' => '参数错误']);
        $history = HistoryModel::find($ehId);
        if(!$history->ehid)error(['error' => '记录不存在']);
        if(intval($history->ehtype) >= 2)error(['error' => '正式考试记录不能删除，请联系老师']);
        if(!in_array($history->ehpassport, [(string)($this->request->getUser()?->userpassport ?? '')], true))error(['error' => '不能删除他人的考试记录']);
        $detail = HistoryDetail::findByEhId($ehId);
        $history->delete();
        // 阅卷明细可能为空，存在才一起删
        if($detail->ehdid)$detail->delete();
        return ['msg' => '删除成功'];
    }

    /**
     * 记录列表（JSON）：页面翻页、切换考试类型时调用
     */
    public function Data(): array
    {
        $page = max(1, intval($this->request->page ?? 1));
        $limit = max(1, intval($this->request->limit ?? 10));
        $examType = intval($this->request->examType ?? 0);
        // 正式考试模式只允许查看正式记录，避免从模拟记录里回看题目与解析
        if(intval($this->basic->basicexam['model'] ?? 0) === 2)$examType = 2;
        return $this->loadRecords($examType, $page, $limit);
    }

    /**
     * 阅卷详情页（服务端直出）：公共菜单 + 试卷概览 + 答题卡 + 逐题解析
     * ehId 由考试记录页的「详细 / 解析」按钮传入，只允许查看本人记录
     */
    public function Detail(): array
    {
        $ehId = intval($_GET['ehId'] ?? 0);
        $user = $this->request->getUser();
        $history = $ehId > 0 ? HistoryModel::find($ehId) : new HistoryModel([]);
        $error = '';
        if(!$history->ehid)
        {
            $error = '考试记录不存在或已被删除';
        }
        elseif((string)$history->ehpassport !== (string)($user?->userpassport ?? ''))
        {
            $error = '只能查看本人的考试记录';
        }
        $basic = $history->ehid ? Basic::find(intval($history->ehbasicid)) : new Basic([]);
        $basic->basicexam = json_decode((string)($basic->basicexam ?? ''), true) ?: [];
        $basic->basicpoint = json_decode((string)($basic->basicpoint ?? ''), true) ?: [];
        // 解析权限只看当前考场模式：正式考场仍不提供逐题解析，改成非正式后可回看历史记录
        if(!$error && intval($basic->basicexam['model'] ?? 0) === 2)
        {
            $error = '正式考试模式下暂不提供解析，请查看成绩单';
        }
        // 交卷时只落原始数据，总分/及格线等统计在这里补算一次并缓存
        if(!$error)$history = ExamService::cacheExamHistoryDetail($history);
        $formal = intval($basic->basicexam['model'] ?? 0) === 2;
        return [
            'tpl' => 'History_detail',
            'data' => [
                'pageTitle' => '阅卷详情',
                'metaDescription' => (string)($basic->basicdescribe ?? ''),
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid ?? 0),
                'basic' => [
                    'basicid' => intval($basic->basicid ?? 0),
                    'basic' => (string)($basic->basic ?? ''),
                ],
                'formal' => $formal,
                'menu' => $formal ? ExamService::formalMenu('history') : $this->menu(),
                'error' => $error,
                'record' => $error ? [] : $this->recordInfo($history, $user),
                'paper' => $error ? [] : $this->buildPaper($history),
            ]
        ];
    }

    /**
     * 试卷概览：标题、总分、得分、通过状态、考生信息
     */
    private function recordInfo(HistoryModel $history, ?object $user): array
    {
        $stats = json_decode((string)$history->ehstats, true);
        $setting = is_array($stats['setting'] ?? null) ? $stats['setting'] : [];
        $score = RenderService::numberText(floatval($history->ehscore));
        $type = intval($history->ehtype);
        $status = intval($history->ehstatus);
        $statusMeta = RenderService::historyStatus($status, intval($history->ehispass), '已通过');
        $name = (string)($user->username ?? '') ?: (string)$history->ehpassport;
        return [
            'ehid' => intval($history->ehid),
            'exam' => (string)$history->ehexam,
            'type' => $type,
            'typeName' => RenderService::examTypeName($type),
            'typeClass' => RenderService::examTypeClass($type),
            'score' => $score,
            'totalScore' => RenderService::numberText(floatval($setting['totalScore'] ?? 0)),
            'passMark' => RenderService::numberText(floatval($setting['passMark'] ?? 0)),
            'statusName' => $statusMeta['name'],
            'statusClass' => $statusMeta['class'],
            'startText' => RenderService::dateText($history->ehstarttime ? intval($history->ehstarttime) : null),
            'timeText' => RenderService::durationText(intval($history->ehtime)),
            'name' => $name,
            'initial' => mb_substr($name, 0, 1),
            'passport' => (string)$history->ehpassport,
        ];
    }

    /**
     * 逐题阅卷数据：题面、选项、你的答案、正确答案、得分、知识点、解析
     * 题目与作答取自阅卷明细快照，解析与题型名称回查题库
     */
    private function buildPaper(HistoryModel $history): array
    {
        $detail = HistoryDetail::findByEhId(intval($history->ehid));
        $setting = json_decode((string)$detail->ehdsetting, true) ?: [];
        $groupsRaw = json_decode((string)$detail->ehdquestion, true) ?: [];
        $answers = json_decode((string)$detail->ehdanswer, true) ?: [];
        $scores = json_decode((string)$detail->ehdscores, true) ?: [];
        $questionScore = (array)($setting['questionScore'] ?? []);
        $typeScore = [];
        foreach((array)($setting['questionTypes'] ?? []) as $typeId => $item)
        {
            $typeScore[intval($typeId)] = floatval($item['score'] ?? 0);
        }

        // 题干快照按题型分组，先摊平成 [题型, 题目, 材料] 列表
        // 材料题父题只作材料展示，实际题目是每个父题下的 children
        $all = [];
        foreach($groupsRaw as $typeId => $group)
        {
            foreach((array)($group['questions'] ?? []) as $question)$all[] = [intval($typeId), $question, ''];
            foreach((array)($group['rowsQuestions'] ?? []) as $rows)
            {
                $parent = trim((string)($rows['question'] ?? ''));
                $parentPoints = (array)($rows['points'] ?? []);
                foreach((array)($rows['children'] ?? []) as $question)
                {
                    $question['points'] = $parentPoints;
                    $all[] = [intval($typeId), $question, $parent];
                }
            }
        }
        $ids = array_values(array_unique(array_filter(array_map(fn($item) => intval($item[1]['questionid'] ?? 0), $all))));
        $explainMap = $this->explainMap($ids);
        $pointMap = $this->pointMap($this->collectPointIds($all));
        $typeMeta = $this->typeMeta();

        // 题型顺序优先用试卷设置里的排序，其余题型追加在后
        $sort = array_map('intval', (array)($setting['questionTypeSort'] ?? []));
        foreach(array_keys($groupsRaw) as $typeId)
        {
            if(!in_array(intval($typeId), $sort, true))$sort[] = intval($typeId);
        }

        $pending = intval($history->ehstatus) === 0;
        $ordinals = [1 => '一', 2 => '二', 3 => '三', 4 => '四', 5 => '五', 6 => '六', 7 => '七', 8 => '八'];
        $questions = [];
        $groups = [];
        $no = 0;
        $answerCount = 0;
        $rightCount = 0;
        foreach($sort as $typeId)
        {
            $items = array_values(array_filter($all, fn($item) => $item[0] === $typeId));
            if(!$items)continue;
            $groupTypeName = $typeMeta[$typeId]['name'] ?? ('题型' . $typeId);
            $actualTypeNames = [];
            foreach($items as $item)
            {
                $itemTypeId = intval($item[1]['questiontype'] ?? 0) ?: $typeId;
                $itemTypeName = (string)($typeMeta[$itemTypeId]['name'] ?? '');
                if($itemTypeName !== '' && !in_array($itemTypeName, $actualTypeNames, true))$actualTypeNames[] = $itemTypeName;
            }
            // 分组标题使用题目真实题型，不把材料父题单独命名为「材料题」
            if($actualTypeNames)$groupTypeName = implode('、', $actualTypeNames);
            $groupTitle = ($ordinals[count($groups) + 1] ?? (count($groups) + 1)) . '、' . $groupTypeName;
            $dots = [];
            foreach($items as $item)
            {
                $raw = $item[1];
                $parent = (string)($item[2] ?? '');
                $id = intval($raw['questionid'] ?? 0);
                $itemTypeId = intval($raw['questiontype'] ?? 0) ?: $typeId;
                $typeName = $typeMeta[$itemTypeId]['name'] ?? $groupTypeName;
                $tagClass = RenderService::typeTagClass($itemTypeId);
                $choice = (bool)($typeMeta[$itemTypeId]['choice'] ?? true);
                $no++;
                $fullScore = floatval($questionScore[$id] ?? ($typeScore[$itemTypeId] ?? ($typeScore[$typeId] ?? 0)));
                $score = floatval($scores[$id] ?? 0);
                $userAnswer = trim((string)($answers[$id] ?? ''));
                $correctAnswer = trim((string)($raw['questionanswer'] ?? ''));
                $options = RenderService::optionList($raw['questionhtml'] ?? []);
                $letters = strtoupper((string)preg_replace('/[^A-Za-z]/', '', $correctAnswer));
                $userLetters = strtoupper((string)preg_replace('/[^A-Za-z]/', '', $userAnswer));
                $optionList = [];
                foreach($options as $option)
                {
                    $isUser = $userLetters !== '' && str_contains($userLetters, $option['value']);
                    $isRight = $letters !== '' && str_contains($letters, $option['value']);
                    $state = '';
                    $badge = '';
                    if($isUser && $isRight)
                    {
                        $state = 'user-correct';
                        $badge = '你的答案';
                    }
                    elseif($isUser)
                    {
                        $state = 'user-wrong';
                        $badge = '你的答案';
                    }
                    elseif($isRight)
                    {
                        $state = 'correct-answer';
                        $badge = '正确答案';
                    }
                    $optionList[] = [
                        'letter' => $option['value'],
                        'text' => $option['text'],
                        'state' => $state,
                        'badge' => $badge,
                        'mark' => $isUser ? ($isRight ? '✓' : '✗') : ''
                    ];
                }

                // 未作答、满分、部分得分、0 分分别对应四种状态
                if($userAnswer === '')
                {
                    $status = 'blank';
                    $statusName = $pending ? '待批阅' : '未作答';
                }
                elseif($pending && !$choice)
                {
                    $status = 'pending';
                    $statusName = '待批阅';
                }
                elseif($fullScore > 0 && $score >= $fullScore - 0.001)
                {
                    $status = 'correct';
                    $statusName = '正确';
                }
                elseif($score > 0)
                {
                    $status = 'partial';
                    $statusName = '部分正确';
                }
                else
                {
                    $status = 'wrong';
                    $statusName = '错误';
                }
                if($userAnswer !== '')$answerCount++;
                if($status === 'correct')$rightCount++;
                $dots[] = ['no' => $no, 'index' => $no - 1, 'status' => $status];
                $pointNames = [];
                foreach((array)($raw['points'] ?? []) as $pointId)
                {
                    if(isset($pointMap[intval($pointId)]) && $pointMap[intval($pointId)] !== '')
                    {
                        $pointNames[] = $pointMap[intval($pointId)];
                    }
                }
                $questions[] = [
                    'index' => $no - 1,
                    'no' => $no,
                    'id' => $id,
                    'type' => $itemTypeId,
                    'typeName' => $typeName,
                    'tagClass' => $tagClass,
                    'choice' => $choice && $optionList,
                    'isParent' => intval($raw['questionisparent'] ?? 0) === 1,
                    'hasMaterial' => $parent !== '',
                    'materialHtml' => $parent !== '' ? nl2br(e($parent)) : '',
                    'status' => $status,
                    'statusName' => $statusName,
                    'score' => RenderService::numberText($score),
                    'fullScore' => RenderService::numberText($fullScore),
                    'isZero' => $score <= 0,
                    'contentHtml' => nl2br(e(trim((string)($raw['question'] ?? '')))),
                    'options' => $optionList,
                    'points' => $pointNames,
                    'userAnswer' => $userAnswer,
                    'correctAnswer' => $correctAnswer,
                    'explainHtml' => nl2br(e(trim((string)($explainMap[$id] ?? '')))),
                    'hasExplain' => trim((string)($explainMap[$id] ?? '')) !== ''
                ];
            }
            $groups[] = [
                'title' => $groupTitle,
                'typeName' => $groupTypeName,
                'count' => count($items),
                'dots' => $dots
            ];
        }
        // 首末题标记，模板里避免做算术
        $lastIndex = count($questions) - 1;
        foreach($questions as $i => $question)
        {
            $questions[$i]['isFirst'] = $i === 0;
            $questions[$i]['isLast'] = $i === $lastIndex;
        }
        return [
            'totalNumber' => $no,
            'answeredNumber' => $answerCount,
            'rightNumber' => $rightCount,
            'questions' => $questions,
            'groups' => $groups
        ];
    }

    /**
     * 批量取题目解析（阅卷快照里没有解析字段）
     */
    private function explainMap(array $ids): array
    {
        $map = [];
        if(!$ids)return $map;
        $rows = Question::getQuery()->select(['questionid', 'questiondescribe'])->whereIn('questionid', $ids)->get();
        foreach($rows as $row)
        {
            $map[intval($row['questionid'])] = (string)($row['questiondescribe'] ?? '');
        }
        return $map;
    }

    /**
     * 收集题目快照里引用的知识点 id
     */
    private function collectPointIds(array $all): array
    {
        $ids = [];
        foreach($all as $item)
        {
            foreach((array)($item[1]['points'] ?? []) as $pointId)
            {
                if(intval($pointId) > 0)$ids[intval($pointId)] = true;
            }
        }
        return array_keys($ids);
    }

    /**
     * 知识点 id => 名称
     */
    private function pointMap(array $ids): array
    {
        $map = [];
        if(!$ids)return $map;
        $rows = Point::getQuery()->select(['pointid', 'point'])->whereIn('pointid', $ids)->get();
        foreach($rows as $row)
        {
            $map[intval($row['pointid'])] = (string)($row['point'] ?? '');
        }
        return $map;
    }

    /**
     * 题型 id => 名称 / 是否选择型
     */
    private function typeMeta(): array
    {
        $map = [];
        foreach(QuestionType::getQuery()->get() as $row)
        {
            $id = intval($row['questid'] ?? 0);
            // questchoice 1~4 为选择型，101/102 及 5 为填空/问答
            $map[$id] = [
                'name' => (string)($row['questype'] ?? ''),
                'choice' => intval($row['questchoice'] ?? 0) <= 4
            ];
        }
        return $map;
    }

    /**
     * 成绩单页（服务端直出）：通过情况 + 总分 + 题型分析 + 知识点掌握
     * 交卷后直接跳到这里，只允许查看本人记录
     */
    public function Result(): array
    {
        $ehId = intval($_GET['ehId'] ?? 0);
        $user = $this->request->getUser();
        $history = $ehId > 0 ? HistoryModel::find($ehId) : new HistoryModel([]);
        $error = '';
        if(!$history->ehid)
        {
            $error = '考试记录不存在或已被删除';
        }
        elseif((string)$history->ehpassport !== (string)($user?->userpassport ?? ''))
        {
            $error = '只能查看本人的考试记录';
        }
        $basic = $history->ehid ? Basic::find(intval($history->ehbasicid)) : new Basic([]);
        $basic->basicexam = json_decode((string)($basic->basicexam ?? ''), true) ?: [];
        $basic->basicpoint = json_decode((string)($basic->basicpoint ?? ''), true) ?: [];
        if(!$error)$history = ExamService::cacheExamHistoryDetail($history);
        $record = $error ? [] : $this->recordInfo($history, $user);
        $stats = $error ? [] : (json_decode((string)$history->ehstats, true) ?: []);
        $pending = !$error && intval($history->ehstatus) === 0;
        $formal = intval($basic->basicexam['model'] ?? 0) === 2;
        return [
            'tpl' => 'History_result',
            'data' => [
                'pageTitle' => '成绩单',
                'metaDescription' => (string)($basic->basicdescribe ?? ''),
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid ?? 0),
                'basic' => [
                    'basicid' => intval($basic->basicid ?? 0),
                    'basic' => (string)($basic->basic ?? ''),
                ],
                'formal' => $formal,
                'menu' => $formal ? ExamService::formalMenu('history') : $this->menu(),
                'error' => $error,
                'ehid' => intval($history->ehid ?? 0),
                'record' => $record,
                'pending' => $pending,
                'passed' => !$pending && ($record['statusClass'] ?? '') === 'pass',
                'failed' => !$pending && ($record['statusClass'] ?? '') === 'fail',
                'typeRows' => $error ? [] : $this->typeAnalysisRows($stats),
                'pointRows' => $error ? [] : $this->pointAnalysisRows($stats),
            ]
        ];
    }

    /**
     * 题型维度统计：数值由 StatsService 计算，这里只做展示格式化
     */
    private function typeAnalysisRows(array $stats): array
    {
        $rows = StatsService::typeAnalysis($stats);
        foreach($rows as &$row)
        {
            $row['totalScore'] = RenderService::numberText($row['totalScore']);
            $row['rightScore'] = RenderService::numberText($row['rightScore']);
            $row['rate'] = RenderService::rateText($row['right'], $row['total']);
        }
        unset($row);
        return $rows;
    }

    /**
     * 知识点维度统计：数值由 StatsService 计算，这里只做展示格式化
     */
    private function pointAnalysisRows(array $stats): array
    {
        $rows = StatsService::pointAnalysis($stats);
        foreach($rows as &$row)
        {
            $row['rate'] = RenderService::rateText($row['right'], $row['total']);
        }
        unset($row);
        return $rows;
    }

    /**
     * 考试记录页（服务端直出）：左侧公共菜单 + 统计 + 第一页记录
     */
    public function Index():array
    {
        $basic = $this->basic;
        $model = intval($basic->basicexam['model'] ?? 0);
        $formal = $model === 2;
        $examType = $formal ? 2 : intval($_GET['examType'] ?? 0);
        $limit = 10;
        $result = $this->loadRecords($examType, 1, $limit);
        $subject = Subject::find(intval($basic->basicsubjectid))->subject ?? '';
        $summary = StatsService::summary(
            intval($basic->basicid),
            (string)($this->request->getUser()?->userpassport ?? ''),
            $formal ? 2 : null
        );
        $summary['max'] = RenderService::numberText((float)$summary['max'], 0);
        $summary['rateText'] = RenderService::rateText(intval($summary['rightNumber']), intval($summary['totalNumber']), 0);
        return [
            'tpl' => 'History',
            'data' => [
                'pageTitle' => '考试记录',
                'metaDescription' => $basic->basicdescribe ?? '',
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid),
                'basic' => [
                    'basicid' => intval($basic->basicid),
                    'basic' => $basic->basic,
                    'basicdescribe' => $basic->basicdescribe,
                    'basicnumber' => intval($basic->basicnumber),
                    'model' => $model,
                    'intime' => intval($basic->intime ?? 1),
                ],
                'subject' => $subject,
                'formal' => $formal,
                'records' => $result['data'],
                'total' => $result['total'],
                'limit' => $limit,
                'examType' => $examType,
                'types' => $formal ? [['type' => 2, 'label' => RenderService::examTypeName(2)]] : $this->typeTabs(),
                'summary' => $summary,
                'menu' => $formal ? ExamService::formalMenu('history') : $this->menu()
            ]
        ];
    }

    /**
     * 当前考场的本人考试记录（按时间倒序）
     * examType：0 全部、1 模拟考试、2 正式考试
     */
    private function loadRecords(int $examType, int $page, int $limit): array
    {
        $user = $this->request->getUser();
        $query = HistoryModel::getQuery()->orderBy('ehid', 'desc')
            ->where('ehbasicid', intval($this->basic->basicid))
            ->where('ehpassport', (string)($user?->userpassport ?? ''));
        if($examType > 0)$query->where('ehtype', $examType);
        $result = $query->paginate($page, $limit);
        $formal = intval($this->basic->basicexam['model'] ?? 0) === 2;
        $result['data'] = array_map(fn(array $row) => $this->formatRecord($row, $formal), $result['data']);
        return $result;
    }

    /**
     * 单条记录整理成模板/接口字段
     * 状态：ehstatus=0 表示含主观题待批阅；ehispass 判断是否通过
     */
    private function formatRecord(array $row, bool $formal): array
    {
        $stats = json_decode((string)($row['ehstats'] ?? ''), true);
        $setting = is_array($stats['setting'] ?? null) ? $stats['setting'] : [];
        $analysis = is_array($stats['questionTypeAnalysis'] ?? null) ? $stats['questionTypeAnalysis'] : [];
        $totalNumber = array_sum((array)($analysis['totalTypeNumber'] ?? []));
        $rightNumber = array_sum((array)($analysis['rightTypeNumber'] ?? []));
        $type = intval($row['ehtype']);
        $status = intval($row['ehstatus']);
        $ispass = intval($row['ehispass']);
        $statusMeta = RenderService::historyStatus($status, $ispass);
        return [
            'ehid' => intval($row['ehid']),
            'exam' => $row['ehexam'],
            'type' => $type,
            'typeName' => RenderService::examTypeName($type),
            'typeClass' => RenderService::examTypeClass($type),
            'score' => RenderService::numberText(floatval($row['ehscore'])),
            'totalScore' => RenderService::numberText(floatval($setting['totalScore'] ?? 0), 0),
            'ispass' => $ispass,
            'startText' => RenderService::dateText($row['ehstarttime'] ? intval($row['ehstarttime']) : null),
            'endText' => RenderService::dateText($row['ehendtime'] ? intval($row['ehendtime']) : null),
            'timeText' => RenderService::durationText(intval($row['ehtime'])),
            'statusName' => $statusMeta['name'],
            'statusClass' => $statusMeta['class'],
            'rate' => $totalNumber > 0 ? intval(round($rightNumber / $totalNumber * 100)) : 0,
            'rateText' => RenderService::rateText($rightNumber, $totalNumber, 0),
            'rightNumber' => $rightNumber,
            'totalNumber' => $totalNumber,
            // 正式考场只留成绩单；非正式考场统一放开解析、重做和错题入口
            'analysisable' => !$formal,
            'retakeable' => !$formal,
            'wrongable' => !$formal,
            // 正式记录始终不能删除，只有模拟记录可删
            'deletable' => $type < 2
        ];
    }

    /**
     * 考试类型切换项（type=0 表示全部）
     */
    private function typeTabs(): array
    {
        return [
            ['type' => 0, 'label' => '全部记录'],
            ['type' => 1, 'label' => RenderService::examTypeName(1)],
            ['type' => 2, 'label' => RenderService::examTypeName(2)],
        ];
    }

    /**
     * 左侧练习中心菜单（考试记录为当前项，改菜单只改 ExamService::appMenu）
     */
    private function menu(): array
    {
        return ExamService::appMenu('history',intval($basic->basicexam['model'] ?? 0));
    }
}
