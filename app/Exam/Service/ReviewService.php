<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\Model\Review;
use PHPEMS\App\Exam\Service\Model\ReviewLog;

/**
 * 强化训练复习排期服务。
 *
 * 说明：当前复习只覆盖单选、多选、判断等客观题，主观题不进入队列。
 * 存量错题不回填，只有新的答题记录命中已有排期，或新答错时才建立排期。
 */
class ReviewService
{
    /**
     * 复习间隔（天）。stage 表示连续答对后的阶段，最多到 6。
     */
    private const INTERVALS = [
        1 => 1,
        2 => 2,
        3 => 4,
        4 => 7,
        5 => 15,
        6 => 30,
    ];

    public const MASTERED_STAGE = 5;

    /**
     * 复习队列查询。
     */
    public static function dueQuery(int $userId, int $basicId)
    {
        return Review::getQuery()
            ->select([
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
                'questionid',
                'questiontype',
                'question',
                'questionhtml',
                'questionanswer',
                'questiondescribe',
                'questionparent',
                'questionisparent',
                'questionchildnumber',
                'questionlevel',
            ])
            ->leftJoin(Question::getTableName(), 'reviewquestionid', '=', 'questionid')
            ->where('reviewuserid', $userId)
            ->where('reviewbasicid', $basicId)
            ->where('reviewnexttime', '<=', time())
            ->orderBy('reviewnexttime', 'ASC')
            ->orderBy('reviewid', 'ASC');
    }

    /**
     * 今日复习列表；limit <= 0 表示暂不截断，返回全部到期题。
     */
    public static function dueRows(int $userId, int $basicId, int $limit = 0): array
    {
        $query = self::dueQuery($userId, $basicId);
        if ($limit > 0) {
            return $query->paginate(1, $limit);
        }
        $rows = $query->get();
        return ['page' => 1, 'total' => count($rows), 'limit' => 0, 'data' => $rows];
    }

    public static function dueCount(int $userId, int $basicId): int
    {
        return self::dueQuery($userId, $basicId)->count('reviewid');
    }

    /**
     * 复习记录查询。
     */
    public static function historyQuery(int $userId, int $basicId)
    {
        return ReviewLog::getQuery()
            ->select([
                'reviewlogid',
                'reviewloguserid',
                'reviewlogbasicid',
                'reviewlogpointid',
                'reviewlogquestionid',
                'reviewlogresult',
                'reviewlogstagebefore',
                'reviewlogstageafter',
                'reviewlognexttime',
                'reviewlogtime',
                'questionid',
                'questiontype',
                'question',
                'questionhtml',
                'questionanswer',
                'questiondescribe',
                'questionparent',
                'questionlevel',
            ])
            ->leftJoin(Question::getTableName(), 'reviewlogquestionid', '=', 'questionid')
            ->where('reviewloguserid', $userId)
            ->where('reviewlogbasicid', $basicId)
            ->orderBy('reviewlogtime', 'DESC')
            ->orderBy('reviewlogid', 'DESC');
    }

    public static function historyRows(int $userId, int $basicId, int $page = 1, int $limit = 20): array
    {
        return self::historyQuery($userId, $basicId)->paginate(max(1, $page), $limit);
    }

