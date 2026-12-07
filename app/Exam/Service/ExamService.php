<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\App\Exam\Controller\Master\Paper;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamCategory;
use PHPEMS\App\Exam\Service\Model\ExamMember;
use PHPEMS\App\Exam\Service\Model\ExamPaper;
use PHPEMS\App\Exam\Service\Model\ExamPaperSession;
use PHPEMS\App\Exam\Service\Model\ExamPrice;
use PHPEMS\App\Exam\Service\Model\Favor;
use PHPEMS\App\Exam\Service\Model\History;
use PHPEMS\App\Exam\Service\Model\HistoryDetail;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\Model\QuestionType;
use PHPEMS\App\Exam\Service\Model\Relation;
use PHPEMS\App\Exam\Service\Model\Section;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\App\Member\Service\Model\Member;
use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\DataBase\QueryBuilder;

use PHPEMS\Lib\Utils\Env;

class ExamService
{
    /**
     * 考试前台左侧公共菜单（练习中心、模拟考试、考试记录、习题收藏、试题库等页共用）
     * $active 为当前页 key：homework / mock / history / favorite / bank
     * 没有对应页面的入口为 disabled，模板统一渲染成「即将开放」
     */
    public static function appMenu(string $active = 'homework'): array
    {
        $items = [
            ['key' => 'homework', 'label' => '课后练习', 'icon' => 'edit', 'href' => 'index.php/exam/app/exercise/page', 'disabled' => false],
            ['key' => 'drill', 'label' => '强化训练', 'icon' => 'thumb-up', 'href' => '', 'disabled' => true],
            ['key' => 'mock', 'label' => '模拟考试', 'icon' => 'time', 'href' => 'index.php/exam/app/mock', 'disabled' => false],
            ['key' => 'history', 'label' => '考试记录', 'icon' => 'calendar', 'href' => 'index.php/exam/app/history', 'disabled' => false],
            ['key' => 'favorite', 'label' => '习题收藏', 'icon' => 'star', 'href' => 'index.php/exam/app/favor/index', 'disabled' => false],
            ['key' => 'wrong', 'label' => '错题重做', 'icon' => 'refresh', 'href' => 'index.php/exam/app/wrong/index', 'disabled' => false],
            ['key' => 'bank', 'label' => '试题库', 'icon' => 'folder', 'href' => 'index.php/exam/app/question', 'disabled' => false],
        ];
        foreach($items as &$item)
        {
            $item['active'] = $item['key'] === $active;
        }
        unset($item);
        return $items;
    }

    /**
     * 正式考试左侧菜单：只保留正式考试与考试记录，避免正式考试期间接触练习/解析入口
     * $active 为当前页 key：exam / history
     */
    public static function formalMenu(string $active = 'exam'): array
    {
        $items = [
            ['key' => 'exam', 'label' => '正式考试', 'icon' => 'edit', 'href' => 'index.php/exam/app/exam', 'disabled' => false],
            ['key' => 'history', 'label' => '考试记录', 'icon' => 'calendar', 'href' => 'index.php/exam/app/history?examType=2', 'disabled' => false],
        ];
        foreach($items as &$item)
        {
            $item['active'] = $item['key'] === $active;
        }
        unset($item);
        return $items;
    }

    public static function getBasicQueryWithMember():QueryBuilder
    {
        $memberTable = ExamMember::getTableName();
        $basicKey = Basic::getPrimaryKey();
        return Basic::getQuery()->join($memberTable, 'embasicid', '=', $basicKey);
    }

    /**
     * 给考场分类逐行附加「本分类及子孙分类下的考场数量」
     * 列表页侧栏与分类接口共用，保证首屏与接口数字一致
     */
    public static function withBasicCount(array $cats): array
    {
        if (empty($cats)) {
            return $cats;
        }
        $tree = ExamCategory::getCategoryTree();
        foreach ($cats as &$row) {
            $ids = ExamCategory::getAllDescendantIds($tree, (int)$row['catid']);
            $ids[] = (int)$row['catid'];
            $row['basiccount'] = intval(Basic::getQuery()->whereIn('basiccatid', $ids)->count());
        }
        unset($row);
        return $cats;
    }

