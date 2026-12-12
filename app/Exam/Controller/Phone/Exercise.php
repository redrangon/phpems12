<?php

namespace PHPEMS\App\Exam\Controller\Phone;

/**
 * 手机端练习中心。
 * 数据组装、判题与进度逻辑全部复用桌面控制器，仅模板随 Phone 路由切换。
 */
class Exercise extends \PHPEMS\App\Exam\Controller\App\Exercise
{
    /**
     * 手机端题目数据用独立 JSON 变量输出，避免模板函数里的位运算参数被模板解析器当成修饰符。
     */
    public function Paper(): array
    {
        $result = parent::Paper();
        $questions = $result['data']['questions'] ?? [];
        $questionsJson = json_encode(
            $questions,
            JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT
        );
        $result['data']['questionsJson'] = $questionsJson === false ? '[]' : $questionsJson;
        return $result;
    }
}
