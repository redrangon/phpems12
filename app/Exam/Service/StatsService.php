<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\App\Exam\Service\Model\History as HistoryModel;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\QuestionType;

/**
 * 考试统计服务
 * 只负责统计计算和数值型统计结构，不负责页面文案、状态样式和模板组装
 */
class StatsService
{
    /**
     * 根据阅卷快照生成 ehstats 结构
     */
    public static function buildHistoryStats(
        array $questions,
        array $setting,
        array $scores,
        bool $graded
    ): array
    {
        $ehstats = [
            'setting' => [
                'totalScore' => $setting['totalScore'] ?? 0,
                'totalTime' => $setting['totalTime'] ?? 0,
                'passMark' => $setting['passMark'] ?? 0,
            ]
        ];
        if(!$graded)return $ehstats;

        $totalTypeNumber = [];
        $rightTypeNumber = [];
        $totalTypeScore = [];
        $rightTypeScore = [];
        $totalPointScore = [];
        $rightPointScore = [];
        $totalPointNumber = [];
        $rightPointNumber = [];
        foreach($questions as $key => $questionData)
        {
            $totalTypeNumber[$key] = 0;
            $rightTypeNumber[$key] = 0;
            $totalTypeScore[$key] = 0;
            $rightTypeScore[$key] = 0;
            if($questionData['questions'] ?? false)
            {
                foreach($questionData['questions'] as $question)
                {
                    $typeId = intval($question['questiontype'] ?? 0) ?: intval($key);
                    if(!isset($totalTypeNumber[$typeId]))
                    {
                        $totalTypeNumber[$typeId] = 0;
                        $rightTypeNumber[$typeId] = 0;
                        $totalTypeScore[$typeId] = 0;
                        $rightTypeScore[$typeId] = 0;
                    }
                    $questionScore = $setting['questionScore'][$question['questionid']] ?? $setting['questionTypes'][$typeId]['score'] ?? $setting['questionTypes'][$key]['score'] ?? 0;
                    $score = $scores[$question['questionid']] ?? 0;
                    $totalTypeNumber[$typeId]++;
                    if($questionScore == $score)$rightTypeNumber[$typeId]++;
                    $totalTypeScore[$typeId] += $questionScore;
                    $rightTypeScore[$typeId] += $score;
                    if(!empty($question['points']))
                    {
                        foreach($question['points'] as $point)
                        {
                            if(!isset($totalPointScore[$point]))$totalPointScore[$point] = 0;
                            if(!isset($totalPointNumber[$point]))$totalPointNumber[$point] = 0;
                            if(!isset($rightPointNumber[$point]))$rightPointNumber[$point] = 0;
                            if(!isset($rightPointScore[$point]))$rightPointScore[$point] = 0;
                            $totalPointScore[$point] += $questionScore;
                            $totalPointNumber[$point]++;
                            if($questionScore == $score)$rightPointNumber[$point]++;
                            $rightPointScore[$point] += $score;
                        }
                    }
                }
            }
            if($questionData['rowsQuestions'] ?? false)
            {
                foreach($questionData['rowsQuestions'] as $rows)
                {
                    foreach($rows['children'] as $question)
                    {
                        $typeId = intval($question['questiontype'] ?? 0) ?: intval($key);
                        if(!isset($totalTypeNumber[$typeId]))
                        {
                            $totalTypeNumber[$typeId] = 0;
                            $rightTypeNumber[$typeId] = 0;
                            $totalTypeScore[$typeId] = 0;
                            $rightTypeScore[$typeId] = 0;
                        }
                        $questionScore = $setting['questionScore'][$question['questionid']] ?? $setting['questionTypes'][$typeId]['score'] ?? $setting['questionTypes'][$key]['score'] ?? 0;
                        $score = $scores[$question['questionid']] ?? 0;
                        $totalTypeNumber[$typeId]++;
                        if($questionScore == $score)$rightTypeNumber[$typeId]++;
                        $totalTypeScore[$typeId] += $questionScore;
                        $rightTypeScore[$typeId] += $score;
                        if(!empty($rows['points']))
                        {
                            foreach($rows['points'] as $point)
                            {
                                if(!isset($totalPointScore[$point]))$totalPointScore[$point] = 0;
                                if(!isset($totalPointNumber[$point]))$totalPointNumber[$point] = 0;
                                if(!isset($rightPointNumber[$point]))$rightPointNumber[$point] = 0;
                                if(!isset($rightPointScore[$point]))$rightPointScore[$point] = 0;
                                $totalPointScore[$point] += $questionScore;
                                $totalPointNumber[$point]++;
                                if($questionScore == $score)$rightPointNumber[$point]++;
                                $rightPointScore[$point] += $score;
                            }
                        }
                    }
                }
            }
        }
        $ehstats['pointAnalysis'] = compact('totalPointScore', 'rightPointScore', 'totalPointNumber', 'rightPointNumber');
        $ehstats['questionTypeAnalysis'] = compact('totalTypeScore', 'rightTypeScore', 'totalTypeNumber', 'rightTypeNumber');
        return $ehstats;
    }

