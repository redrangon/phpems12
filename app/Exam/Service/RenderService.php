<?php

namespace PHPEMS\App\Exam\Service;

/**
 * 考试模块展示格式化工具
 * 只负责数值、时间、文案和 CSS class 转换，不查询数据库、不读取请求、不生成 HTML
 */
final class RenderService
{
    private function __construct()
    {
    }

    /**
     * 分数去掉多余的 0：60.00 -> 60，2.50 -> 2.5
     */
    public static function numberText(float $value, int $decimals = 2): string
    {
        $decimals = max(0, $decimals);
        $text = number_format($value, $decimals, '.', '');
        if($decimals > 0)$text = rtrim(rtrim($text, '0'), '.');
        return $text === '' ? '0' : $text;
    }

    /**
     * 正确率文案：默认保留一位小数
     */
    public static function rateText(int $right, int $total, int $decimals = 1): string
    {
        if($total <= 0)return '0%';
        $decimals = max(0, $decimals);
        $text = number_format($right / $total * 100, $decimals, '.', '');
        if($decimals > 0)$text = rtrim(rtrim($text, '0'), '.');
        return ($text === '' ? '0' : $text) . '%';
    }

    /**
     * 秒数转「x分y秒」
     */
    public static function durationText(int $seconds, string $empty = '—'): string
    {
        if($seconds <= 0)return $empty;
        $minute = intdiv($seconds, 60);
        $second = $seconds % 60;
        if($minute <= 0)return $second . '秒';
        return $second > 0 ? $minute . '分' . $second . '秒' : $minute . '分钟';
    }

    /**
     * 时间戳转展示时间，空值返回占位符
     */
    public static function dateText(?int $timestamp, string $format = 'Y-m-d H:i', string $empty = '—'): string
    {
        if(!$timestamp)return $empty;
        return date($format, $timestamp);
    }

    /**
     * 题型标签配色（带 tag- 前缀）
     */
    public static function typeTagClass(int $typeId): string
    {
        return match($typeId)
        {
            1 => 'tag-single',
            2, 3 => 'tag-multiple',
            4 => 'tag-judge',
            default => 'tag-fill'
        };
    }

    /**
     * 题型标签配色（不带前缀，供模板自行拼 tag- 的页面使用）
     */
    public static function typeTagKey(int $typeId): string
    {
        return str_replace('tag-', '', self::typeTagClass($typeId));
    }

    /**
     * 题目快照选项转成字母 + 正文，兼容 JSON 字符串和已解码数组
     */
    public static function optionList(string|array|null $html): array
    {
        if(is_string($html))$html = json_decode($html, true) ?: [];
        if(!is_array($html))$html = $html === null ? [] : (array)$html;
        $options = [];
        foreach($html as $line)
        {
            $line = trim((string)$line);
            if($line === '')continue;
            if(preg_match('/^([A-Za-z])\s*[.、．:：)]\s*(.*)$/u', $line, $match))
            {
                $options[] = ['value' => strtoupper($match[1]), 'text' => trim($match[2])];
            }
            else
            {
                $options[] = ['value' => chr(65 + count($options)), 'text' => $line];
            }
        }
        return $options;
    }

    /**
     * 用户答案展示：纯字母答案按「A、B、C」分隔，其他答案原样返回
     */
    public static function answerLettersText(string $answer, string $separator = '、'): string
    {
        $answer = trim($answer);
        if($answer !== '' && preg_match('/^[A-Za-z]+$/', $answer))
        {
            return implode($separator, str_split(strtoupper($answer)));
        }
        return $answer;
    }

    /**
     * 考试记录类型文案
     */
    public static function examTypeName(int $type): string
    {
        return $type === 2 ? '正式考试' : '模拟考试';
    }

    /**
     * 考试记录类型样式
     */
    public static function examTypeClass(int $type): string
    {
        return $type === 2 ? 'formal' : 'mock';
    }

    /**
     * 试卷类型文案
     */
    public static function paperTypeName(int $type): string
    {
        return $type === 2 ? '手选卷' : '随机卷';
    }

    /**
     * 考试记录状态文案与样式
     */
    public static function historyStatus(int $status, int $isPass, string $passText = '通过'): array
    {
        if($status === 0)return ['name' => '待批阅', 'class' => 'pending'];
        if($isPass)return ['name' => $passText, 'class' => 'pass'];
        return ['name' => '未通过', 'class' => 'fail'];
    }

    /**
     * 难度文案
     */
    public static function levelName(int $level): string
    {
        return match($level)
        {
            2 => '中等',
            3 => '困难',
            default => '简单'
        };
    }
}
