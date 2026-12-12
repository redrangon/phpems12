<?php
/**
 * AI试题生成脚本
 * 功能：通过AI生成试题并导入数据库
 * 用法：php generate_questions.php
 */

// 定义项目根目录
define("PEPATH", dirname(__DIR__));

// 引入CLI环境
require_once(PEPATH."/boot/cli.php");

use PHPEMS\Lib\AI\AIClient;
use PHPEMS\Lib\DI\DI;
use PHPEMS\Lib\Rules\Message;

// 固定用户信息
define('QUESTION_USER_ID', 1);
define('QUESTION_USER_NAME', 'peadmin');

// 试题类型映射（与数据库 x2_exam_question_type 对应）
define('QUESTION_TYPES', [
    1 => '单选题',
    2 => '多选题',
    3 => '判断题',
    4 => '定值填空',
    5 => '填空题',
    6 => '问答题'
]);

// 提示词模板
define('PROMPT_TEMPLATE', <<<'EOT'
你是一个专业的试题生成助手。请根据以下要求生成试题：

主题描述：{topic}
试题数量：{count}
试题类型：{type}
难度等级：请根据题目复杂度自行判断（1=简单，2=中等，3=困难）

要求：
1. 返回JSON格式数据
2. 必须包含以下字段：
   - question: 题目内容（支持HTML格式）
   - options: 选项数组（选择题需要，如["选项A","选项B","选项C","选项D"]）
   - answer: 正确答案（单选用A/B/C/D，多选用A,B，判断用true/false，填空和问答直接给出答案）
   - describe: 解析说明（支持HTML格式）
   - difficulty: 难度等级（1-3）
3. 题目内容要准确、专业
4. 选项要完整且合理
5. 答案要准确无误
6. 解析要详细且有教育意义

返回格式：
{
  "questions": [
    {
      "question": "题目内容",
      "options": ["选项A", "选项B", "选项C", "选项D"],
      "answer": "A",
      "describe": "解析说明",
      "difficulty": 1
    }
  ]
}
EOT
);

// 颜色输出函数
function printColor($text, $color = 'default') {
    $colors = [
        'default' => "\033[0m",
        'red' => "\033[31m",
        'green' => "\033[32m",
        'yellow' => "\033[33m",
        'blue' => "\033[34m",
        'magenta' => "\033[35m",
        'cyan' => "\033[36m"
    ];
    echo $colors[$color] . $text . $colors['default'] . "\n";
}

// 获取输入
function getInput($prompt, $default = '') {
    echo $prompt;
    if (!empty($default)) {
        echo " [默认: {$default}]";
    }
    echo ": ";
    $input = trim(fgets(STDIN));
    return empty($input) ? $default : $input;
}

// 检查试题是否重复
function isQuestionDuplicate($db, $questionText, $questionType, $optionsText) {
    $existing = $db->query("SELECT questionid FROM x2_exam_question 
                           WHERE question = ? AND questiontype = ? AND questionselect = ?", 
                           [$questionText, $questionType, $optionsText]);
    return !empty($existing);
}

// 获取题型的选项数量
function getOptionCountByType($typeId) {
    switch ($typeId) {
        case 1: // 单选题
        case 2: // 多选题
            return 4;
        case 3: // 判断题
            return 2;
        case 4: // 定值填空
        case 5: // 填空题
        case 6: // 问答题
            return 0;
        default:
            return 0;
    }
}

// 将选项数组转换为字符串
function optionsToString($options) {
    if (empty($options) || !is_array($options)) {
        return '';
    }
    return implode("\n", $options);
}

