<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\App\Exam\Service\Model\Answer;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\History as HistoryModel;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\Model\QuestionType;
use PHPEMS\App\Exam\Service\Model\Review;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\App\User\Service\Model\User;
use PHPEMS\App\User\Service\Model\UserGroup;
use PHPEMS\Lib\DataBase\QueryBuilder;

/**
 * 考试后台统计中心数据服务。
 *
 * P0 只读取现有练习累计、正式考试快照和复习排期数据，不新增答题事件表。
 * 题目/知识点/题型榜单均按“练习累计”口径计算；正式考试单独走分数趋势。
 */
class ExamStatsService
{
    public const MIN_SAMPLE = 30;

    private static array $typeNames = [];
    private static array $subjectBasicCache = [];

    /**
     * 筛选下拉选项
     */
    public static function filterOptions(): array
    {
        return [
            'basics' => Basic::getQuery()
                ->select(['basicid', 'basic', 'basicsubjectid'])
                ->orderBy('basicid', 'desc')
                ->get(),
            'subjects' => Subject::getQuery()
                ->select(['subjectid', 'subject'])
                ->orderBy('subjectid', 'desc')
                ->get(),
            'types' => QuestionType::getQuery()
                ->select(['questid', 'questype'])
                ->orderBy('questid', 'asc')
                ->get(),
        ];
    }

    /**
     * 统计总览
     */
    public static function overview(array $filter): array
    {
        return [
            'practice' => self::practiceSummary($filter),
            'formal' => self::formalSummary($filter),
            'review' => self::reviewSummary($filter),
            'minSample' => self::MIN_SAMPLE,
        ];
    }

    /**
     * 题目错误榜
     */
    public static function questionStats(array $filter, int $page = 1, int $limit = 20): array
    {
        $query = self::practiceQuery($filter, true);
        if (($filter['keyword'] ?? '') !== '') {
            $query->whereRaw('exam_question.question LIKE ?', ['%' . $filter['keyword'] . '%']);
        }
        $query->select([
            'eanswerquestionid',
            'exam_question.question AS question',
            'exam_question.questiontype AS questiontype',
            'SUM(eanswertimes) AS attempts',
            'SUM(eanswerwrongcount) AS wrong',
            'SUM(eanswerrightcount) AS `right`',
            'COUNT(DISTINCT eansweruserid) AS users',
            'MAX(eanswerlasttime) AS lasttime',
            'COALESCE(SUM(eanswerwrongcount), 0) / NULLIF(SUM(eanswertimes), 0) AS wrongrate',
        ])
            ->groupBy('eanswerquestionid');
        if (empty($filter['includeLow'])) {
            $query->havingRaw('SUM(eanswertimes) >= ?', [self::MIN_SAMPLE]);
        }
        $query->orderByRaw('(SUM(eanswertimes) >= 30) DESC, wrongrate DESC, attempts DESC');

        $result = $query->paginate(max(1, $page), max(1, min(100, $limit)));
        foreach ($result['data'] as &$row) {
            $row['question'] = self::plainText($row['question'] ?? '');
            $row['typeName'] = self::typeName($row['questiontype'] ?? 0);
            $row = self::normalizePracticeRow($row);
        }
        unset($row);
        $result['minSample'] = self::MIN_SAMPLE;
        return $result;
    }

    /**
     * 知识点错误榜
     */
    public static function pointStats(array $filter, int $page = 1, int $limit = 20): array
    {
        $query = self::practiceQuery($filter, true);
        $query->leftJoin(Point::getTableName(), 'exam_answer.eanswerpointid', '=', 'exam_point.pointid');
        if (($filter['keyword'] ?? '') !== '') {
            $query->whereRaw('exam_point.point LIKE ?', ['%' . $filter['keyword'] . '%']);
        }
        $query->select([
            'eanswerpointid',
            'exam_point.point AS point',
            'SUM(eanswertimes) AS attempts',
            'SUM(eanswerwrongcount) AS wrong',
            'SUM(eanswerrightcount) AS `right`',
            'COUNT(DISTINCT eansweruserid) AS users',
            'COUNT(DISTINCT eanswerquestionid) AS questions',
            'MAX(eanswerlasttime) AS lasttime',
            'COALESCE(SUM(eanswerwrongcount), 0) / NULLIF(SUM(eanswertimes), 0) AS wrongrate',
        ])
            ->groupBy('eanswerpointid');
        if (empty($filter['includeLow'])) {
            $query->havingRaw('SUM(eanswertimes) >= ?', [self::MIN_SAMPLE]);
        }
        $query->orderByRaw('(SUM(eanswertimes) >= 30) DESC, wrongrate DESC, attempts DESC');

        $result = $query->paginate(max(1, $page), max(1, min(100, $limit)));
        foreach ($result['data'] as &$row) {
            $row['point'] = (string)($row['point'] ?? ('知识点 #' . intval($row['eanswerpointid'] ?? 0)));
            $row = self::normalizePracticeRow($row);
        }
        unset($row);
        $result['minSample'] = self::MIN_SAMPLE;
        return $result;
    }

