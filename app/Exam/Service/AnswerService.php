<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\App\Exam\Service\Model\Answer;
use PHPEMS\App\Exam\Service\Model\Exercise;
use PHPEMS\App\Exam\Service\Model\Question;
use Throwable;

/**
 * 练习答题记录服务
 *
 * 一条记录对应「用户 + 考场 + 知识点 + 题目」，重复作答只更新次数，
 * 不追加日志，兼顾刷新恢复、统计和错题查询。
 */
class AnswerService
{
    /**
     * 写入或更新一道题的答题记录
     */
    public static function record(
        int $userId,
        int $basicId,
        int $pointId,
        array $question,
        string $text,
        ?bool $correct
    ): array
    {
        $now = TIME;
        $questionId = intval($question['id'] ?? 0);
        $materialId = intval($question['material']['id'] ?? 0);
        $text = trim($text);
        if(!empty($question['choice']))
        {
            $text = strtoupper((string)preg_replace('/[^A-Za-z]/', '', $text));
        }
        $correctValue = $correct === null ? null : ($correct ? 1 : 0);
        $existing = Answer::getByUserQuestion($userId, $basicId, $pointId, $questionId);
        if($existing)
        {
            $times = intval($existing['eanswertimes'] ?? 0) + 1;
            $rightCount = intval($existing['eanswerrightcount'] ?? 0) + ($correct === true ? 1 : 0);
            $wrongCount = intval($existing['eanswerwrongcount'] ?? 0) + ($correct === false ? 1 : 0);
            Answer::getQuery()->where('eanswerid', intval($existing['eanswerid']))->update([
                'eanswermaterialid' => $materialId,
                'eanswerlasttext' => $text,
                'eanswerlastcorrect' => $correctValue,
                'eanswertimes' => $times,
                'eanswerrightcount' => $rightCount,
                'eanswerwrongcount' => $wrongCount,
                'eanswerlasttime' => $now,
            ]);
            if($correct !== null) {
                ReviewService::recordAnswer($userId, $basicId, $pointId, $questionId, $correct);
            }
            return [
                'attempts' => $times,
                'lastCorrect' => $correct,
                'firstCorrect' => self::correctValue($existing['eanswerfirstcorrect'] ?? null),
                'progressed' => false,
            ];
        }

        Answer::getQuery()->insert([
            'eansweruserid' => $userId,
            'eanswerbasicid' => $basicId,
            'eanswerpointid' => $pointId,
            'eanswerquestionid' => $questionId,
            'eanswermaterialid' => $materialId,
            'eanswerlasttext' => $text,
            'eanswerlastcorrect' => $correctValue,
            'eanswerfirstcorrect' => $correctValue,
            'eanswertimes' => 1,
            'eanswerrightcount' => $correct === true ? 1 : 0,
            'eanswerwrongcount' => $correct === false ? 1 : 0,
            'eanswerfirsttime' => $now,
            'eanswerlasttime' => $now,
        ]);
        if($correct !== null) {
            ReviewService::recordAnswer($userId, $basicId, $pointId, $questionId, $correct);
        }
        return [
            'attempts' => 1,
            'lastCorrect' => $correct,
            'firstCorrect' => $correct,
            'progressed' => true,
        ];
    }

    /**
     * 当前知识点逐题答题状态，按题目 ID 索引
     */
    public static function pointStates(int $userId, int $basicId, int $pointId): array
    {
        $rows = Answer::getQuery()
            ->select([
                'eanswerquestionid',
                'eanswerlasttext',
                'eanswerlastcorrect',
                'eanswerfirstcorrect',
                'eanswertimes',
                'eanswerlasttime',
            ])
            ->where('eansweruserid', $userId)
            ->where('eanswerbasicid', $basicId)
            ->where('eanswerpointid', $pointId)
            ->get();
        $states = [];
        foreach($rows as $row)
        {
            $states[intval($row['eanswerquestionid'])] = [
                'answer' => (string)($row['eanswerlasttext'] ?? ''),
                'correct' => self::correctValue($row['eanswerlastcorrect'] ?? null),
                'firstCorrect' => self::correctValue($row['eanswerfirstcorrect'] ?? null),
                'attempts' => intval($row['eanswertimes'] ?? 0),
                'lastTime' => intval($row['eanswerlasttime'] ?? 0),
            ];
        }
        return $states;
    }

    /**
     * 当前知识点已作答的题数，用于和历史 exernumber 取较大值，避免重复计进度
     */
    public static function answeredCount(int $userId, int $basicId, int $pointId): int
    {
        return intval(Answer::getQuery()
            ->where('eansweruserid', $userId)
            ->where('eanswerbasicid', $basicId)
            ->where('eanswerpointid', $pointId)
            ->count());
    }

