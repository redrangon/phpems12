<?php

namespace PHPEMS\App\Exam\Controller\Phone;

/**
 * 手机端强化训练：复用桌面数据、复习排期和提交逻辑，仅使用 Phone 模板。
 */
class Drill extends \PHPEMS\App\Exam\Controller\App\Drill
{
    /**
     * 手机端一页一题渲染，题目数据单独输出 JSON。
     */
    public function Index(): array
    {
        $result = parent::Index();
        $questions = $result['data']['questions'] ?? [];
        $questionsJson = json_encode(
            $questions,
            JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT
        );
        $result['data']['questionsJson'] = $questionsJson === false ? '[]' : $questionsJson;
        return $result;
    }
}
