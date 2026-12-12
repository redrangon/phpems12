<?php

namespace PHPEMS\App\Course\Controller\App;

use PHPEMS\App\Course\Service\Model\CourseCategory;
use PHPEMS\App\Course\Service\Model\CourseMember;
use PHPEMS\App\Course\Service\Model\CourseSession;
use PHPEMS\App\Course\Service\Model\CoursePrice;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\App\User\Service\Model\UserExpense;
use PHPEMS\App\User\Service\Model\UserMoney;
use PHPEMS\App\Course\Service\Model\Course;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Subject extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'item' => 'Item',
            'detail' => 'Detail',
            'price' => 'Price',
            'buy' => 'Buy',
            'my' => 'My',
            'session' => 'setSession'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => array_merge(static::$publicFlows, ['Tpl']),
            // 开通状态、购买和进入课程都依赖当前登录用户
            'buy' => ['Auth@user','Json'],
            'my' => ['Auth@user','Json'],
            'session' => ['Auth@user','Json'],
        ];
        return $flows[$action]??static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [
            'index' => ['Json']
        ];
        return $outFlows[$action]??[];
    }

    public function setSession(): array
    {
        $csId = $this->request->csId??null;
        if(!$csId)error(['error' => '参数错误']);
        $course = CourseSubject::find($csId);
        if(!$course->csid)error(['error' => '课程不存在']);
        $user = $this->request->getUser();
        $courseMember = CourseMember::findByPassportAndSubjectIdWithTime($user->userpassport,$csId);
        if(!$courseMember->cmid)error(['error' => '您没有开通本课程']);
        $session = CourseSession::findByPassport($user->userpassport);
        if(!$session->csnid)
        {
            $session = CourseSession::fillWithInit([
                'csnpassport' => $user->userpassport,
                'csncsid' => $csId,
            ]);
            $session->save();
        }
        else
        {
            if($session->csncsid != $csId)
            {
                $session->csncsid = $csId;
                $session->save();
            }
        }
        return ['msg' => '设置成功'];
    }

    /**
     * 课程（科目）基本信息
     */
    public function Item(): array
    {
        $csId = intval($this->request->csId);
        if (!$csId) {
            return [];
        }
        $subject = CourseSubject::find($csId);
        return $subject->csid ? $subject->getRaw() : [];
    }

    /**
     * 当前用户在该课程下的开通状态
     */
    public function My(): array
    {
        $csId = intval($this->request->csId);
        if (!$csId) {
            return [];
        }
        $user = $this->request->getUser();
        $member = CourseMember::findByPassportAndSubjectId($user->userpassport, $csId);
        if (!$member->cmid) {
            return ['opened' => 0, 'cmendtime' => 0];
        }
        return [
            'opened' => intval($member->cmendtime) > TIME ? 1 : 0,
            'cmendtime' => intval($member->cmendtime),
        ];
    }

    public function Buy(): array
    {
        $priceId = $this->request->priceId??null;
        if($priceId)
        {
            $price = CoursePrice::find($priceId);
            if($price->cpId)
            {
                $user = $this->request->getUser();
                $userMoney = UserMoney::findByPassport($user->userpassport);
                if($userMoney->umamount >= $price->cpamount)
                {
                    try{
                        $course = CourseSubject::find($price->cpcsid);
                        if(!$course->csId)throw new \Exception('课程记录不存在');
                        CourseMember::getDB()->transaction(function() use ($price, $user,$course){
                            $amount = intval($price->cpamount);
                            if($amount > 0)
                            {
                                $affected = UserMoney::getQuery()
                                    ->where('umpassport', $user->userpassport)
                                    ->where('umamount', '>=', $amount)
                                    ->update([
                                        'umamount' => function() use ($amount){
                                            return "umamount - {$amount}";
                                        }
                                    ]);
                                if(!$affected)
                                {
                                    throw new \Exception('余额不足，请先充值');
                                }
                            }
                            UserExpense::getQuery()->insert([
                                'ueamount' => $price->cpamount,
                                'uepassport' => $user->userpassport,
                                'uetime' => TIME,
                                'uedescribe' => '购买课程'.$course->cstitle,
                            ]);
                            $courseMember = CourseMember::findByPassportAndSubjectId($user->userpassport, $course->csId);
                            if(!$courseMember->cmId)
                            {
                                $courseMember = CourseMember::fillWithInit([
                                    'cmcsid' => $course->csId,
                                    'cmpassport' => $user->userpassport,
                                    'cmstarttime' => TIME,
                                    'cmendtime' => TIME + 86400 * $price->cpdays,
                                ]);
                                $courseMember->save();
                            }
                            else
                            {
                                $courseMember->cmendtime = max(TIME,$courseMember->cmendtime) + 86400 * $price->cpdays;
                                $courseMember->save();
                            }
                        });
                        return ['msg' => '开通成功'];
                    }
                    catch (\Exception $e)
                    {
                        error(['error' => '扣款失败，请稍后尝试！'.$e->getMessage()]);
                    }
                }
                else error(['error' => '金额不足']);
            }
            error(['error' => '价格记录不存在']);
        }
        error(['error' => '记录不存在']);
    }

    public function Price(): array
    {
        $csId = $this->request->csId??null;
        if($csId)
        {
            $data = CourseSubject::find($csId);
            if($data->csId)
            {
                return CoursePrice::findByCsId($csId);
            }
        }
        return [];
    }

    public function Detail(): array
    {
        // TODO: 实现数据查询逻辑
        // 示例：
        $csId = $this->request->csId??null;
        if($csId)
        {
            $query = Course::getQuery()
                ->select(['courseid', 'coursetitle', 'coursemodule', 'coursecsid','coursedirid'])
                ->orderBy('coursesequence', 'desc')
                ->orderBy('courseid', 'DESC');
            return $query->where('coursecsid', $csId)->get();
        }
        return $data??[];
    }
    /**
     * 获取数据列表
     */
    public function Data(): array
    {
        // TODO: 实现数据查询逻辑
        // 示例：
        $query = CourseSubject::getQuery()->orderBy('cssequence','desc')->orderBy('csid', 'DESC');
        $page = $this->request->page ?? 1;
        $limit = $this->request->limit ?? 20;
        $catId = $this->request->catId ?? null;
        if($catId)
        {
            $catTree = CourseCategory::getCategoryTree();
            $children = CourseCategory::getAllDescendantIds($catTree, $catId);
            $children[] = $catId;
            $query->whereIn('cscatid', $children);
        }
        $data = $query->paginate($page, $limit);
        if($data['total'] > 0)
        {
            $ids = array_column($data['data'], 'csid');
            $priceMap = [];
            foreach (CoursePrice::getQuery()->select(['cpcsid','MIN(cpamount) AS minprice'])->whereIn('cpcsid', $ids)->groupBy('cpcsid')->get() as $p)
            {
                $priceMap[$p['cpcsid']] = intval($p['minprice']);
            }
            $lessonMap = [];
            foreach (Course::getQuery()->select(['coursecsid','COUNT(*) AS lessoncount'])->where('coursemodule','!=','dir')->whereIn('coursecsid', $ids)->groupBy('coursecsid')->get() as $l)
            {
                $lessonMap[$l['coursecsid']] = intval($l['lessoncount']);
            }
            array_walk($data['data'], function (&$item) use ($priceMap, $lessonMap){
                $item['cstime'] = date('Y-m-d', $item['cstime']);
                $item['minprice'] = $priceMap[$item['csid']] ?? null;
                $item['lessoncount'] = $lessonMap[$item['csid']] ?? 0;
            });
        }
        return $data;
    }

    public function Index(): array
    {
        $csId = $this->request->csId??null;
        $prices = [];
        $lessonCount = 0;
        $user = $this->request->getUser();
        $my = [
            'opened' => 0,
            'endtime' => 0
        ];
        if($csId)
        {
            $courseSubject = CourseSubject::find($csId)->getRaw();
            $courseSubject['cstime'] = date('Y-m-d', $courseSubject['cstime']);
            $prices = CoursePrice::findByCsId($csId);
            $lessonCount = intval(Course::getQuery()
                ->where('coursecsid', $csId)
                ->where('coursemodule', '!=', 'dir')
                ->count());
            if($user)
            {
                $member = CourseMember::findByPassportAndSubjectId($user->userpassport, $csId);
                if($member->cmId && ($member->cmEndTime >= TIME))
                {
                    $my = [
                        'opened' => 1,
                        'endtime' => $member->cmEndTime
                    ];
                }
            }
        }
        else $courseSubject = [];
        return [
            'tpl' => 'Subject',
            'data' => [
                'subject' => $courseSubject,
                'pageTitle' => $courseSubject['cstitle'],
                'prices' => $prices,
                'lessonCount' => $lessonCount,
                'user' => $user?$user->getRaw():null,
                'my' => $my,
            ],
        ];
    }
}