    /**
     * 给考场列表逐行附加最低价格与所属科目名
     * 首屏直出与异步翻页共用，保证两者字段完全一致
     */
    public static function withBasicExtras(array $rows, bool $withQuestionCount = false): array
    {
        if (empty($rows)) {
            return $rows;
        }
        $ids = array_column($rows, 'basicid');
        $priceMap = [];
        foreach (ExamPrice::getQuery()->select(['epbasicid','MIN(epamount) AS minprice'])->whereIn('epbasicid', $ids)->groupBy('epbasicid')->get() as $p) {
            $priceMap[$p['epbasicid']] = intval($p['minprice']);
        }
        $subjectMap = [];
        $subjectIds = array_values(array_unique(array_filter(array_column($rows, 'basicsubjectid'))));
        if ($subjectIds) {
            foreach (Subject::getQuery()->select(['subjectid','subject'])->whereIn('subjectid', $subjectIds)->get() as $s) {
                $subjectMap[$s['subjectid']] = $s['subject'];
            }
        }
        $pointMap = [];
        if ($withQuestionCount) {
            foreach (Basic::getQuery()->select(['basicid','basicpoint'])->whereIn('basicid', $ids)->get() as $b) {
                $pointMap[$b['basicid']] = $b['basicpoint'];
            }
        }
        foreach ($rows as &$item) {
            $item['minprice'] = $priceMap[$item['basicid']] ?? null;
            $item['subject'] = $subjectMap[$item['basicsubjectid']] ?? '';
            if ($withQuestionCount) {
                $item['questioncount'] = self::countBasicQuestions(['basicpoint' => $pointMap[$item['basicid']] ?? '']);
            }
        }
        unset($item);
        return $rows;
    }

    /**
     * 统计考场题库的可作答小题数：普通题每题计 1，题帽按其下子题逐题计数。
     * 不再使用 basicnumber 字段——该字段为后台遗留值，未与题库同步。
     */
    public static function countBasicQuestions(array|object $basic): int
    {
        $raw = is_object($basic) ? ($basic->basicpoint ?? '') : ($basic['basicpoint'] ?? '');
        $json = is_string($raw) ? (json_decode($raw, true) ?: []) : (array)$raw;
        $points = [];
        foreach ($json as $ids) {
            foreach ((array)$ids as $id) {
                $id = intval($id);
                if ($id > 0) $points[$id] = $id;
            }
        }
        if (!$points) {
            return 0;
        }
        $rows = self::getQuestionQueryWithRelation()
            ->select(['DISTINCT questionid', 'questionisparent'])
            ->whereIn('qkpointid', array_values($points))
            ->where('questionparent', 0)
            ->get();
        $number = 0;
        $parentIds = [];
        foreach ($rows as $row) {
            if (intval($row['questionisparent']) === 1) {
                $parentIds[] = intval($row['questionid']);
            } else {
                $number++;
            }
        }
        if ($parentIds) {
            $children = Question::getQuery()
                ->select(['DISTINCT questionid'])
                ->whereIn('questionparent', $parentIds)
                ->get();
            $number += count($children);
        }
        return $number;
    }

    public static function importBasicMember(array $data,int $basicId):void
    {
        $formatMember = [];
        foreach($data as $key => $item)
        {
            if($key)
            {
                if($item[0])
                {
                    $member = Member::findByPassport($item[0]);
                    if(!$member->mId)throw new \Exception('第'.($key + 1).'行出错，通行证号：'.$item[0].'不存在');
                }
                elseif($item[1])
                {
                    $user = User::findByUserName($item[1]);
                    if(!$user->userPassport)throw new \Exception('第'.($key + 1).'行出错，用户名：'.$item[1].'不存在');
                    $member = Member::findByPassport($user->userPassport);
                    if(!$member->mId)throw new \Exception('第'.($key + 1).'行出错，用户名：'.$item[1].'没有通行证ID');
                }
                else throw new \Exception('第'.($key + 1).'行出错，没有设置通行证或者用户名');
                $endTime = strtotime($item[2]);
                if($endTime < TIME)throw new \Exception('第'.($key + 1).'行出错，时间格式错误');
                $formatMember[] = [
                    'line' => $key + 1,
                    'passport' => $member->mPassport,
                    'endtime' => $endTime
                ];
            }
        }
        Basic::getDB()->transaction(function() use ($formatMember,$basicId){
            foreach($formatMember as $member)
            {
                $model = ExamMember::findByPassportAndSubjectId($member['passport'],$basicId);
                if(!$model->emId)
                {
                    $model = ExamMember::fillWithInit([
                        'embasicid' => $basicId,
                        'emendtime' => $member['endtime'],
                        'emstarttime' => TIME,
                        'empassport' => $member['passport'],
                    ]);
                    $model->toValidate();
                    if(!$model->save()){
                        throw new \Exception('第'.$member['line'].'行出错，该用户无法添加');
                    }
                }
                else
                {
                    if($model->emendtime != $member['endtime'])
                    {
                        $model->emendtime = $member['endtime'];
                        if(!$model->save()) {
                            throw new \Exception('第'.$member['line'].'行出错，该用户无法修改');
                        }
                    }
                }
            }
        });
    }