    /**
     * 题型分析
     */
    public static function typeStats(array $filter, int $page = 1, int $limit = 20): array
    {
        $query = self::practiceQuery($filter, true);
        $query->select([
            'exam_question.questiontype AS questiontype',
            'SUM(eanswertimes) AS attempts',
            'SUM(eanswerwrongcount) AS wrong',
            'SUM(eanswerrightcount) AS `right`',
            'COUNT(DISTINCT eansweruserid) AS users',
            'COUNT(DISTINCT eanswerquestionid) AS questions',
            'MAX(eanswerlasttime) AS lasttime',
            'COALESCE(SUM(eanswerwrongcount), 0) / NULLIF(SUM(eanswertimes), 0) AS wrongrate',
        ])
            ->groupBy('exam_question.questiontype');
        if (empty($filter['includeLow'])) {
            $query->havingRaw('SUM(eanswertimes) >= ?', [self::MIN_SAMPLE]);
        }
        $query->orderByRaw('(SUM(eanswertimes) >= 30) DESC, wrongrate DESC, attempts DESC');

        $result = $query->paginate(max(1, $page), max(1, min(100, $limit)));
        foreach ($result['data'] as &$row) {
            $row['typeName'] = self::typeName($row['questiontype'] ?? 0);
            $row = self::normalizePracticeRow($row);
        }
        unset($row);
        $result['minSample'] = self::MIN_SAMPLE;
        return $result;
    }

    /**
     * 用户画像列表
     */
    public static function userStats(array $filter, int $page = 1, int $limit = 20): array
    {
        $query = self::practiceQuery($filter, true);
        $query->select([
            'eansweruserid',
            'SUM(eanswertimes) AS attempts',
            'SUM(eanswerwrongcount) AS wrong',
            'SUM(eanswerrightcount) AS `right`',
            'COUNT(DISTINCT eanswerquestionid) AS questions',
            'MAX(eanswerlasttime) AS lasttime',
            'COALESCE(SUM(eanswerrightcount), 0) / NULLIF(SUM(eanswertimes), 0) AS accuracy',
        ])
            ->groupBy('eansweruserid');
        if (empty($filter['includeLow'])) {
            $query->havingRaw('SUM(eanswertimes) >= ?', [self::MIN_SAMPLE]);
        }
        $query->orderByRaw('(SUM(eanswertimes) >= 30) DESC, accuracy ASC, attempts DESC');

        $result = $query->paginate(max(1, $page), max(1, min(100, $limit)));
        $userIds = array_values(array_unique(array_map(function ($row) {
            return intval($row['eansweruserid'] ?? 0);
        }, $result['data'])));
        $users = self::userMap($userIds);

        foreach ($result['data'] as &$row) {
            $userId = intval($row['eansweruserid'] ?? 0);
            $user = $users[$userId] ?? [];
            $row['userId'] = $userId;
            $row['username'] = (string)($user['displayName'] ?? ('用户 #' . $userId));
            $row['groupName'] = (string)($user['groupName'] ?? '');
            $row['accuracy'] = self::rate($row['right'] ?? 0, $row['attempts'] ?? 0);
            $row['attempts'] = intval($row['attempts'] ?? 0);
            $row['wrong'] = intval($row['wrong'] ?? 0);
            $row['right'] = intval($row['right'] ?? 0);
            $row['questions'] = intval($row['questions'] ?? 0);
            $row['lasttime'] = intval($row['lasttime'] ?? 0);
        }
        unset($row);
        $result['minSample'] = self::MIN_SAMPLE;
        return $result;
    }

