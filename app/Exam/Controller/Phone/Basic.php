<?php

namespace PHPEMS\App\Exam\Controller\Phone;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\App\Exam\Service\Model\Basic as BasicModel;
use PHPEMS\App\Exam\Service\Model\ExamMember;
use PHPEMS\App\Exam\Service\Model\ExamPaper;
use PHPEMS\App\Exam\Service\Model\ExamPrice;
use PHPEMS\App\Exam\Service\Model\History;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 手机端考场详情与当前考场功能列表
 */
class Basic extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth', 'Tpl'];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
            'page' => 'Page',
            'question' => 'Question',
        ];
    }

    static public function withFlows($action = 'index'): array
    {
        $flows = [
            'page' => ['Auth@user', 'Exam', 'Tpl'],
        ];
        return $flows[$action] ?? self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'): array
    {
        return [];
    }

    /**
     * 试题库已独立为 Phone\Question 控制器，这里只保留旧地址跳转，避免书签失效
     */
    public function Question(): void
    {
        header('Location: ' . Site::getConfig('basePath') . 'index.php/exam/phone/question', true, 302);
        exit();
    }

    /**
     * 当前考场功能列表：仅使用 Exam 流程写入的会话与考场，不接收 basicId 参数
     */
    public function Page(): array
    {
        $basicModel = $this->request->getStore('basic');
        if (!$basicModel instanceof BasicModel || !intval($basicModel->basicid)) {
            error(['error' => '当前考场不存在或会话已失效', 'code' => 401]);
        }

        $basic = $basicModel->getRaw();
        $exam = $basic['basicexam'] ?? [];
        if (is_string($exam)) {
            $exam = json_decode($exam, true) ?: [];
        }
        $model = intval(is_array($exam) ? ($exam['model'] ?? 0) : 0);
        $basic['model'] = $model;
        $basic['modelLabel'] = $model === 2 ? '正式考试' : '自由练习';

        $menu = $model === 2
            ? ExamService::formalMenu('', 'phone')
            : ExamService::appMenu('', $model,'phone');

        return [
            'tpl' => 'Functions',
            'data' => [
                'pageTitle' => ($basic['basic'] ?? '当前考场') . ' - 功能列表',
                'metaDescription' => $basic['basicdescribe'] ?? '',
                'basic' => $basic,
                'menu' => $menu,
                // 功能列表自身不显示「返回功能列表」入口
                'hideFunctionList' => true,
            ],
        ];
    }

    public function Index(): array
    {
        $basicId = intval($_GET['basicId'] ?? 0);
        $detail = $basicId ? $this->loadDetail($basicId) : $this->emptyDetail();
        $basic = $detail['basic'];

        if (!empty($basic['basicid'])) {
            $basic['modelLabel'] = intval($basic['model'] ?? 0) === 2 ? '正式考试' : '自由练习';
            $basic['opentime'] = $basic['opentime'] ?: '不限制';
            $basic['closetime'] = $basic['closetime'] ?: '不限制';
        }

        if (!empty($detail['my']['endtime'])) {
            $detail['my']['endtimeDate'] = RenderService::dateText(intval($detail['my']['endtime']), 'Y-m-d', '');
        } else {
            $detail['my']['endtimeDate'] = '';
        }

        $user = $this->request->getUser();
        $currentUrl = 'index.php/exam/phone/basic?basicId=' . $basicId;

        return [
            'tpl' => 'Basic',
            'data' => [
                'pageTitle' => $basic['basic'] ?? '考场详情',
                'metaDescription' => $basic['basicdescribe'] ?? '',
                'basicId' => $basicId,
                'basic' => $basic,
                'subject' => $detail['subject'],
                'papers' => $detail['papers'],
                'prices' => $detail['prices'],
                'stats' => $detail['stats'],
                'my' => $detail['my'],
                'user' => $user ? $user->getRaw() : null,
                'loginRedirect' => urlencode($currentUrl),
                // 考场详情页不显示「返回功能列表」
                'hideFunctionList' => true,
            ],
        ];
    }

    private function loadDetail(int $basicId): array
    {
        $basic = BasicModel::find($basicId)->getRaw();
        if (!($basic['basicid'] ?? false)) {
            return $this->emptyDetail();
        }

        $basicexam = json_decode($basic['basicexam'] ?? '', true) ?: [];
        $model = intval($basicexam['model'] ?? 0);
        $basic['model'] = $model;
        $basic['examnumber'] = intval($basicexam['examnumber'] ?? 0);
        $basic['opentime'] = $basicexam['opentime'] ?? '';
        $basic['closetime'] = $basicexam['closetime'] ?? '';

        $paperIds = array_values(array_filter((array)($model == 2 ? ($basicexam['self'] ?? []) : ($basicexam['auto'] ?? []))));
        $papers = [];
        if ($paperIds) {
            $papers = ExamPaper::getQuery()
                ->select(['examid', 'exam', 'examtotalscore', 'examtotaltime', 'exampassmark'])
                ->whereIn('examid', $paperIds)
                ->get();
        }

        $subject = Subject::find(intval($basic['basicsubjectid']))->subject ?? '';
        $my = ['opened' => 0, 'endtime' => 0];
        $user = $this->request->getUser();
        if ($user?->userpassport) {
            $member = ExamMember::findByPassportAndSubjectIdWithTime($user->userpassport, $basicId);
            if ($member->emid) {
                $my = ['opened' => 1, 'endtime' => intval($member->emendtime)];
            }
        }

        return [
            'basic' => $basic,
            'subject' => $subject,
            'papers' => $papers,
            'prices' => ExamPrice::findByBasicId($basicId),
            'stats' => [
                'number' => ExamService::countBasicQuestions($basic),
                'minutes' => intval($papers[0]['examtotaltime'] ?? 0),
                'passmark' => floatval($papers[0]['exampassmark'] ?? 0),
                'joined' => intval(History::getQuery()->where('ehbasicid', $basicId)->count()),
            ],
            'my' => $my,
        ];
    }

    private function emptyDetail(): array
    {
        return [
            'basic' => [],
            'subject' => '',
            'papers' => [],
            'prices' => [],
            'stats' => ['number' => 0, 'minutes' => 0, 'passmark' => 0, 'joined' => 0],
            'my' => ['opened' => 0, 'endtime' => 0],
        ];
    }
}