// 验证JSON格式
function validateQuestionJson($data, $typeId) {
    if (!isset($data['questions']) || !is_array($data['questions'])) {
        return ['valid' => false, 'error' => 'JSON格式错误：缺少questions字段'];
    }

    $errors = [];
    foreach ($data['questions'] as $index => $question) {
        if (!isset($question['question']) || empty($question['question'])) {
            $errors[] = "第" . ($index + 1) . "题：缺少question字段";
            continue;
        }

        // 选择题必须包含options和answer
        if (in_array($typeId, [1, 2, 3])) {
            if (!isset($question['options']) || !is_array($question['options'])) {
                $errors[] = "第" . ($index + 1) . "题：缺少options字段";
            }
            if (!isset($question['answer']) || empty($question['answer'])) {
                $errors[] = "第" . ($index + 1) . "题：缺少answer字段";
            }
        } else {
            // 填空题和问答题必须有answer
            if (!isset($question['answer']) || empty($question['answer'])) {
                $errors[] = "第" . ($index + 1) . "题：缺少answer字段";
            }
        }

        // 难度验证
        if (isset($question['difficulty'])) {
            if (!in_array($question['difficulty'], [1, 2, 3])) {
                $errors[] = "第" . ($index + 1) . "题：difficulty必须在1-3之间";
            }
        }
    }

    return ['valid' => empty($errors), 'error' => implode('; ', $errors)];
}

// 插入试题到数据库
function insertQuestion($db, $questionData, $typeId, $pointIds, &$insertedCount, &$skippedCount) {
    $questionText = $questionData['question'];
    $options = $questionData['options'] ?? [];
    $answer = $questionData['answer'];
    $describe = $questionData['describe'] ?? '';
    $difficulty = isset($questionData['difficulty']) ? (int)$questionData['difficulty'] : 1;
    $optionsText = optionsToString($options);
    $optionCount = count($options);

    // 检查是否重复
    if (isQuestionDuplicate($db, $questionText, $typeId, $optionsText)) {
        $skippedCount++;
        return;
    }

    // 开始事务
    $db->beginTransaction();

    try {
        $currentTime = time();

        // 插入试题
        $insertSql = "INSERT INTO x2_exam_question (
            questiontype, question, questionuserid, questionusername, 
            questionselect, questionselectnumber, questionselecttype, 
            questionanswer, questiondescribe, questioncreatetime, 
            questionhtml, questionparent, questionisparent, 
            questionchildnumber, questionchildren, questionsequence, 
            questionlevel
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";

        $params = [
            $typeId,
            $questionText,
            QUESTION_USER_ID,
            QUESTION_USER_NAME,
            $optionsText,
            $optionCount,
            0,
            $answer,
            $describe,
            $currentTime,
            json_encode($options, JSON_UNESCAPED_UNICODE),
            0,
            0,
            0,
            '',
            0,
            $difficulty
        ];

        $db->query($insertSql, $params);
        $questionId = $db->lastInsertId();

        // 关联知识点
        if (!empty($pointIds)) {
            $pointIdArray = array_map('trim', explode(',', $pointIds));
            foreach ($pointIdArray as $pointId) {
                if (is_numeric($pointId)) {
                    $db->query("INSERT INTO x2_exam_question_relation (qkquestionid, qkpointid, qkstatus) VALUES (?, ?, 1)",
                             [$questionId, $pointId]);
                }
            }
        }

        // 提交事务
        $db->commit();
        $insertedCount++;
    } catch (Exception $e) {
        // 回滚事务
        $db->rollBack();
        throw $e;
    }
}

// 显示欢迎信息
printColor("========================================", 'cyan');
printColor("       AI 试题生成工具 v1.0", 'cyan');
printColor("========================================", 'cyan');
echo "\n";

// 获取数据库连接
$db = DI::getInstance()->get('mysql.default');