    /**
     * 用户画像详情
     */
    public static function userDetail(int $userId, array $filter): ?array
    {
        if ($userId <= 0) {
            return null;
        }
        $user = User::find($userId);
        if (!$user->userid) {
            return null;
        }

        $personal = $filter;
        $personal['userId'] = $userId;
        unset($personal['typeId'], $personal['pointId']);

        $summary = self::practiceSummary($personal);
        $weakTypes = self::weakTypes($personal);
        $weakPoints = self::weakPoints($personal);

        $groupName = '';
        $group = UserGroup::getQuery()->select(['groupid', 'groupname'])
            ->where('groupid', intval($user->usergroupid ?? 0))
            ->first();
        if ($group) {
            $groupName = (string)($group['groupname'] ?? '');
        }

        $formalFilter = [
            'basicId' => intval($filter['basicId'] ?? 0),
            'subjectId' => intval($filter['subjectId'] ?? 0),
            'range' => (array)($filter['range'] ?? []),
            'passport' => (string)($user->userpassport ?? ''),
        ];
        $formal = self::formalSummary($formalFilter);
        $formalRecent = self::formalRecent($formalFilter, 5);
        $review = self::reviewSummary([
            'basicId' => intval($filter['basicId'] ?? 0),
            'subjectId' => intval($filter['subjectId'] ?? 0),
            'userId' => $userId,
        ]);

        return [
            'user' => [
                'userId' => intval($user->userid),
                'username' => (string)($user->username ?? ''),
                'displayName' => (string)(($user->usertruename ?? '') ?: ($user->username ?? '')),
                'groupName' => $groupName,
                'regtime' => intval($user->userregtime ?? 0),
                'lasttime' => intval($user->userlogtime ?? 0),
                'status' => intval($user->userstatus ?? 0),
            ],
            'summary' => $summary,
            'formal' => $formal,
            'review' => $review,
            'weakTypes' => $weakTypes,
            'weakPoints' => $weakPoints,
            'formalRecent' => $formalRecent,
            'minSample' => self::MIN_SAMPLE,
        ];
    }

    /**
     * 正式考试分数趋势
     */
    public static function trend(array $filter): array
    {
        $query = self::historyQuery($filter);
        $query->select(['ehid', 'ehexam', 'ehscore', 'ehstarttime', 'ehispass', 'ehpassport', 'ehbasicid'])
            ->orderBy('ehstarttime', 'desc')
            ->limit(1000);
        $rows = $query->get();

        $trendMap = [];
        $recent = [];
        foreach ($rows as $row) {
            $time = intval($row['ehstarttime'] ?? 0);
            if ($time <= 0) {
                continue;
            }
            $date = date('Y-m-d', $time);
            if (!isset($trendMap[$date])) {
                $trendMap[$date] = ['date' => $date, 'count' => 0, 'score' => 0, 'pass' => 0];
            }
            $trendMap[$date]['count']++;
            $trendMap[$date]['score'] += floatval($row['ehscore'] ?? 0);
            $trendMap[$date]['pass'] += intval($row['ehispass'] ?? 0);

            if (count($recent) < 20) {
                $recent[] = [
                    'ehid' => intval($row['ehid'] ?? 0),
                    'exam' => (string)($row['ehexam'] ?? ''),
                    'score' => floatval($row['ehscore'] ?? 0),
                    'time' => $time,
                    'isPass' => intval($row['ehispass'] ?? 0),
                    'passport' => (string)($row['ehpassport'] ?? ''),
                ];
            }
        }

        $trend = [];
        foreach ($trendMap as $item) {
            $trend[] = [
                'date' => $item['date'],
                'count' => $item['count'],
                'avgScore' => $item['count'] > 0 ? round($item['score'] / $item['count'], 1) : 0,
                'passRate' => $item['count'] > 0 ? round($item['pass'] / $item['count'] * 100, 1) : 0,
            ];
        }
        usort($trend, function ($a, $b) {
            return strcmp($a['date'], $b['date']);
        });

        return [
            'summary' => self::formalSummary($filter),
            'trend' => $trend,
            'recent' => $recent,
        ];
    }