    /**
     * 当前用户当前考场的答题统计
     */
    public static function stats(int $userId, int $basicId, ?int $pointId = null): array
    {
        $query = Answer::getQuery()
            ->select(['eanswerlastcorrect','eanswertimes','eanswerwrongcount'])
            ->where('eansweruserid', $userId)
            ->where('eanswerbasicid', $basicId);
        if($pointId !== null)$query->where('eanswerpointid', $pointId);
        $rows = $query->get();
        $answered = count($rows);
        $right = 0;
        $wrong = 0;
        $pending = 0;
        $times = 0;
        $wrongTimes = 0;
        foreach($rows as $row)
        {
            $correct = self::correctValue($row['eanswerlastcorrect'] ?? null);
            if($correct === true)$right++;
            elseif($correct === false)$wrong++;
            else $pending++;
            $times += intval($row['eanswertimes'] ?? 0);
            $wrongTimes += intval($row['eanswerwrongcount'] ?? 0);
        }
        $judged = $right + $wrong;
        return [
            'answered' => $answered,
            'right' => $right,
            'wrong' => $wrong,
            'pending' => $pending,
            'times' => $times,
            'wrongTimes' => $wrongTimes,
            'accuracy' => $judged > 0 ? intval(round($right / $judged * 100)) : 0,
            'accuracyText' => RenderService::rateText($right, $judged, 0),
        ];
    }

    /**
     * 清空当前考场（可选知识点）的练习记录。
     *
     * 会同时删除 x2_exam_answer 中对应记录、把 x2_exam_exercise.exernumber 归零，
     * 并清理强化训练的排期和复习记录；不会触碰正式考试历史、收藏和证书。
     *
     * @return array{answers:int, reviews:int, logs:int}
     */
    public static function clearPractice(int $userId, int $basicId, int $pointId = 0): array
    {
        $db = Answer::getDB();
        $db->beginTransaction();
        try {
            $answerCountQuery = Answer::getQuery()
                ->where('eansweruserid', $userId)
                ->where('eanswerbasicid', $basicId);
            $exerciseQuery = Exercise::getQuery()
                ->where('exeruserid', $userId)
                ->where('exerbasicid', $basicId);
            if ($pointId > 0) {
                $answerCountQuery->where('eanswerpointid', $pointId);
                $exerciseQuery->where('exerpointid', $pointId);
            }
            $answers = $answerCountQuery->count('eanswerid');

            $exerciseQuery->update(['exernumber' => 0]);

            $answerDelete = Answer::getQuery()
                ->where('eansweruserid', $userId)
                ->where('eanswerbasicid', $basicId);
            if ($pointId > 0) {
                $answerDelete->where('eanswerpointid', $pointId);
            }
            $answerDelete->delete();

            $reviewResult = ReviewService::clear($userId, $basicId, $pointId);
            $db->commit();

            return [
                'answers' => $answers,
                'reviews' => intval($reviewResult['reviews'] ?? 0),
                'logs' => intval($reviewResult['logs'] ?? 0),
            ];
        } catch (Throwable $e) {
            $db->rollBack();
            throw $e;
        }
    }

    /**
     * 错题查询，默认只看最近一次仍答错的题。
     * $typeIds 非空时作为题型白名单；$typeId 不在白名单内会回退到全部允许题型。
     */
    public static function wrongQuery(int $userId, int $basicId, string $mode = 'pending', int $typeId = 0, array $typeIds = []): \PHPEMS\Lib\DataBase\QueryBuilder
    {
        $query = Answer::getQuery()
            ->select([
                'eanswerid','eanswerquestionid','eanswerpointid','eanswerlasttext',
                'eanswerlastcorrect','eanswerfirstcorrect','eanswertimes',
                'eanswerwrongcount','eanswerfirsttime','eanswerlasttime',
                'question','questiontype','questionhtml','questionanswer','questiondescribe',
                'questionparent','questionlevel'
            ])
            ->join(Question::getTableName(), 'eanswerquestionid', '=', 'questionid')
            ->where('eansweruserid', $userId)
            ->where('eanswerbasicid', $basicId);
        $allowedTypeIds = array_values(array_unique(array_filter(array_map('intval', $typeIds), fn($id) => $id > 0)));
        if ($typeId > 0 && $allowedTypeIds && !in_array($typeId, $allowedTypeIds, true)) {
            $typeId = 0;
        }
        if ($typeId > 0) {
            $query->where('questiontype', $typeId);
        } elseif ($allowedTypeIds) {
            $query->whereIn('questiontype', $allowedTypeIds);
        }
        if($mode === 'pending')
        {
            $query->where('eanswerlastcorrect', 0);
        }
        elseif($mode === 'mastered')
        {
            $query->where('eanswerlastcorrect', 1)->where('eanswerwrongcount', '>', 0);
        }
        else
        {
            $query->where('eanswerwrongcount', '>', 0);
        }
        return $query->orderBy('eanswerlasttime', 'DESC');
    }

    public static function wrongStats(int $userId, int $basicId, array $typeIds = []): array
    {
        $pending = self::wrongQuery($userId, $basicId, 'pending', 0, $typeIds)->count('1');
        $mastered = self::wrongQuery($userId, $basicId, 'mastered', 0, $typeIds)->count('1');
        return ['pending' => $pending, 'mastered' => $mastered];
    }

    /**
     * 数据库里的 tinyint 统一转成 true/false/null
     */
    private static function correctValue($value): ?bool
    {
        if($value === null || $value === '')return null;
        return intval($value) === 1;
    }
}
