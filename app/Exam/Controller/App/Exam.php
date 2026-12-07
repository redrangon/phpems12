<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamPaper;
use PHPEMS\App\Exam\Service\Model\ExamPaperSession;
use PHPEMS\App\Exam\Service\Model\ExamSession;
use PHPEMS\App\Exam\Service\Model\History;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 正式考试页：考试须知 + 未完成考试继续/放弃 + 试卷列表开始考试
 * 抽卷、计时、交卷仍由 Session 控制器负责，抽卷成功后与模拟考试共用 Paper 答题页
 */
class Exam extends Controller implements ControllerInterface
{

    static protected array $publicFlows = ['Auth', 'Exam', 'Tpl'];

    protected Basic $basic;
    protected ExamSession $session;

    public function __construct(protected RequestInterface $request)
    {
        parent::__construct($this->request);
        $basic = $this->request->getStore('basic');
        $this->basic = $basic instanceof Basic ? $basic : new Basic([]);
        $session = $this->request->getStore('session');
        $this->session = $session instanceof ExamSession ? $session : new ExamSession([]);
    }

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'subject' => 'Subject',
            'history' => 'ExamHistory',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => ['Auth', 'Exam', 'Tpl'],
            'data' => ['Auth', 'Exam', 'Json'],
            'subject' => ['Auth', 'Exam', 'Json'],
            'history' => ['Auth', 'Exam', 'Json'],
        ];
        return $flows[$action] ?? static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action] ?? [];
    }

    /**
     * 正式考试页（服务端直出）
     * 只有考场模式为正式考试（basicexam.model=2）时才展示试卷与开始考试入口
     */
    public function Index():array
    {
        $basic = $this->basic;
        $data = $this->formalData();
        return [
            'tpl' => 'Exam',
            'data' => [
                'pageTitle' => '正式考试',
                'metaDescription' => (string)($basic->basicdescribe ?? ''),
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid),
                'basic' => [
                    'basicid' => intval($basic->basicid),
                    'basic' => (string)($basic->basic ?? ''),
                    'basicdescribe' => (string)($basic->basicdescribe ?? ''),
                    'basicnumber' => intval($basic->basicnumber ?? 0),
                    'model' => $data['model'],
                    'intime' => $data['intime'],
                    'opentime' => (string)($basic->basicexam['opentime'] ?? ''),
                    'closetime' => (string)($basic->basicexam['closetime'] ?? ''),
                    'selectrule' => $data['selectrule'],
                    'facetime' => $data['facetime'],
                    'examnumber' => $data['examNumber'],
                ],
                'subject' => Subject::find(intval($basic->basicsubjectid ?? 0))->subject ?? '',
                'model' => $data['model'],
                'formal' => $data['formal'],
                'intime' => $data['intime'],
                'selectrule' => $data['selectrule'],
                'papers' => $data['papers'],
                'session' => $data['session'],
                'hasNumber' => $data['hasNumber'],
                'canStart' => $data['formal'] && $data['intime'] === 1 && $data['hasNumber'],
                'examNumber' => $data['examNumber'],
                'usedNumber' => $data['usedNumber'],
                'guide' => $this->guide(),
                'menu' => ExamService::formalMenu('exam'),
            ]
        ];
    }

    /**
     * 试卷 / 未完成会话 / 次数接口（异步刷新时使用，字段与首屏直出一致）
     */
    public function Data(): array
    {
        return $this->formalData();
    }

    /**
     * 正式考试页所需数据：正式试卷、未完成会话、剩余考试次数
     */
    private function formalData(): array
    {
        $basic = $this->basic;
        $model = intval($basic->basicexam['model'] ?? 0);
        $isFormal = $model === 2;
        $basicId = intval($basic->basicid);
        $passport = (string)($this->request->getUser()?->userpassport ?? '');

        $paperIds = [];
        foreach((array)($basic->basicexam['self'] ?? []) as $paperId)
        {
            $paperId = intval($paperId);
            if($paperId)$paperIds[] = $paperId;
        }

        $papers = [];
        if($isFormal && $paperIds)
        {
            $rows = ExamPaper::getQuery()
                ->select(['examid', 'exam', 'examtotalscore', 'exampassmark', 'examtotaltime', 'examtype'])
                ->whereIn('examid', $paperIds)
                ->get();
            $paperMap = [];
            foreach($rows as $row)$paperMap[intval($row['examid'])] = $row;
            // 按后台配置的试卷顺序输出
            foreach($paperIds as $paperId)
            {
                if(!isset($paperMap[$paperId]))continue;
                $paper = $paperMap[$paperId];
                $papers[] = [
                    'examid' => $paperId,
                    'exam' => (string)$paper['exam'],
                    'totalScore' => RenderService::numberText((float)$paper['examtotalscore']),
                    'passMark' => RenderService::numberText((float)$paper['exampassmark']),
                    'totalTime' => intval($paper['examtotaltime']),
                    'typeName' => RenderService::paperTypeName(intval($paper['examtype'])),
                ];
            }
        }

        // 未完成的正式考试会话（同一考场同一类型只保留一场）
        $session = [];
        if($isFormal)
        {
            $row = ExamPaperSession::getQuery()
                ->select(['esid', 'examsessionid', 'examsession', 'examsessionpaperid', 'examsessionstarttime', 'examsessionuseranswer'])
                ->where('examsessiontype', 2)
                ->where('examsessionpassport', $passport)
                ->where('examsessionbasicid', $basicId)
                ->where('examsessionplanid', 0)
                ->orderBy('esid', 'desc')
                ->first();
            if($row)
            {
                $answers = json_decode((string)($row['examsessionuseranswer'] ?? ''), true);
                $answered = 0;
                if(is_array($answers))
                {
                    foreach($answers as $answer)
                    {
                        if(is_array($answer) ? !empty($answer) : trim((string)$answer) !== '')$answered++;
                    }
                }
                $session = [
                    'examsessionid' => (string)$row['examsessionid'],
                    'exam' => (string)$row['examsession'],
                    'startTime' => intval($row['examsessionstarttime']),
                    'startText' => RenderService::dateText(intval($row['examsessionstarttime']), 'Y-m-d H:i:s', ''),
                    'answered' => $answered,
                ];
            }
        }

        // 正式考试才限制考试次数，模拟考试不限制
        $hasNumber = true;
        $examNumber = 0;
        $usedNumber = 0;
        if($isFormal)
        {
            $examNumber = intval($basic->basicexam['examnumber'] ?? 0);
            if($examNumber > 0)
            {
                $usedNumber = (int)History::getQuery()
                    ->where('ehtype', 2)
                    ->where('ehpassport', $passport)
                    ->where('ehbasicid', $basicId)
                    ->where('ehplanid', 0)
                    ->count();
                $hasNumber = $usedNumber < $examNumber;
            }
        }

        return [
            'model' => $model,
            'formal' => $isFormal,
            'intime' => intval($basic->intime ?? 1),
            'selectrule' => intval($basic->basicexam['selectrule'] ?? 0),
            'facetime' => intval($basic->basicfacetime ?? 0),
            'papers' => $papers,
            'session' => $session,
            'hasNumber' => $hasNumber,
            'examNumber' => $examNumber,
            'usedNumber' => $usedNumber,
        ];
    }

    /**
     * 正式考试须知（与 Vue 版正式考试页文案一致，key 为序号）
     */
    private function guide(): array
    {
        return [
            1 => '点击考试名称按钮进入答题界面，考试开始计时。',
            2 => '在考试过程中，您可以通过顶部的考试时间来掌握自己的做题时间。',
            3 => '提交试卷后，可以在「考试记录」中查看成绩与题型、知识点统计。',
            4 => '系统自动记录正式考试的考试记录，考试结束后可以进入「考试记录」功能进行查看。',
        ];
    }

    /**
     * 正式考试记录（JSON）：本考场本人 ehtype=2 的记录
     */
    public function ExamHistory(): array
    {
        $page = max(1, intval($this->request->page ?? 1));
        $limit = max(1, intval($this->request->limit ?? 20));
        $query = History::getQuery()->orderBy('ehid', 'desc')
            ->where('ehbasicid', intval($this->basic->basicid))
            ->where('ehplanid', 0)
            ->where('ehpassport', (string)($this->request->getUser()?->userpassport ?? ''))
            ->where('ehtype', 2);
        $data = $query->paginate($page, $limit);
        array_walk($data['data'], function (&$item) {
            $item['ehstarttime'] = RenderService::dateText(intval($item['ehstarttime']), 'Y-m-d H:i:s', '');
            $item['ehendtime'] = RenderService::dateText(intval($item['ehendtime']), 'Y-m-d H:i:s', '');
        });
        return $data;
    }

    /**
     * 当前考场科目
     */
    public function Subject(): array
    {
        return Subject::find(intval($this->basic->basicsubjectid ?? 0))->getRaw();
    }
}