    /**
     * 复习概览列表
     */
    public static function reviewStats(array $filter, int $page = 1, int $limit = 20): array
    {
        $query = Review::getQuery();
        self::applyReviewBasicScope($query, $filter);
        if (($filter['pointId'] ?? 0) > 0) {
            $query->where('reviewpointid', intval($filter['pointId']));
        }
        if (($filter['userId'] ?? 0) > 0) {
            $query->where('reviewuserid', intval($filter['userId']));
        }
        $query->leftJoin(Point::getTableName(), 'exam_review.reviewpointid', '=', 'exam_point.pointid')
            ->leftJoin(Question::getTableName(), 'exam_review.reviewquestionid', '=', 'exam_question.questionid');
        if (($filter['typeId'] ?? 0) > 0) {
            $query->where('exam_question.questiontype', intval($filter['typeId']));
        }
        if (($filter['keyword'] ?? '') !== '') {
            $query->whereRaw('exam_question.question LIKE ?', ['%' . $filter['keyword'] . '%']);
        }
        $query->select([
            'reviewid',
            'reviewuserid',
            'reviewbasicid',
            'reviewpointid',
            'reviewquestionid',
            'reviewstage',
            'reviewnexttime',
            'reviewstreak',
            'reviewwrongcount',
            'reviewlastresult',
            'reviewlasttime',
            'exam_point.point AS point',
            'exam_question.question AS question',
        ])->orderBy('reviewnexttime', 'asc')->orderBy('reviewid', 'asc');

        $result = $query->paginate(max(1, $page), max(1, min(100, $limit)));
        $userIds = array_values(array_unique(array_map(function ($row) {
            return intval($row['reviewuserid'] ?? 0);
        }, $result['data'])));
        $users = self::userMap($userIds);
        $now = time();
        foreach ($result['data'] as &$row) {
            $userId = intval($row['reviewuserid'] ?? 0);
            $row['userId'] = $userId;
            $row['username'] = (string)($users[$userId]['displayName'] ?? ('用户 #' . $userId));
            $row['question'] = self::plainText($row['question'] ?? '');
            $row['point'] = (string)($row['point'] ?? ('知识点 #' . intval($row['reviewpointid'] ?? 0)));
            $row['stage'] = intval($row['reviewstage'] ?? 0);
            $row['streak'] = intval($row['reviewstreak'] ?? 0);
            $row['wrongcount'] = intval($row['reviewwrongcount'] ?? 0);
            $row['nexttime'] = intval($row['reviewnexttime'] ?? 0);
            $row['lastresult'] = intval($row['reviewlastresult'] ?? 0);
            $row['overdue'] = $row['nexttime'] > 0 && $row['nexttime'] <= $now ? 1 : 0;
        }
        unset($row);
        return $result;
    }

    /**
     * 练习基础统计
     */
    private static function practiceSummary(array $filter): array
    {
        $query = self::practiceQuery($filter, false);
        $row = $query->select([
            'COUNT(*) AS records',
            'COUNT(DISTINCT eansweruserid) AS users',
            'COUNT(DISTINCT eanswerquestionid) AS questions',
            'COALESCE(SUM(eanswertimes), 0) AS attempts',
            'COALESCE(SUM(eanswerwrongcount), 0) AS wrong',
            'COALESCE(SUM(eanswerrightcount), 0) AS `right`',
            'MAX(eanswerlasttime) AS lasttime',
        ])->first() ?? [];

        $attempts = intval($row['attempts'] ?? 0);
        $right = intval($row['right'] ?? 0);
        $wrong = intval($row['wrong'] ?? 0);
        return [
            'records' => intval($row['records'] ?? 0),
            'users' => intval($row['users'] ?? 0),
            'questions' => intval($row['questions'] ?? 0),
            'attempts' => $attempts,
            'right' => $right,
            'wrong' => $wrong,
            'accuracy' => self::rate($right, $attempts),
            'wrongRate' => $attempts > 0 ? round($wrong / $attempts * 100, 1) : 0,
            'lasttime' => intval($row['lasttime'] ?? 0),
        ];
    }