    /**
     * 考试记录顶部统计：场次、通过、最高分、平均正确率
     */
    public static function summary(int $basicId, ?string $passport = null, ?int $examType = null): array
    {
        $query = HistoryModel::getQuery()->select(['ehscore', 'ehispass', 'ehstats'])
            ->where('ehbasicid', $basicId);
        if($passport !== null)$query->where('ehpassport', $passport);
        if($examType !== null && $examType > 0)$query->where('ehtype', $examType);
        $rows = $query->get();
        $count = count($rows);
        $pass = 0;
        $max = 0;
        $totalNumber = 0;
        $rightNumber = 0;
        foreach($rows as $row)
        {
            if(intval($row['ehispass']))$pass++;
            $max = max($max, floatval($row['ehscore']));
            $stats = json_decode((string)($row['ehstats'] ?? ''), true);
            $analysis = is_array($stats['questionTypeAnalysis'] ?? null) ? $stats['questionTypeAnalysis'] : [];
            $totalNumber += array_sum((array)($analysis['totalTypeNumber'] ?? []));
            $rightNumber += array_sum((array)($analysis['rightTypeNumber'] ?? []));
        }
        return [
            'count' => $count,
            'pass' => $pass,
            'max' => round($max, 0),
            'totalNumber' => $totalNumber,
            'rightNumber' => $rightNumber,
            'rate' => $totalNumber > 0 ? intval(round($rightNumber / $totalNumber * 100)) : 0
        ];
    }

    /**
     * 题型维度统计：题数 / 答对 / 总分 / 得分
     */
    public static function typeAnalysis(array $stats): array
    {
        $analysis = (array)($stats['questionTypeAnalysis'] ?? []);
        $types = [];
        foreach(QuestionType::getQuery()->get() as $row)
        {
            $types[intval($row['questid'] ?? 0)] = (string)($row['questype'] ?? '');
        }
        $rows = [];
        foreach((array)($analysis['totalTypeNumber'] ?? []) as $typeId => $total)
        {
            $total = intval($total);
            if($total <= 0)continue;
            $typeId = intval($typeId);
            $rows[] = [
                'typeId' => $typeId,
                'name' => (string)($types[$typeId] ?? ('题型' . $typeId)),
                'total' => $total,
                'right' => intval($analysis['rightTypeNumber'][$typeId] ?? 0),
                'totalScore' => (float)($analysis['totalTypeScore'][$typeId] ?? 0),
                'rightScore' => (float)($analysis['rightTypeScore'][$typeId] ?? 0),
            ];
        }
        return $rows;
    }

    /**
     * 知识点维度统计：题数 / 答对
     */
    public static function pointAnalysis(array $stats): array
    {
        $analysis = (array)($stats['pointAnalysis'] ?? []);
        $numbers = (array)($analysis['totalPointNumber'] ?? []);
        $ids = array_map('intval', array_keys($numbers));
        $names = [];
        if($ids)
        {
            foreach(Point::getQuery()->select(['pointid', 'point'])->whereIn('pointid', $ids)->get() as $row)
            {
                $names[intval($row['pointid'])] = (string)($row['point'] ?? '');
            }
        }
        $rows = [];
        foreach($numbers as $pointId => $total)
        {
            $total = intval($total);
            if($total <= 0)continue;
            $pointId = intval($pointId);
            $rows[] = [
                'pointId' => $pointId,
                'name' => (string)($names[$pointId] ?? ('知识点 #' . $pointId)),
                'total' => $total,
                'right' => intval($analysis['rightPointNumber'][$pointId] ?? 0),
            ];
        }
        return $rows;
    }
}