    /**
     * 记录一次练习或复习作答，并推进排期。
     *
     * 新答对且没有排期：不创建（存量错题不回填）。
     * 新答错且没有排期：创建 stage 0，次日复习。
     * 已有排期：答对 stage + 1；答错归零，次日复习。
     * 连续答对达到 MASTERED_STAGE 后仍保留低频复习。
     */
    public static function recordAnswer(int $userId, int $basicId, int $pointId, int $questionId, bool $correct): void
    {
        if ($userId <= 0 || $basicId <= 0 || $pointId <= 0 || $questionId <= 0) {
            return;
        }

        $now = time();
        $row = Review::getQuery()
            ->where('reviewuserid', $userId)
            ->where('reviewbasicid', $basicId)
            ->where('reviewpointid', $pointId)
            ->where('reviewquestionid', $questionId)
            ->first();

        if (!$row) {
            if (!$correct) {
                Review::getQuery()->insert([
                    'reviewuserid' => $userId,
                    'reviewbasicid' => $basicId,
                    'reviewpointid' => $pointId,
                    'reviewquestionid' => $questionId,
                    'reviewstage' => 0,
                    'reviewnexttime' => $now + 86400,
                    'reviewstreak' => 0,
                    'reviewwrongcount' => 1,
                    'reviewlastresult' => 0,
                    'reviewfirsttime' => $now,
                    'reviewlasttime' => $now,
                    'reviewcreatetime' => $now,
                    'reviewupdatetime' => $now,
                ]);
            }
            return;
        }

        $stageBefore = (int) ($row['reviewstage'] ?? 0);
        $streakBefore = (int) ($row['reviewstreak'] ?? 0);
        $wrongBefore = (int) ($row['reviewwrongcount'] ?? 0);

        if ($correct) {
            $stageAfter = min(6, $stageBefore + 1);
            $streakAfter = $streakBefore + 1;
            $days = self::INTERVALS[$stageAfter] ?? 1;
            $wrongAfter = $wrongBefore;
            $lastResult = 1;
        } else {
            $stageAfter = 0;
            $streakAfter = 0;
            $days = 1;
            $wrongAfter = $wrongBefore + 1;
            $lastResult = 0;
        }

        $nextTime = $now + $days * 86400;

        Review::getQuery()
            ->where('reviewid', $row['reviewid'])
            ->update([
                'reviewstage' => $stageAfter,
                'reviewnexttime' => $nextTime,
                'reviewstreak' => $streakAfter,
                'reviewwrongcount' => $wrongAfter,
                'reviewlastresult' => $lastResult,
                'reviewlasttime' => $now,
                'reviewupdatetime' => $now,
            ]);

        ReviewLog::getQuery()->insert([
            'reviewloguserid' => $userId,
            'reviewlogbasicid' => $basicId,
            'reviewlogpointid' => $pointId,
            'reviewlogquestionid' => $questionId,
            'reviewlogresult' => $lastResult,
            'reviewlogstagebefore' => $stageBefore,
            'reviewlogstageafter' => $stageAfter,
            'reviewlognexttime' => $nextTime,
            'reviewlogtime' => $now,
        ]);
    }

    /**
     * 清空当前考场（可选知识点）的复习排期和复习记录。
     *
     * @return array{reviews:int, logs:int}
     */
    public static function clear(int $userId, int $basicId, int $pointId = 0): array
    {
        $reviewQuery = Review::getQuery()
            ->where('reviewuserid', $userId)
            ->where('reviewbasicid', $basicId);
        $logQuery = ReviewLog::getQuery()
            ->where('reviewloguserid', $userId)
            ->where('reviewlogbasicid', $basicId);

        if ($pointId > 0) {
            $reviewQuery->where('reviewpointid', $pointId);
            $logQuery->where('reviewlogpointid', $pointId);
        }

        $reviews = $reviewQuery->count('reviewid');
        $logs = $logQuery->count('reviewlogid');

        $reviewDelete = Review::getQuery()
            ->where('reviewuserid', $userId)
            ->where('reviewbasicid', $basicId);
        $logDelete = ReviewLog::getQuery()
            ->where('reviewloguserid', $userId)
            ->where('reviewlogbasicid', $basicId);
        if ($pointId > 0) {
            $reviewDelete->where('reviewpointid', $pointId);
            $logDelete->where('reviewlogpointid', $pointId);
        }
        $reviewDelete->delete();
        $logDelete->delete();

        return ['reviews' => $reviews, 'logs' => $logs];
    }

    public static function isMastered(array $review): bool
    {
        return (int) ($review['reviewstage'] ?? 0) >= self::MASTERED_STAGE;
    }

    public static function intervalDays(int $stage): int
    {
        return self::INTERVALS[$stage] ?? 1;
    }
}