    /**
     * 正式考试聚合
     */
    private static function formalSummary(array $filter): array
    {
        $query = self::historyQuery($filter);
        $row = $query->select([
            'COUNT(*) AS total',
            'AVG(ehscore) AS avgscore',
            'MAX(ehscore) AS maxscore',
            'SUM(ehispass) AS passcount',
        ])->first() ?? [];
        $total = intval($row['total'] ?? 0);
        $pass = intval($row['passcount'] ?? 0);
        return [
            'count' => $total,
            'avgScore' => round(floatval($row['avgscore'] ?? 0), 1),
            'maxScore' => round(floatval($row['maxscore'] ?? 0), 1),
            'passCount' => $pass,
            'passRate' => $total > 0 ? round($pass / $total * 100, 1) : 0,
        ];
    }

    /**
     * 复习聚合
     */
    private static function reviewSummary(array $filter): array
    {
        $query = Review::getQuery();
        self::applyReviewBasicScope($query, $filter);
        if (($filter['userId'] ?? 0) > 0) {
            $query->where('reviewuserid', intval($filter['userId']));
        }
        $rows = $query->select(['reviewuserid', 'reviewnexttime'])->get();
        $now = time();
        $users = [];
        $due = 0;
        foreach ($rows as $row) {
            $users[intval($row['reviewuserid'] ?? 0)] = true;
            $next = intval($row['reviewnexttime'] ?? 0);
            if ($next > 0 && $next <= $now) {
                $due++;
            }
        }
        return [
            'count' => count($rows),
            'users' => count($users),
            'due' => $due,
        ];
    }

    /**
     * 用户薄弱题型（正确率升序）
     */
    private static function weakTypes(array $filter): array
    {
        $query = self::practiceQuery($filter, true);
        $query->select([
            'exam_question.questiontype AS questiontype',
            'SUM(eanswertimes) AS attempts',
            'SUM(eanswerwrongcount) AS wrong',
            'SUM(eanswerrightcount) AS `right`',
            'COALESCE(SUM(eanswerrightcount), 0) / NULLIF(SUM(eanswertimes), 0) AS accuracy',
        ])
            ->groupBy('exam_question.questiontype')
            ->havingRaw('SUM(eanswertimes) > 0')
            ->orderByRaw('accuracy ASC, attempts DESC')
            ->limit(10);
        $rows = $query->get();
        foreach ($rows as &$row) {
            $row['typeName'] = self::typeName($row['questiontype'] ?? 0);
            $row['attempts'] = intval($row['attempts'] ?? 0);
            $row['wrong'] = intval($row['wrong'] ?? 0);
            $row['accuracy'] = self::rate($row['right'] ?? 0, $row['attempts'] ?? 0);
        }
        unset($row);
        return $rows;
    }

    /**
     * 用户薄弱知识点（正确率升序）
     */
    private static function weakPoints(array $filter): array
    {
        $query = self::practiceQuery($filter, true);
        $query->leftJoin(Point::getTableName(), 'exam_answer.eanswerpointid', '=', 'exam_point.pointid');
        $query->select([
            'eanswerpointid',
            'exam_point.point AS point',
            'SUM(eanswertimes) AS attempts',
            'SUM(eanswerwrongcount) AS wrong',
            'SUM(eanswerrightcount) AS `right`',
            'COALESCE(SUM(eanswerrightcount), 0) / NULLIF(SUM(eanswertimes), 0) AS accuracy',
        ])
            ->groupBy('eanswerpointid')
            ->havingRaw('SUM(eanswertimes) > 0')
            ->orderByRaw('accuracy ASC, attempts DESC')
            ->limit(10);
        $rows = $query->get();
        foreach ($rows as &$row) {
            $row['point'] = (string)($row['point'] ?? ('知识点 #' . intval($row['eanswerpointid'] ?? 0)));
            $row['attempts'] = intval($row['attempts'] ?? 0);
            $row['wrong'] = intval($row['wrong'] ?? 0);
            $row['accuracy'] = self::rate($row['right'] ?? 0, $row['attempts'] ?? 0);
        }
        unset($row);
        return $rows;
    }