    public static function getExamHistoryQueryWithDetail():QueryBuilder
    {
        $detailTable = HistoryDetail::getTableName();
        $detailKey = HistoryDetail::getPrimaryKey();
        return History::getQuery()->join($detailTable, 'ehid', '=', $detailKey);
    }

    public static function getFavorQueryWithQuestion():QueryBuilder
    {
        $questionTable = Question::getTableName();
        $questionKey = Question::getPrimaryKey();
        return Favor::getQuery()->join($questionTable, 'favorquestionid', '=', $questionKey);
    }

    public static function getSubjectPaperNumber(int $subjectId):int
    {
        return ExamPaper::getQuery()->where('examsubject', '=', $subjectId)->count('1');
    }

    public static function getPaperQueryWithSubject():QueryBuilder
    {
        $subjectTable = Subject::getTableName();
        $subjectKey = Subject::getPrimaryKey();
        return ExamPaper::getQuery()->join($subjectTable, 'examsubject', '=', $subjectKey)->orderBy('examid', 'DESC');
    }

    public static function getSubjectPointIds(int $subjectId):array
    {
        $points = self::getPointQueryWithSection()->select(['pointid'])->where('sectionsubjectid', '=', $subjectId)->get();
        $ids = [];
        foreach ($points as $point) {
            $ids[] = $point['pointid'];
        }
        return $ids;
    }

    public static function getPointQueryWithSection():QueryBuilder
    {
        $sectionTable = Section::getTableName();
        $sectionKey = Section::getPrimaryKey();
        return Point::getQuery()->join($sectionTable, 'pointsectionid', '=', $sectionKey);
    }

    public static function getSubjectQuestionNumber(int $subjectId):int
    {
        $numbers = self::getPointQueryWithSection()->select(['pointnumber'])->where('sectionsubjectid', '=', $subjectId)->get();
        $questionNumber = 0;
        foreach ($numbers as $number) {
            $number = json_decode($number['pointnumber'],true)??[];
            $number = array_values($number);
            $questionNumber += array_sum($number);
        }
        return $questionNumber;
    }

    public static function setQuestionRelation(array $points = [], int $questionId = 0):bool
    {
        $relations = Relation::getQuery()->select(['qkid','qkpointid'])->where('qkquestionid', '=', $questionId)->get();
        $relationPoints = [];
        foreach ($relations as $relation) {
            $relationPoints[] = $relation['qkpointid'];
        }
        $points = array_values(array_diff($points, $relationPoints));
        try{
            Relation::getDB()->transaction(function() use($points, $questionId) {
                foreach ($points as $point) {
                    $item = [
                        'qkpointid' => $point,
                        'qkquestionid' => $questionId,
                        'qkstatus' => 1
                    ];
                    Relation::getQuery()->insert($item);
                }
            });
        }catch (\Exception $e){
            error(['error' => $e->getMessage()]);
        }
        return true;
    }

    public static function formatQuestion(array $data, array $raw = []):array
    {
        if(empty($raw))
        {
            if($data['questionselect'])
            {
                $selector = explode("\n",trim($data['questionselect']));
                $data['questionselectnumber'] = count($selector);
                $data['questionhtml'] = json_encode($selector,JSON_UNESCAPED_UNICODE);
            }
        }
        elseif($data['questionselect']??false)
        {
            if($data['questionselect'] !== $raw['questionselect'] || empty($raw['questionhtml']) || $data['questiontype'] !== $raw['questiontype'])
            {
                $selector = explode("\n",trim($data['questionselect']));
                $data['questionselectnumber'] = count($selector);
                $data['questionhtml'] = json_encode($selector,JSON_UNESCAPED_UNICODE);
            }
            else
            {
                $data['questionselectnumber'] = null;
                $data['questionhtml'] = null;
            }
        }
        if(is_array($data['questionanswer']))
        {
            sort($data['questionanswer']);
            $data['questionanswer'] = implode('',$data['questionanswer']);
        }
        return $data;
    }

