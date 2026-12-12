<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamPaper;
use PHPEMS\App\Exam\Service\Model\ExamPaperSession;
use PHPEMS\App\Exam\Service\Model\ExamSession;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Mock extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Tpl'];
    protected Basic $basic;
    protected ExamSession $session;

    /**
     * Exam 流程已把当前考场（basic）与会话写入 request store，这里取出来用
     */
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
            'data' => 'Data'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => ['Auth','Exam','Tpl'],
            'data' => ['Auth','Exam','Json'],
        ];
        return $flows[$action]??static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    /**
     * 模拟考试页（服务端直出）：考试须知 + 未完成考试 + 试卷列表
     */
    public function Index():array
    {
        $basic = $this->basic;
        $data = $this->paperData();
        return [
            'tpl' => 'Mock',
            'data' => [
                'pageTitle' => '模拟考试',
                'metaDescription' => $basic->basicdescribe ?? '',
                'catId' => intval($basic->basiccatid ?? 0),
                'basicId' => intval($basic->basicid),
                'basic' => [
                    'basicid' => intval($basic->basicid),
                    'basic' => $basic->basic,
                    'basicdescribe' => $basic->basicdescribe,
                    'basicnumber' => intval($basic->basicnumber),
                    'model' => $data['model'],
                    'intime' => $data['intime'],
                ],
                'model' => $data['model'],
                'formal' => $data['formal'],
                'intime' => $data['intime'],
                'papers' => $data['papers'],
                'session' => $data['session'],
                'hasNumber' => $data['hasNumber'],
                'canStart' => $data['intime'] === 1 && $data['hasNumber'],
                'examNumber' => $data['examNumber'],
                'usedNumber' => $data['usedNumber'],
                'guide' => $this->guide(),
                'menu' => ExamService::appMenu('mock',intval($basic->basicexam['model'] ?? 0)),
            ]
        ];
    }

    /**
     * 试卷列表接口（异步刷新时使用，字段与首屏直出保持一致）
     */
    public function Data(): array
    {
        return $this->paperData();
    }

    /**
     * 模拟考试页所需的试卷 / 未完成会话 / 次数限制
     * 模拟模式取 basicexam.auto，正式考试模式取 basicexam.self
     */
    private function paperData(): array
    {
        $basic = $this->basic;
        $model = intval($basic->basicexam['model'] ?? 0);
        $isFormal = $model === 2;
        $basicId = intval($basic->basicid);
        $passport = (string)($this->request->getUser()?->userpassport ?? '');

        // 正式考试模式从正式考试页进入，模拟考试页只给提示，不再展示试卷与次数
        if($isFormal)
        {
            return [
                'model' => $model,
                'formal' => true,
                'intime' => intval($basic->intime ?? 1),
                'papers' => [],
                'session' => [],
                'hasNumber' => true,
                'examNumber' => 0,
                'usedNumber' => 0,
            ];
        }

        $paperIds = (array)($basic->basicexam['auto'] ?? []);
        $ids = [];
        foreach($paperIds as $paperId)
        {
            $paperId = intval($paperId);
            if($paperId)$ids[] = $paperId;
        }
        $papers = [];
        if($ids)
        {
            $rows = ExamPaper::getQuery()
                ->select(['examid','exam','examtotalscore','exampassmark','examtotaltime','examtype'])
                ->whereIn('examid', $ids)
                ->get();
            $paperMap = [];
            foreach($rows as $row)$paperMap[intval($row['examid'])] = $row;
            // 按后台配置的试卷顺序输出
            foreach($ids as $paperId)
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

        // 未完成的考试会话（同一考场同一类型只保留一场）
        $session = [];
        $row = ExamPaperSession::getQuery()
            ->select(['esid','examsessionid','examsession','examsessionpaperid','examsessionstarttime','examsessionuseranswer'])
            ->where('examsessiontype', 1)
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

        // 模拟考试不限制次数：不再计算考试次数，页面也不展示次数
        return [
            'model' => $model,
            'formal' => false,
            'intime' => intval($basic->intime ?? 1),
            'papers' => $papers,
            'session' => $session,
            'hasNumber' => true,
            'examNumber' => 0,
            'usedNumber' => 0,
        ];
    }

    /**
     * 考试须知（与 Vue 版模拟考试页文案一致，key 为序号）
     */
    private function guide(): array
    {
        return [
            1 => '点击「开始考试」按钮进入答题界面，考试开始计时。',
            2 => '在模拟考试过程中，您可以通过顶部的考试时间来掌握自己的做题时间。',
            3 => '提交试卷后，可以通过「查看答案和解析」功能进行总结学习。',
            4 => '系统自动记录模拟考试的考试记录，考试结束后可以进入「考试记录」功能进行查看。',
        ];
    }
}