    /**
     * 用户最近正式考试
     */
    private static function formalRecent(array $filter, int $limit = 5): array
    {
        if (($filter['passport'] ?? '') === '') {
            return [];
        }
        $query = self::historyQuery($filter);
        $rows = $query->select(['ehid', 'ehexam', 'ehscore', 'ehstarttime', 'ehispass'])
            ->orderBy('ehstarttime', 'desc')
            ->limit($limit)
            ->get();
        foreach ($rows as &$row) {
            $row['ehid'] = intval($row['ehid'] ?? 0);
            $row['score'] = floatval($row['ehscore'] ?? 0);
            $row['time'] = intval($row['ehstarttime'] ?? 0);
            $row['isPass'] = intval($row['ehispass'] ?? 0);
            $row['exam'] = (string)($row['ehexam'] ?? '');
        }
        unset($row);
        return $rows;
    }

    /**
     * 练习查询基础条件
     */
    private static function practiceQuery(array $filter, bool $joinQuestion = false): QueryBuilder
    {
        $query = Answer::getQuery();
        if ($joinQuestion) {
            $query->leftJoin(Question::getTableName(), 'exam_answer.eanswerquestionid', '=', 'exam_question.questionid');
        }

        $basicId = intval($filter['basicId'] ?? 0);
        if ($basicId > 0) {
            $query->where('eanswerbasicid', $basicId);
        } else {
            $subjectId = intval($filter['subjectId'] ?? 0);
            if ($subjectId > 0) {
                $query->whereIn('eanswerbasicid', self::basicIdsBySubject($subjectId));
            }
        }

        $userId = intval($filter['userId'] ?? 0);
        if ($userId > 0) {
            $query->where('eansweruserid', $userId);
        }
        $pointId = intval($filter['pointId'] ?? 0);
        if ($pointId > 0) {
            $query->where('eanswerpointid', $pointId);
        }
        $typeId = intval($filter['typeId'] ?? 0);
        if ($typeId > 0 && $joinQuestion) {
            $query->where('exam_question.questiontype', $typeId);
        }
        self::applyPracticeRange($query, $filter);
        return $query;
    }

    /**
     * 练习时间范围
     */
    private static function applyPracticeRange(QueryBuilder $query, array $filter): void
    {
        $range = array_values((array)($filter['range'] ?? []));
        $start = (string)($range[0] ?? '');
        $end = (string)($range[1] ?? '');
        if ($start !== '') {
            $query->where('eanswerlasttime', '>=', strtotime($start . ' 00:00:00'));
        }
        if ($end !== '') {
            $query->where('eanswerlasttime', '<=', strtotime($end . ' 23:59:59'));
        }
    }

    /**
     * 正式考试查询
     */
    private static function historyQuery(array $filter): QueryBuilder
    {
        $query = HistoryModel::getQuery()->where('ehstatus', 1);
        $basicId = intval($filter['basicId'] ?? 0);
        if ($basicId > 0) {
            $query->where('ehbasicid', $basicId);
        } else {
            $subjectId = intval($filter['subjectId'] ?? 0);
            if ($subjectId > 0) {
                $query->whereIn('ehbasicid', self::basicIdsBySubject($subjectId));
            }
        }
        $passport = (string)($filter['passport'] ?? '');
        if ($passport !== '') {
            $query->where('ehpassport', $passport);
        }
        $range = array_values((array)($filter['range'] ?? []));
        $start = (string)($range[0] ?? '');
        $end = (string)($range[1] ?? '');
        if ($start !== '') {
            $query->where('ehstarttime', '>=', strtotime($start . ' 00:00:00'));
        }
        if ($end !== '') {
            $query->where('ehstarttime', '<=', strtotime($end . ' 23:59:59'));
        }
        return $query;
    }

    /**
     * 复习基础范围
     */
    private static function applyReviewBasicScope(QueryBuilder $query, array $filter): void
    {
        $basicId = intval($filter['basicId'] ?? 0);
        if ($basicId > 0) {
            $query->where('reviewbasicid', $basicId);
            return;
        }
        $subjectId = intval($filter['subjectId'] ?? 0);
        if ($subjectId > 0) {
            $query->whereIn('reviewbasicid', self::basicIdsBySubject($subjectId));
        }
    }

