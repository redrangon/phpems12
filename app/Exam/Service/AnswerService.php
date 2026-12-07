<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\App\Exam\Service\Model\Answer;
use PHPEMS\App\Exam\Service\Model\Question;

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
     * 错题查询，默认只看最近一次仍答错的题
     */
    public static function wrongQuery(int $userId, int $basicId, string $mode = 'pending', int $typeId = 0): \PHPEMS\Lib\DataBase\QueryBuilder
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
        if($typeId > 0)$query->where('questiontype', $typeId);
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

    public static function wrongStats(int $userId, int $basicId): array
    {
        $pending = self::wrongQuery($userId, $basicId, 'pending')->count('1');
        $mastered = self::wrongQuery($userId, $basicId, 'mastered')->count('1');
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
