<?php

namespace PHPEMS\App\Exam\Controller\Phone;

/**
 * 手机端答题页：复用桌面 Paper 的答题数据组装，模板改为手机专用。
 */
class Paper extends \PHPEMS\App\Exam\Controller\App\Paper
{
    /**
     * 手机端只直出一张题卡，题目数据通过 JSON 交给前端按当前题号渲染，
     * 避免 iPhone 上一次性创建整份试卷的 DOM。
     */
    public function Index(): array
    {
        $result = parent::Index();
        $questions = [];
        foreach (($result['data']['groups'] ?? []) as $group) {
            foreach (($group['questions'] ?? []) as $item) {
                $questions[] = $item;
            }
        }
        usort($questions, function ($a, $b) {
            return intval($a['index'] ?? 0) <=> intval($b['index'] ?? 0);
        });
        $questionsJson = json_encode(
            $questions,
            JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT
        );
        $result['data']['questionsJson'] = $questionsJson === false ? '[]' : $questionsJson;
        return $result;
    }
}