    public static function getExamHistoryWithDetailById(int $ehId):array
    {
        $data = History::find($ehId)->getRaw();
        if($data) {
            $data['ehstarttime'] = RenderService::dateText(intval($data['ehstarttime']), 'Y-m-d H:i:s', '');
            $data['ehendtime'] = RenderService::dateText(intval($data['ehendtime']), 'Y-m-d H:i:s', '');
            $data['ehdecidetime'] = RenderService::dateText(intval($data['ehdecidetime']), 'Y-m-d H:i:s', '');
            $detail = HistoryDetail::findByEhid($ehId)->getRaw();
            $detail['ehdscores'] = json_decode($detail['ehdscores'], true);
            $detail['ehdsetting'] = json_decode($detail['ehdsetting'], true);
            $detail['ehdquestion'] = json_decode($detail['ehdquestion'], true);
            $detail['ehdanswer'] = json_decode($detail['ehdanswer'], true);
            $detail['ehdtimes'] = json_decode($detail['ehdtimes'], true);
            $data = [...$data, ...$detail];
        }
        return empty($data)?error(['error' => '不存在的记录']):$data;
    }

    static public function refreshPointCache(int $pointId):bool
    {
        $point = Point::find($pointId);
        $data = self::getQuestionQueryWithRelation()->select(['questionid','questiontype','questionchildnumber','questionlevel'])
            ->where('qkpointid',$pointId)
            ->where('questionparent',0)
            ->get();
        $number = [];
        $ids = [];
        foreach ($data as $item) {
            if(!isset($number[$item['questiontype']]))$number[$item['questiontype']] = 0;
            $number[$item['questiontype']] += $item['questionchildnumber'];
            $ids[$item['questiontype']][$item['questionlevel']][] = $item['questionid'];
        }
        $point->pointnumber = json_encode($number,JSON_UNESCAPED_UNICODE);
        $point->pointquestions = json_encode($ids,JSON_UNESCAPED_UNICODE);
        return (bool)$point->save();
    }

    public static function getQuestionQueryWithRelation():QueryBuilder
    {
        $questionTable = Question::getTableName();
        $questionKey = Question::getPrimaryKey();
        return Relation::getQuery()->join($questionTable, 'qkquestionid', '=', $questionKey);
    }

    static public function drawSelfPaper(ExamPaper $paper, array $pointRange = []):array
    {
        $data = [];
        $questionIds = array_column($paper->examQuestions,'questions');
        $rowIds = array_column($paper->examQuestions,'rowsquestions');
        $questionIds = array_merge(...$questionIds);
        $rowIds = array_merge(...$rowIds);
        $totalIds = array_merge($questionIds,$rowIds);
        $relations = Relation::getQuery()->select(['qkquestionid','qkpointid'])
            ->whereIn('qkquestionid',$totalIds)
            ->whereIn('qkpointid',$pointRange)
            ->get();
        $questionRelations = [];
        foreach($relations as $relation)
        {
            $questionRelations[$relation['qkquestionid']][] = $relation['qkpointid'];
        }
        $questions = Question::getQuery()->select(['questionid','questiontype','question','questionhtml','questionlevel','questionisparent','questionanswer','questionselecttype'])
            ->whereIn('questionid',array_merge($questionIds,$rowIds))
            ->where('questionparent',0)
            ->get();
        $children = Question::getQuery()->select(['questionid','questiontype','question','questionhtml','questionlevel','questionparent','questionanswer','questionselecttype'])
            ->whereIn('questionparent',$rowIds)
            ->orderBy('questionparent','ASC')
            ->orderBy('questionsequence','ASC')
            ->get();
        $tmpChildren = [];
        foreach($children as $child)
        {
            $child['questionhtml'] = json_decode($child['questionhtml'],true);
            $tmpChildren[$child['questionparent']][] = $child;
        }
        foreach($questions as $question)
        {
            $question['points'] = $questionRelations[$question['questionid']]??[];
            if($question['questionisparent'])
            {
                $question['children'] = $tmpChildren[$question['questionid']]??null;
                $data[$question['questiontype']]['rowsQuestions'][] = $question;
            }
            else
            {
                $question['questionhtml'] = json_decode($question['questionhtml'],true);
                $data[$question['questiontype']]['questions'][] = $question;
            }
        }
        return $data;
    }

