<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\App\Exam\Service\Model\QuestionType;

/**
 * 练习类页面的作答模式。
 *
 * 主客观题由 questsort 决定：0 客观、1 主观。
 * questchoice 只决定具体作答形态：
 * - 客观题：1 单选、2/3 多选、4 判断、5 定值填空；
 * - 主观题：101 文本框、102 编辑器（练习、强化训练、错题本统一用 A/B 掌握选项）。
 */
class AnswerModeService
{
    public const MODE_CHOICE = 'choice';
    public const MODE_EXACT = 'exact';
    public const MODE_MASTERY = 'mastery';

    private static ?array $types = null;

    /**
     * 全部题型的模式信息，按 questid 索引。
     */
    public static function typeMap(): array
    {
        if(self::$types !== null)return self::$types;
        $map = [];
        foreach(QuestionType::getAll() as $row)
        {
            $meta = self::metaFromRow($row);
            $map[$meta['id']] = $meta;
        }
        self::$types = $map;
        return $map;
    }

    /**
     * 读取单个题型；未知题型给出保守的选项模式，避免页面直接中断。
     */
    public static function meta(int $typeId): array
    {
        $map = self::typeMap();
        if(isset($map[$typeId]))return $map[$typeId];
        return self::metaFromRow([
            'questid' => $typeId,
            'questype' => '题型' . $typeId,
            'questsort' => 0,
            'questchoice' => 1,
        ]);
    }

    /**
     * 从题型记录生成练习侧需要的元数据。
     */
    public static function metaFromRow(array $row): array
    {
        $typeId = intval($row['questid'] ?? 0);
        $sort = intval($row['questsort'] ?? 0);
        $choice = intval($row['questchoice'] ?? 0);
        $mode = self::modeFor($sort, $choice);
        return [
            'id' => $typeId,
            'name' => (string)($row['questype'] ?? ('题型' . $typeId)),
            'sort' => $sort,
            'choice' => $choice,
            'mode' => $mode,
            'multi' => $sort === 0 && in_array($choice, [2, 3], true),
            'subjective' => $sort === 1,
            'isChoice' => $mode === self::MODE_CHOICE,
            'isExact' => $mode === self::MODE_EXACT,
            'isMastery' => $mode === self::MODE_MASTERY,
        ];
    }

    public static function modeFor(int $sort, int $choice): string
    {
        if($sort === 1)return self::MODE_MASTERY;
        if($choice === 5)return self::MODE_EXACT;
        return self::MODE_CHOICE;
    }

    /**
     * 练习侧实际展示的选项。主观题使用虚拟 A/B；判断题缺少选项时补「正确/错误」。
     */
    public static function optionsFor(array $meta, array $options, string $answer = ''): array
    {
        if(($meta['mode'] ?? '') === self::MODE_MASTERY)
        {
            return [
                ['value' => 'A', 'text' => '掌握'],
                ['value' => 'B', 'text' => '未掌握'],
            ];
        }
        if(($meta['mode'] ?? '') === self::MODE_CHOICE
            && intval($meta['choice'] ?? 0) === 4
            && !$options)
        {
            return [
                ['value' => 'A', 'text' => '正确'],
                ['value' => 'B', 'text' => '错误'],
            ];
        }
        return $options;
    }

    /**
     * 题目的标准答案字母。判断题兼容 A/B 和「正确/错误」文本。
     */
    public static function answerLetters(array $meta, string $answer): string
    {
        if(($meta['mode'] ?? '') === self::MODE_CHOICE && intval($meta['choice'] ?? 0) === 4)
        {
            $letters = self::letters($answer);
            if($letters !== '')return $letters;
            if(preg_match('/(正确|对|√)/u', $answer))return 'A';
            if(preg_match('/(错误|错|×)/u', $answer))return 'B';
            return '';
        }
        return self::letters($answer);
    }

    /**
     * 统一判题：选择题按字母、定值填空按文本、主观题按 A/B。
     */
    public static function judge(array $meta, string $expected, string $answer): ?bool
    {
        $mode = (string)($meta['mode'] ?? self::MODE_CHOICE);
        if($mode === self::MODE_MASTERY)
        {
            $value = strtoupper(trim($answer));
            if(!in_array($value, ['A', 'B'], true))return null;
            return $value === 'A';
        }
        if($mode === self::MODE_EXACT)
        {
            $expectedText = trim($expected);
            if($expectedText === '')return null;
            return trim($answer) === $expectedText;
        }
        $expectedLetters = self::letters($expected);
        $actualLetters = self::letters($answer);
        if($expectedLetters === '')return null;
        $expectedLetters = str_split($expectedLetters);
        $actualLetters = str_split($actualLetters);
        sort($expectedLetters);
        sort($actualLetters);
        return $expectedLetters === $actualLetters;
    }

    /**
     * 错题本、导出等展示用的答案文案；兼容历史 1/0 掌握记录。
     */
    public static function displayAnswer(array $meta, string $raw): string
    {
        $raw = trim($raw);
        if($raw === '')return '';
        if(($meta['mode'] ?? '') === self::MODE_MASTERY)
        {
            $value = strtoupper($raw);
            if($value === 'A' || $value === '1')return '掌握';
            if($value === 'B' || $value === '0')return '未掌握';
            return $raw;
        }
        if(($meta['mode'] ?? '') === self::MODE_EXACT)return $raw;
        return RenderService::answerLettersText($raw);
    }

    /**
     * 只保留答案中的字母，用于传统客观题。
     */
    public static function letters(string $value): string
    {
        return strtoupper((string)preg_replace('/[^A-Za-z]/', '', $value));
    }
}