    /**
     * 科目下的考场 ID
     */
    private static function basicIdsBySubject(int $subjectId): array
    {
        if (!isset(self::$subjectBasicCache[$subjectId])) {
            $ids = Basic::getQuery()
                ->where('basicsubjectid', $subjectId)
                ->select(['basicid'])
                ->get();
            self::$subjectBasicCache[$subjectId] = array_map(function ($row) {
                return intval($row['basicid'] ?? 0);
            }, $ids);
        }
        return self::$subjectBasicCache[$subjectId];
    }

    /**
     * 用户映射
     */
    private static function userMap(array $userIds): array
    {
        $userIds = array_values(array_filter(array_map('intval', $userIds)));
        if (!$userIds) {
            return [];
        }
        $users = User::getQuery()
            ->whereIn('userid', $userIds)
            ->select(['userid', 'username', 'usertruename', 'usergroupid', 'userregtime', 'userlogtime', 'userstatus'])
            ->get();
        $groupIds = [];
        foreach ($users as $user) {
            $groupIds[] = intval($user['usergroupid'] ?? 0);
        }
        $groups = [];
        if ($groupIds) {
            $groupRows = UserGroup::getQuery()
                ->whereIn('groupid', array_values(array_unique($groupIds)))
                ->select(['groupid', 'groupname'])
                ->get();
            foreach ($groupRows as $group) {
                $groups[intval($group['groupid'] ?? 0)] = (string)($group['groupname'] ?? '');
            }
        }
        $map = [];
        foreach ($users as $user) {
            $id = intval($user['userid'] ?? 0);
            $map[$id] = [
                'userId' => $id,
                'username' => (string)($user['username'] ?? ''),
                'displayName' => (string)(($user['usertruename'] ?? '') ?: ($user['username'] ?? '')),
                'groupName' => (string)($groups[intval($user['usergroupid'] ?? 0)] ?? ''),
                'regtime' => intval($user['userregtime'] ?? 0),
                'lasttime' => intval($user['userlogtime'] ?? 0),
                'status' => intval($user['userstatus'] ?? 0),
            ];
        }
        return $map;
    }

    /**
     * 题型名
     */
    private static function typeName($typeId): string
    {
        $typeId = intval($typeId);
        if (!$typeId) {
            return '未知题型';
        }
        if (!self::$typeNames) {
            $rows = QuestionType::getQuery()->select(['questid', 'questype'])->get();
            foreach ($rows as $row) {
                self::$typeNames[intval($row['questid'] ?? 0)] = (string)($row['questype'] ?? '');
            }
        }
        return (string)(self::$typeNames[$typeId] ?? ('题型 #' . $typeId));
    }

    /**
     * 统一练习行数值
     */
    private static function normalizePracticeRow(array $row): array
    {
        $attempts = intval($row['attempts'] ?? 0);
        $right = intval($row['right'] ?? 0);
        $wrong = intval($row['wrong'] ?? 0);
        $row['attempts'] = $attempts;
        $row['right'] = $right;
        $row['wrong'] = $wrong;
        $row['users'] = intval($row['users'] ?? 0);
        $row['questions'] = intval($row['questions'] ?? 0);
        $row['lasttime'] = intval($row['lasttime'] ?? 0);
        $row['accuracy'] = self::rate($right, $attempts);
        $row['wrongRate'] = $attempts > 0 ? round($wrong / $attempts * 100, 1) : 0;
        unset($row['wrongrate']);
        $row['sampleEnough'] = $attempts >= self::MIN_SAMPLE ? 1 : 0;
        return $row;
    }

    /**
     * 正确率（百分比，保留 1 位）
     */
    private static function rate($right, $attempts): float
    {
        $attempts = intval($attempts);
        if ($attempts <= 0) {
            return 0.0;
        }
        return round(intval($right) / $attempts * 100, 1);
    }

    /**
     * 题干纯文本
     */
    private static function plainText($html): string
    {
        $text = strip_tags((string)$html);
        $text = html_entity_decode($text, ENT_QUOTES | ENT_HTML5, 'UTF-8');
        $text = preg_replace('/\s+/u', ' ', $text);
        return trim((string)$text);
    }
}