    static public function drawPaper(ExamPaper $paper, array $pointRange):array
    {
        if($paper->examScaleModel)return self::drawScalePaper($paper);
        $points = Point::getQuery()->select(['pointid','pointquestions'])
            ->whereIn('pointid',$pointRange)
            ->get();
        array_walk($points,function(&$item){
            $item['pointquestions'] = json_decode($item['pointquestions'],true);
        });
        $ids = [];
        foreach($points as $point){
            foreach($point['pointquestions'] as $key => $questions){
                foreach($questions as $level => $question){
                    if(!isset($ids[$key][$level]))$ids[$key][$level] = [];
                    $ids[$key][$level] = [...$ids[$key][$level],...$question];
                }
            }
        }
        $questions = [];
        $existsIds = [];
        foreach($paper->examSetting['questionTypes'] as $key => $questionType){
            if($questionType['number'])
            {
                $questions[$key] = [
                    'questions' => [],
                    'rowsQuestions' => [],
                ];
                $numbers = [1 => $questionType['easyNumber'],$questionType['middleNumber'],$questionType['hardNumber']];
                foreach($numbers as $level => $number)
                {
                    if($number < 1)continue;
                    $ids[$key][$level] = array_diff($ids[$key][$level]??[],$existsIds);
                    if(count($ids[$key][$level]) <= $number)
                    {
                        $tmpIds = $ids[$key][$level];
                    }
                    else
                    {
                        $tmpIds = array_rand($ids[$key][$level],$number);
                        if(!is_array($tmpIds))$tmpIds = [$tmpIds];
                        $tmpIds = array_intersect_key($ids[$key][$level], array_flip($tmpIds));
                    }

                    $relations = Relation::getQuery()->select(['qkquestionid','qkpointid'])
                        ->whereIn('qkquestionid',$tmpIds)
                        ->whereIn('qkpointid',$pointRange)
                        ->get();
                    $questionRelations = [];
                    foreach($relations as $relation)
                    {
                        $questionRelations[$relation['qkquestionid']][] = $relation['qkpointid'];
                    }
                    $tmpQuestions = Question::getQuery()->select(['questionid','questiontype','question','questionhtml','questionisparent','questionanswer','questionselecttype'])
                        ->whereIn('questionid',$tmpIds)
                        ->get();
                    $levelNumber = 0;
                    foreach($tmpQuestions as $question){
                        $question['points'] = $questionRelations[$question['questionid']]??[];
                        if($question['questionisparent'])
                        {
                            $existsIds[] = $question['questionid'];
                            $children = Question::getQuery()->select(['questionid','questiontype','question','questionhtml','questionlevel','questionparent','questionanswer','questionselecttype'])
                                ->where('questionparent',$question['questionid'])
                                ->orderBy('questionsequence','ASC')
                                ->get();
                            if(($levelNumber + count($children)) < $number)
                            {
                                array_walk($children,function(&$item){
                                    $item['questionhtml'] = json_decode($item['questionhtml'],true);
                                });
                                $question['children'] = $children;
                                $levelNumber += count($children);
                            }
                            else
                            {
                                $question['children'] = [];
                                foreach($children as $child){
                                    $child['questionhtml'] = json_decode($child['questionhtml'],true);
                                    $question['children'][] = $child;
                                    $levelNumber++;
                                    if($levelNumber == $number)break;
                                }
                            }
                            $questions[$key]['rowsQuestions'][] = $question;
                            if($levelNumber == $number)break;
                        }
                        else
                        {
                            $question['questionhtml'] = json_decode($question['questionhtml'],true);
                            $questions[$key]['questions'][] = $question;
                            $existsIds[] = $question['questionid'];
                            $levelNumber++;
                            if($levelNumber == $number)break;
                        }
                    }
                }
            }
        }
        return $questions;
    }