// 主循环
while (true) {
    echo "\n";
    printColor("--- 开始新的试题生成 ---", 'yellow');

    // 1. 输入主题描述
    $topic = getInput("请输入试题主题描述");
    if (empty($topic)) {
        printColor("主题描述不能为空！", 'red');
        continue;
    }

    // 2. 输入试题数量
    $count = getInput("请输入试题数量", "5");
    if (!is_numeric($count) || $count < 1 || $count > 50) {
        printColor("试题数量必须在1-50之间！", 'red');
        continue;
    }
    $count = (int)$count;

    // 3. 选择试题类型
    echo "\n请选择试题类型：\n";
    foreach (QUESTION_TYPES as $id => $name) {
        echo "  {$id}. {$name}\n";
    }
    $typeId = getInput("请选择类型", "1");
    if (!isset(QUESTION_TYPES[$typeId])) {
        printColor("无效的试题类型！", 'red');
        continue;
    }
    $typeId = (int)$typeId;
    $typeName = QUESTION_TYPES[$typeId];

    // 4. 输入知识点ID
    $pointIds = getInput("请输入知识点ID（多个用英文逗号分隔，留空则不关联）", "");

    // 5. 构建提示词
    $prompt = str_replace(
        ['{topic}', '{count}', '{type}'],
        [$topic, $count, $typeName],
        PROMPT_TEMPLATE
    );

    echo "\n";
    printColor("正在调用AI生成试题...", 'blue');

    // 6. 调用AI（重试机制）
    $retryCount = 0;
    $maxRetries = 3;
    $questions = null;

    while ($retryCount < $maxRetries) {
        try {
            $aiClient = new AIClient();
            $result = $aiClient->generateJson($prompt);

            if ($result === null) {
                throw new Exception("AI返回了空数据");
            }

            // 验证JSON格式
            $validation = validateQuestionJson($result, $typeId);
            if (!$validation['valid']) {
                throw new Exception("JSON验证失败: " . $validation['error']);
            }

            $questions = $result['questions'];
            break;
        } catch (Exception $e) {
            $retryCount++;
            if ($retryCount < $maxRetries) {
                printColor("第{$retryCount}次尝试失败，正在重试...", 'yellow');
                sleep(2); // 等待2秒后重试
            } else {
                printColor("生成失败（已重试{$maxRetries}次）: " . $e->getMessage(), 'red');
            }
        }
    }

    if ($questions === null) {
        printColor("放弃本次生成，请重新开始", 'red');
        continue;
    }

    // 7. 插入数据库
    echo "\n";
    printColor("正在导入试题到数据库...", 'blue');

    $insertedCount = 0;
    $skippedCount = 0;

    try {
        foreach ($questions as $index => $question) {
            insertQuestion($db, $question, $typeId, $pointIds, $insertedCount, $skippedCount);
            
            // 显示进度
            $progress = round((($index + 1) / count($questions)) * 100);
            echo "\r[导入进度] " . str_repeat("█", floor($progress / 5)) . str_repeat("░", 20 - floor($progress / 5)) . " {$progress}% (" . ($index + 1) . "/" . count($questions) . ")";
        }
        echo "\n";
    } catch (Exception $e) {
        printColor("\n导入失败: " . $e->getMessage(), 'red');
        continue;
    }

    // 8. 显示结果
    echo "\n";
    printColor("========================================", 'green');
    printColor("导入完成！", 'green');
    printColor("========================================", 'green');
    printColor("成功导入: {$insertedCount} 道试题", 'green');
    if ($skippedCount > 0) {
        printColor("跳过重复: {$skippedCount} 道试题", 'yellow');
    }

    // 显示试题列表
    echo "\n导入的试题列表：\n";
    foreach ($questions as $index => $question) {
        $questionPreview = mb_substr(strip_tags($question['question']), 0, 50);
        if (mb_strlen($questionPreview) >= 50) {
            $questionPreview .= '...';
        }
        $answer = $question['answer'] ?? 'N/A';
        $difficulty = $question['difficulty'] ?? 1;
        echo "  " . ($index + 1) . ". [难度{$difficulty}] {$questionPreview} (答案: {$answer})\n";
    }

    // 9. 询问是否继续
    echo "\n";
    $continue = getInput("是否继续生成试题？(y=继续, n=退出)", "n");
    if (strtolower($continue) !== 'y') {
        printColor("感谢使用，再见！", 'cyan');
        break;
    }
}