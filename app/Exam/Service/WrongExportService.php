<?php

namespace PHPEMS\App\Exam\Service;

use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\Lib\Utils\DocxProvider;

/**
 * 错题本 Word 导出。
 *
 * 默认把题干、选项和我的答案排在前，参考答案统一放在卷末，便于打印后先做再对答案。
 */
class WrongExportService
{
    public static function build(array $rows, array $meta = []): string
    {
        $basicName = trim((string)($meta['basic'] ?? ''));
        $statusText = (string)($meta['statusText'] ?? '待重做');
        $typeText = (string)($meta['typeText'] ?? '全部题型');
        $exportTime = (string)($meta['exportTime'] ?? date('Y-m-d H:i'));
        $count = count($rows);

        $blocks = [
            ['text' => '错题本', 'bold' => true, 'size' => 32, 'align' => 'center', 'spacingAfter' => 160],
            ['text' => $basicName, 'size' => 24, 'align' => 'center', 'spacingAfter' => 80],
            ['text' => '范围：' . $statusText . ' · ' . $typeText . '    导出时间：' . $exportTime . '    共 ' . $count . ' 题', 'size' => 18, 'align' => 'center', 'spacingAfter' => 220],
            ['text' => '说明：先独立作答，参考答案和解析统一放在卷末。', 'size' => 18, 'spacingAfter' => 220],
        ];

        foreach ($rows as $index => $row) {
            $type = intval($row['questiontype'] ?? 0);
            $meta = AnswerModeService::meta($type);
            $point = Point::find(intval($row['eanswerpointid'] ?? 0));
            $pointName = trim((string)($point->point ?? ''));
            $question = self::plainText((string)($row['question'] ?? ''));
            $parent = '';
            if (intval($row['questionparent'] ?? 0) > 0) {
                $parentQuestion = \PHPEMS\App\Exam\Service\Model\Question::find(intval($row['questionparent'] ?? 0));
                $parent = self::plainText((string)($parentQuestion->question ?? ''));
            }
            $options = AnswerModeService::optionsFor($meta, RenderService::optionList((string)($row['questionhtml'] ?? '')), (string)($row['questionanswer'] ?? ''));
            $lastText = AnswerModeService::displayAnswer($meta, (string)($row['eanswerlasttext'] ?? ''));
            $wrongCount = intval($row['eanswerwrongcount'] ?? 0);

            $title = ($index + 1) . '. [' . $meta['name'] . ']';
            if ($pointName !== '') {
                $title .= ' ' . $pointName;
            }
            if ($wrongCount > 0) {
                $title .= '（累计答错 ' . $wrongCount . ' 次）';
            }
            $blocks[] = ['text' => $title, 'bold' => true, 'size' => 22, 'spacingAfter' => 80];

            if ($parent !== '') {
                $blocks[] = ['text' => '材料：' . $parent, 'size' => 20, 'spacingAfter' => 60];
            }
            $blocks[] = ['text' => '题干：' . $question, 'size' => 20, 'spacingAfter' => 60];

            foreach ($options as $option) {
                if (!$meta['isChoice']) break;
                $blocks[] = [
                    'text' => '    ' . (string)($option['value'] ?? '') . '. ' . self::plainText((string)($option['text'] ?? '')),
                    'size' => 20,
                    'spacingAfter' => 40
                ];
            }

            $blocks[] = [
                'text' => '我的答案：' . ($lastText !== '' ? $lastText : '未作答'),
                'size' => 20,
                'spacingAfter' => 180
            ];
        }

        $blocks[] = ['text' => '参考答案与解析', 'bold' => true, 'size' => 30, 'align' => 'center', 'pageBreak' => true, 'spacingAfter' => 180];
        foreach ($rows as $index => $row) {
            $type = intval($row['questiontype'] ?? 0);
            $meta = AnswerModeService::meta($type);
            $answer = self::plainText((string)($row['questionanswer'] ?? ''));
            $explain = self::plainText((string)($row['questiondescribe'] ?? ''));
            $text = ($index + 1) . '. 答案：' . ($meta['isMastery']
                ? '本题按掌握情况判定，掌握记为答对，未掌握记为答错'
                : ($answer !== '' ? $answer : '（暂无）'));
            if ($explain !== '' && !$meta['isMastery']) {
                $text .= "\n解析：" . $explain;
            }
            $blocks[] = ['text' => $text, 'size' => 20, 'spacingAfter' => 120];
        }

        return DocxProvider::build($blocks);
    }

    private static function plainText(string $value): string
    {
        if ($value === '') {
            return '';
        }
        $value = preg_replace('/<br\s*\/?>/i', "\n", $value);
        $value = preg_replace('/<\/p>/i', "\n", (string)$value);
        $value = html_entity_decode(strip_tags((string)$value), ENT_QUOTES, 'UTF-8');
        $value = str_replace(["\r\n", "\r"], "\n", $value);
        $value = preg_replace('/[ \t]+/', ' ', $value);
        $value = preg_replace('/\n{3,}/', "\n\n", (string)$value);
        return trim((string)$value);
    }
}
