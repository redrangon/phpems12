<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic as BasicModel;
use PHPEMS\App\Exam\Service\Model\ExamMember;
use PHPEMS\App\Exam\Service\Model\ExamPaper;
use PHPEMS\App\Exam\Service\Model\ExamPrice;
use PHPEMS\App\Exam\Service\Model\ExamSession;
use PHPEMS\App\Exam\Service\Model\History;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\App\User\Service\Model\UserExpense;
use PHPEMS\App\User\Service\Model\UserMoney;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Basic extends Controller implements ControllerInterface
{

    static protected array $publicFlows = ['Tpl'];

    protected BasicModel $basic;

    public function __construct(protected RequestInterface $request)
    {
        parent::__construct($this->request);
        // Exam 流程会把考场数据写入 store，当前考场动作需要据此读取考场信息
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
            'info' => 'Info',
            'price' => 'Price',
            'buy' => 'Buy',
            'session' => 'SetSession',
            'current' => 'CurrentBasic'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => ['Auth','Tpl'],
            'info' => ['Auth','Json'],
            'price' => ['Auth','Json'],
            'buy' => ['Auth','Json'],
            'session' => ['Auth','Json'],
            'current' => ['Auth','Exam','Json']
        ];
        return $flows[$action]??self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [
            'index' => ['Json']
        ];
        return $outFlows[$action]??[];
    }

    /**
     * 考场详情页（服务端渲染）
     * 页面为 GET 请求，参数从 $_GET 读取（Json 请求类不解析 query）
     */
    public function Index(): array
    {
        $basicId = intval($_GET['basicId'] ?? 0);
        $user = $this->request->getUser();
        $detail = $basicId ? $this->loadDetail($basicId) : $this->emptyDetail();
        return [
            'tpl' => 'Basic',
            'data' => [
                'pageTitle' => $detail['basic']['basic'] ?? '考场详情',
                'metaDescription' => $detail['basic']['basicdescribe'] ?? '',
                'basicId' => $basicId,
                'catId' => intval($detail['basic']['basiccatid'] ?? 0),
                'basic' => $detail['basic'],
                'subject' => $detail['subject'],
                'papers' => $detail['papers'],
                'prices' => $detail['prices'],
                'stats' => $detail['stats'],
                'my' => $detail['my'],
                'user' => $user ? $user->getRaw() : null
            ]
        ];
    }

    /**
     * 详情 JSON：开通成功后前端原地刷新「已开通 / 到期时间」
     */
    public function Info(): array
    {
        $basicId = intval($this->request->basicId ?? 0);
        if(!$basicId)error(['error' => '参数错误']);
        $detail = $this->loadDetail($basicId);
        if(empty($detail['basic']))error(['error' => '考场不存在']);
        return $detail;
    }

    public function Price(): array
    {
        $basicId = intval($this->request->basicId ?? 0);
        if(!$basicId)return [];
        return ExamPrice::findByBasicId($basicId);
    }

    /**
     * 积分开通考场：扣积分 → 写消费流水 → 延长/新增考场授权
     */
    public function Buy(): array
    {
        $priceId = intval($this->request->priceId ?? 0);
        if(!$priceId)error(['error' => '记录不存在']);
        $user = $this->request->getUser();
        if(!$user?->userpassport)error(['error' => '请您先登录','code' => 401]);
        $price = ExamPrice::find($priceId);
        if(!$price->epid)error(['error' => '价格记录不存在']);
        $basic = BasicModel::find(intval($price->epbasicid));
        if(!$basic->basicid)error(['error' => '考场记录不存在']);
        $amount = intval($price->epamount);
        $days = intval($price->epdays);
        $passport = $user->userpassport;
        $userMoney = UserMoney::findByPassport($passport);
        if(intval($userMoney->umamount) < $amount)error(['error' => '积分不足，请先充值']);
        try{
            ExamMember::getDB()->transaction(function() use ($amount,$days,$passport,$basic){
                UserMoney::getQuery()->where('umpassport', $passport)->update([
                    'umamount' => fn() => "umamount - {$amount}"
                ]);
                UserExpense::getQuery()->insert([
                    'ueamount' => $amount,
                    'uepassport' => $passport,
                    'uetime' => TIME,
                    'uedescribe' => '购买考场'.$basic->basic
                ]);
                $examMember = ExamMember::findByPassportAndSubjectId($passport, intval($basic->basicid));
                if(!$examMember->emid)
                {
                    $examMember = ExamMember::fillWithInit([
                        'embasicid' => intval($basic->basicid),
                        'empassport' => $passport,
                        'emstarttime' => TIME,
                        'emendtime' => TIME + 86400 * $days
                    ]);
                }
                else
                {
                    $examMember->emendtime = max(TIME, intval($examMember->emendtime)) + 86400 * $days;
                }
                if(!$examMember->save())throw new \PDOException('考场授权写入失败');
            });
        }
        catch (\Exception $e){
            error(['error' => '扣款失败，请稍后尝试！']);
        }
        return ['msg' => '开通成功'];
    }

    /**
     * 建立考试会话：练习/考试页（Exercise、Paper）都依赖该会话读取考场配置
     */
    public function SetSession(): array
    {
        $basicId = intval($this->request->basicId ?? $this->request->examId ?? 0);
        if(!$basicId)error(['error' => '参数错误']);
        $user = $this->request->getUser();
        if(!$user?->userpassport)error(['error' => '请您先登录','code' => 401]);
        $basic = BasicModel::find($basicId);
        if(!$basic->basicid)error(['error' => '考场不存在']);
        if(!ExamMember::findByPassportAndSubjectIdWithTime($user->userpassport, $basicId)->emid)error(['error' => '您还没有开通本考场']);
        $session = ExamSession::findByPassport($user->userpassport);
        if(!$session->esid)
        {
            $session = ExamSession::fillWithInit([
                'espassport' => $user->userpassport,
                'esbasicid' => $basicId
            ]);
            $session->save();
        }
        elseif(intval($session->esbasicid) != $basicId)
        {
            $session->esbasicid = $basicId;
            $session->save();
        }
        return ['msg' => '设置成功'];
    }

    public function CurrentBasic(): array
    {
        $basic = $this->basic->getRaw();
        return $basic??[];
    }

    /**
     * 汇总详情页所需的全部数据：首屏直出与 Info 接口共用，保证两处字段一致
     */
    private function loadDetail(int $basicId): array
    {
        $basic = BasicModel::find($basicId)->getRaw();
        if(!($basic['basicid'] ?? false))return $this->emptyDetail();
        $basicexam = json_decode($basic['basicexam'] ?? '', true) ?: [];
        $model = intval($basicexam['model'] ?? 0);
        $basic['model'] = $model;
        $basic['examnumber'] = intval($basicexam['examnumber'] ?? 0);
        $basic['opentime'] = ($basicexam['opentime'] ?? '') ?: '不限制';
        $basic['closetime'] = ($basicexam['closetime'] ?? '') ?: '不限制';
        $paperIds = array_values(array_filter((array)($model == 2 ? ($basicexam['self'] ?? []) : ($basicexam['auto'] ?? []))));
        $papers = [];
        if($paperIds)
        {
            $papers = ExamPaper::getQuery()->select(['examid','exam','examtotalscore','examtotaltime','exampassmark'])
                ->whereIn('examid', $paperIds)->get();
        }
        $subject = Subject::find(intval($basic['basicsubjectid']))->subject ?? '';
        $my = ['opened' => 0,'endtime' => 0];
        $user = $this->request->getUser();
        if($user?->userpassport)
        {
            $member = ExamMember::findByPassportAndSubjectIdWithTime($user->userpassport, $basicId);
            if($member->emid)$my = ['opened' => 1,'endtime' => intval($member->emendtime)];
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
                'joined' => intval(History::getQuery()->where('ehbasicid', $basicId)->count())
            ],
            'my' => $my
        ];
    }

    private function emptyDetail(): array
    {
        return [
            'basic' => [],
            'subject' => '',
            'papers' => [],
            'prices' => [],
            'stats' => ['number' => 0,'minutes' => 0,'passmark' => 0,'joined' => 0],
            'my' => ['opened' => 0,'endtime' => 0]
        ];
    }
}