    static private function drawScalePaper(ExamPaper $paper):array
    {
        $questions = [];
        $existsIds = [];
        $points = [];
        foreach($paper->examSetting['questionTypes'] as $key => $questionType){
            if($questionType['number'])
            {
                $questions[$key] = [
                    'questions' => [],
                    'rowsQuestions' => [],
                ];
                if(isset($paper->examSetting['examScale'][$key]) && $paper->examSetting['examScale'][$key])
                {
                    $scales = explode("\n",$paper->examSetting['examScale'][$key]);
                    $scales = array_filter($scales,function($item){
                        return trim($item);
                    });
                    array_walk($scales,function(&$item){
                        $item = explode(":",$item);
                    });
                    foreach($scales as $scale)
                    {
                        $pointIds = explode(",",$scale[0]);
                        $ids = [];
                        foreach($pointIds as $pointId)
                        {
                            if(!isset($points[$pointId]))
                            {
                                $points[$pointId] = Point::find($pointId)->getRaw();
                                $points[$pointId]['pointquestions'] = json_decode($points[$pointId]['pointquestions'],true);
                            }
                            $point = $points[$pointId];
                            if(!empty($point['pointquestions'][$key]))
                            {
                                foreach($point['pointquestions'][$key] as $level => $question){
                                    if(!isset($ids[$level]))$ids[$level] = [];
                                    $ids[$level] = [...$ids[$level],...$question];
                                }
                            }
                        }
                        $numbers = explode(",",$scale[2]);
                        foreach($numbers as $sub => $number)
                        {
                            if($number < 1)continue;
                            $level = $sub + 1;
                            if(isset($ids[$level]))
                            {
                                $ids[$level] = array_diff($ids[$level],$existsIds);
                                if(count($ids[$level]) <= $number)
                                {
                                    $tmpIds = $ids[$level];
                                }
                                else
                                {
                                    $tmpIds = array_rand($ids[$level],$number);
                                    if(!is_array($tmpIds))$tmpIds = [$tmpIds];
                                }
                                $tmpIds = array_intersect_key($ids[$level], array_flip($tmpIds));
                                $relations = Relation::getQuery()->select(['qkquestionid','qkpointid'])
                                    ->whereIn('qkquestionid',$tmpIds)
                                    ->get();
                                $questionRelations = [];
                                foreach($relations as $relation)
                                {
                                    $questionRelations[$relation['qkquestionid']][] = $relation['qkpointid'];
                                }
                                $tmpQuestions = Question::getQuery()->select(['questionid','questiontype','question','questionhtml','questionisparent','questionanswer','questionselecttype'])
                                    ->whereIn('questionid',$tmpIds)
                                    ->get();
                                $levelNumber = 0;
                                foreach($tmpQuestions as $question){
                                    $question['points'] = $questionRelations[$question['questionid']]??[];
                                    if($question['questionisparent'])
                                    {
                                        $existsIds[] = $question['questionid'];
                                        $children = Question::getQuery()->select(['questionid','questiontype','question','questionhtml','questionlevel','questionparent','questionanswer','questionselecttype'])
                                            ->where('questionparent',$question['questionid'])
                                            ->orderBy('questionsequence','ASC')
                                            ->get();
                                        if(($levelNumber + count($children)) < $number)
                                        {
                                            array_walk($children,function(&$item){
                                                $item['questionhtml'] = json_decode($item['questionhtml'],true);
                                            });
                                            $question['children'] = $children;
                                        }
                                        else
                                        {
                                            $question['children'] = [];
                                            foreach($children as $child){
                                                $child['questionhtml'] = json_decode($child['questionhtml'],true);
                                                $question['children'][] = $child;
                                                $levelNumber++;
                                                if($levelNumber == $number)break;
                                            }
                                        }
                                        $questions[$key]['rowsQuestions'][] = $question;
                                    }
                                    else
                                    {
                                        $question['questionhtml'] = json_decode($question['questionhtml'],true);
                                        $questions[$key]['questions'][] = $question;
                                        $existsIds[] = $question['questionid'];
                                        $levelNumber++;
                                        if($levelNumber == $number)break;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        return $questions;
    }

    public static function finishExamSession(ExamPaperSession $examSession):int
    {
        $userAnswers = $examSession->examSessionUserAnswer;
        array_walk($userAnswers,function(&$item){
            if(is_array($item))$item = implode('',$item);
        });
        $questionScore = $examSession->examSessionSetting['questionScore'];
        $defaultScore = [];
        foreach($examSession->examSessionSetting['questionTypes'] as $key => $questionType){
            $defaultScore[$key] = $questionType['score'];
        }
        $questionTypes = QuestionType::getAll();
        $questionTypes = array_column($questionTypes,null,'questid');

        $scores = [];
        $hasSubjective = 0;
        foreach($examSession->examSessionQuestion as $key => $sessionQuestions)
        {
            if($sessionQuestions['questions']??false || $sessionQuestions['rowsQuestions']??false)
            {
                if(!$questionTypes[$key]['questsort'])
                {
                    if(!empty($sessionQuestions['questions']) && is_array($sessionQuestions['questions']))
                    {
                        foreach($sessionQuestions['questions'] as $question)
                        {
                            if(!isset($questionScore[$question['questionid']]))
                            {
                                $questionScore[$question['questionid']] = $defaultScore[$key];
                            }
                            if($userAnswers[$question['questionid']]??false)
                            {
                                if($question['questionanswer'] == $userAnswers[$question['questionid']])
                                {
                                    $scores[$question['questionid']] = $questionScore[$question['questionid']];
                                }
                                else
                                {
                                    if($questionTypes[$key]['questchoice'] == 3)
                                    {
                                        $answerLength = strlen($question['questionanswer']);
                                        $tmp = explode('',$userAnswers[$question['questionid']]??[]);
                                        $rightLength = 0;
                                        foreach($tmp as $answer)
                                        {
                                            if(str_contains($answer,$question['questionanswer']))
                                            {
                                                $rightLength ++ ;
                                            }
                                            else
                                            {
                                                $rightLength = 0;
                                                break;
                                            }
                                        }
                                        $scores[$question['questionid']] = round($questionScore[$question['questionid']] * $rightLength / $answerLength,2);
                                    }
                                    else $scores[$question['questionid']] = 0;
                                }
                            }
                            else
                            {
                                $scores[$question['questionid']] = 0;
                            }
                        }
                    }
                }
                else
                {
                    $hasSubjective = 1;
                    foreach($sessionQuestions['questions'] as $question) {
                        if (!isset($questionScore[$question['questionid']])) {
                            $questionScore[$question['questionid']] = $defaultScore[$key];
                        }
                    }
                }
                if(!empty($sessionQuestions['rowsQuestions']) && is_array($sessionQuestions['rowsQuestions']) )
                {
                    $tmp = $sessionQuestions['rowsQuestions'];
                    foreach($tmp as $rows)
                    {
                        foreach($rows['children'] as $question)
                        {
                            if(!isset($questionScore[$question['questionid']]))
                            {
                                $questionScore[$question['questionid']] = $defaultScore[$key];
                            }
                            if(!$questionTypes[$question['questiontype']]['questsort'])
                            {
                                if($userAnswers[$question['questionid']]??false)
                                {
                                    if($question['questionanswer'] == $userAnswers[$question['questionid']])
                                    {
                                        $scores[$question['questionid']] = $questionScore[$question['questionid']];
                                    }
                                    else
                                    {
                                        if($questionTypes[$question['questiontype']]['questchoice'] == 3)
                                        {
                                            $answerLength = strlen($question['questionanswer']);
                                            $tmp = explode('',$userAnswers[$question['questionid']]??[]);
                                            $rightLength = 0;
                                            foreach($tmp as $answer)
                                            {
                                                if(str_contains($answer,$question['questionanswer']))
                                                {
                                                    $rightLength ++ ;
                                                }
                                                else
                                                {
                                                    $rightLength = 0;
                                                    break;
                                                }
                                            }
                                            $scores[$question['questionid']] = round($questionScore[$question['questionid']] * $rightLength / $answerLength,2);
                                        }
                                        else $scores[$question['questionid']] = 0;
                                    }
                                }
                                else
                                {
                                    $scores[$question['questionid']] = 0;
                                }
                            }
                            else $hasSubjective = 1;
                        }
                    }
                }
            }
        }
        $score = round(array_sum($scores),2);
        $historyData = [
            'ehplanid' => $examSession->examSessionPlanId,
            'ehpaperid' => $examSession->examSessionPaperid,
            'ehexam' => $examSession->examSession,
            'ehtype' => $examSession->examSessionType,
            'ehbasicid' => $examSession->examSessionBasicId,
            'ehtime' => TIME - $examSession->examSessionStartTime,
            'ehscore' => $score,
            'ehpassport' => $examSession->examSessionPassport,
            'ehstarttime' => $examSession->examSessionStartTime,
            'ehendtime' => TIME,
            'ehstatus' => $hasSubjective?0:1,
            'ehneedresit' => 0,
            'ehispass' => $score >= $examSession->examSessionSetting['passMark']?1:0,
            'ehstats' => "",
            'ehstartip' => $examSession->examSessionIp,
            'ehendip' => Env::getClientIp(),
            'ehstartclient' => $examSession->examSessionClient,
            'ehendclient' => Env::getClientEnv()
        ];
        $history = History::fillWithInit($historyData);
        $examSession->examSessionSetting = [...$examSession->examSessionSetting,'questionScore' => $questionScore];
        $detailData = [
            'ehdscores' => json_encode($scores,JSON_UNESCAPED_UNICODE),
            'ehdsetting' => json_encode($examSession->examSessionSetting,JSON_UNESCAPED_UNICODE),
            'ehdquestion' => json_encode($examSession->examSessionQuestion,JSON_UNESCAPED_UNICODE),
            'ehdanswer' => json_encode($userAnswers,JSON_UNESCAPED_UNICODE),
            'ehdfacelist' => json_encode($examSession->examSessionFaceList,true),
            'ehdtimes' => json_encode([],JSON_UNESCAPED_UNICODE)
        ];
        $detail = HistoryDetail::fillWithInit($detailData);
        return History::getDB()->transaction(function () use ($history,$detail,$examSession) {
            $history->toValidate();
            $history->save();
            $ehId = $history->ehid;
            $detail->ehdEhId = $ehId;
            $detail->toValidate();
            $detail->save();
            $examSession->delete();
            return $ehId;
        });
    }

    static public function cacheExamHistoryDetail(History $history):History
    {
        $detail = HistoryDetail::findByEhId($history->ehid);
        if($detail->ehdid)
        {
            $detail->ehdscores = json_decode($detail->ehdscores,true);
            $detail->ehdsetting = json_decode($detail->ehdsetting,true);
            $detail->ehdquestion = json_decode($detail->ehdquestion,true);
            $detail->ehdanswer = json_decode($detail->ehdanswer,true);
            $ehstats = StatsService::buildHistoryStats(
                $detail->ehdquestion,
                $detail->ehdsetting,
                $detail->ehdscores,
                (bool)$history->ehstatus
            );
            $history->ehstats = json_encode($ehstats, JSON_UNESCAPED_UNICODE);
            if($history->ehstatus)$history->save();
        }
        return $history;
    }

    /**
     * 批量导入章节与知识点
     *
     * children 兼容两种写法：
     * - ["知识点一", "知识点二"]（导入模板要求）
     * - [{"pointid":1,"point":"知识点一"}]（导出文件原样回灌，只取 point 名称，pointid 忽略）
     *
     * @return array{sections:int,points:int,pointIds:array<int>}
     */
    public static function importSectionWithPoint(array $data, int $subjectId):array
    {
        $sections = 0;
        $points = 0;
        $pointIds = [];
        // 续排：从该科目现有最大排序往后加，避免导入的章节全为 0 并列
        $last = Section::getQuery()->select(['sectionsequence'])
            ->where('sectionsubjectid', $subjectId)
            ->orderBy('sectionsequence', 'DESC')
            ->first();
        $sequence = (int)($last['sectionsequence'] ?? 0);

        // 整批一个事务：中途失败不留半批数据
        Section::getDB()->transaction(function () use ($data, $subjectId, &$sections, &$points, &$pointIds, &$sequence) {
            foreach ($data as $item)
            {
                if(!is_array($item))continue;
                $sectionName = trim((string)($item['section'] ?? ''));
                if($sectionName === '')continue;
                $sequence += 10;
                $section = Section::fillWithInit([
                    'section' => $sectionName,
                    'sectionsubjectid' => $subjectId,
                    'sectiondescribe' => '',
                    'sectionsequence' => $sequence
                ]);
                if(!$section->save())throw new \Exception('章节保存失败，请重试');
                $sections++;
                $sectionId = $section->sectionId;
                $children = $item['children'] ?? [];
                if(!is_array($children))continue;
                foreach ($children as $child) {
                    $pointName = is_array($child)
                        ? trim((string)($child['point'] ?? ''))
                        : trim((string)$child);
                    if($pointName === '')continue;
                    $model = Point::fillWithInit([
                        'point' => $pointName,
                        'pointdescribe' => '',
                        'pointstatus' => 1,
                        'pointsectionid' => $sectionId,
                        'pointsequence' => 0
                    ]);
                    if(!$model->save())throw new \Exception('知识点保存失败，请重试');
                    $points++;
                    $pointIds[] = (int)$model->pointId;
                }
            }
        });

        return ['sections' => $sections, 'points' => $points, 'pointIds' => $pointIds];
    }

    public static function exportSectionWithPoint(int $subjectId):array
    {
        $sections = Section::getQuery()->select(['sectionid','section'])->where('sectionsubjectid', $subjectId)->get();
        array_walk($sections, function (&$item) {
            $item['children'] = Point::getQuery()->select(['pointid','point'])->where('pointsectionid', $item['sectionid'])->get();
        });
        return $sections;
    }
}