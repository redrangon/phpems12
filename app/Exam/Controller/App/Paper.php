<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamPaperSession;
use PHPEMS\App\Exam\Service\Model\QuestionType;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\Lib\Auth\Auth;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 答题页：只负责装载试卷会话数据并直出模板
 * 抽卷、保存作答、计时、交卷、人脸校验等实际操作全部在 Session 控制器中
 */
class Paper extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth', 'Tpl'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        return static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        return [];
    }

    /**
     * 答题页（服务端直出）：考生信息 + 答题卡 + 全部题目
     * sessionId 由抽卷接口返回，只允许进入本人且令牌有效的试卷会话
     */
    public function Index():array
    {
        $user = $this->request->getUser();
        $sessionId = trim((string)($_GET['sessionId'] ?? ''));
        $error = '';
        $session = new ExamPaperSession([]);
        if($sessionId === '')
        {
            $error = '缺少考试参数，请从考场页重新开始考试';
        }
        else
        {
            $session = ExamPaperSession::findBySessionId($sessionId);
            if(!$session->esid)
            {
                $error = '考试会话不存在或已结束，请重新开始考试';
            }
            elseif((string)$session->examSessionPassport !== (string)($user?->userpassport ?? ''))
            {
                $error = '只能进入本人的考试会话';
            }
            else
            {
                // 会话令牌与当前登录态绑定，令牌失效时不允许继续作答
                $token = md5((string)$session->examSessionId . '-' . Auth::getSessionSalt());
                if($token !== (string)$session->examSessionToken)
                {
                    $error = '考试会话已失效，请重新开始考试';
                }
            }
        }

        $basic = new Basic([]);
        $exam = '';
        $answer = [];
        if(!$error)
        {
            $basic = Basic::find(intval($session->examSessionBasicId));
            if(!$basic->basicid)
            {
                $error = '考场不存在或已关闭，请联系管理员';
            }
            else
            {
                $basic->basicexam = json_decode((string)$basic->basicexam, true) ?: [];
                $basic->basicpoint = json_decode((string)$basic->basicpoint, true) ?: [];
                $exam = (string)$session->examSession;
                $answer = $this->buildAnswer($session, $basic);
            }
        }

        return [
            'tpl' => 'Paper',
            'data' => [
                'pageTitle' => $error ? '答题' : ($exam ?: '答题'),
                'metaDescription' => $error ? '' : (string)($basic->basicdescribe ?? ''),
                'error' => $error,
                'sessionId' => $sessionId,
                'userName' => $userName = (string)($user?->username ?? ''),
                'userInitial' => $userName === '' ? '考' : mb_substr($userName, 0, 1),
                'passport' => (string)($user?->userpassport ?? ''),
                'basic' => [
                    'basicid' => intval($basic->basicid ?? 0),
                    'basic' => (string)($basic->basic ?? ''),
                ],
                'exam' => $exam,
                'remaining' => intval($answer['remaining'] ?? 0),
                'paper' => $answer['paper'] ?? [],
                'model' => intval($answer['model'] ?? 0),
                'formal' => (bool)($answer['formal'] ?? false),
                'faceRequired' => (bool)($answer['faceRequired'] ?? false),
                'faceInterval' => intval($answer['faceInterval'] ?? 0),
                'screenNumber' => intval($answer['screenNumber'] ?? 0),
                'totalNumber' => intval($answer['totalNumber'] ?? 0),
                'answeredNumber' => intval($answer['answeredNumber'] ?? 0),
                // 1 = 一页一题，0 = 整页显示（模拟看 autotemplate，正式看 selftemplate）
                'displayMode' => intval($answer['displayMode'] ?? 0),
                'groups' => $answer['groups'] ?? [],
                'answersJson' => (string)($answer['answersJson'] ?? '{}'),
                'signsJson' => (string)($answer['signsJson'] ?? '{}'),
            ]
        ];
    }

    /**
     * 组装答题页所需的全部数据：题面 / 选项 / 已答答案 / 标记 / 倒计时基线
     */
    private function buildAnswer(ExamPaperSession $session, Basic $basic): array
    {
        $setting = json_decode((string)$session->examSessionSetting, true) ?: [];
        $groupsRaw = json_decode((string)$session->examSessionQuestion, true) ?: [];
        $answers = json_decode((string)$session->examSessionUserAnswer, true) ?: [];
        $signs = json_decode((string)$session->examSessionSign, true) ?: [];
        // 历史数据里多选题答案可能是数组，统一压成字符串参与选项回显
        $normalized = [];
        foreach((array)$answers as $questionId => $value)
        {
            $normalized[intval($questionId)] = is_array($value) ? implode('', $value) : (string)$value;
        }
        $answers = $normalized;

        $types = $this->typeMeta();
        $sort = array_map('intval', (array)($setting['questionTypeSort'] ?? []));
        foreach(array_keys($groupsRaw) as $typeId)
        {
            if(!in_array(intval($typeId), $sort, true))$sort[] = intval($typeId);
        }

        $ordinals = [1 => '一', 2 => '二', 3 => '三', 4 => '四', 5 => '五', 6 => '六', 7 => '七', 8 => '八'];
        $groups = [];
        $no = 0;
        foreach($sort as $typeId)
        {
            $group = (array)($groupsRaw[$typeId] ?? []);
            $groupTypeName = $types[$typeId]['name'] ?? ('题型' . $typeId);
            $items = [];

            // 独立题目
            foreach((array)($group['questions'] ?? []) as $raw)
            {
                $items[] = $this->buildItem($raw, $typeId, $types, $answers, $signs, $no, '');
            }
            // 材料题：父题只作材料展示，逐个子题作答
            foreach((array)($group['rowsQuestions'] ?? []) as $rows)
            {
                $parent = (string)($rows['question'] ?? '');
                $children = (array)($rows['children'] ?? []);
                if(!$parent || !$children)continue;
                foreach($children as $child)
                {
                    $items[] = $this->buildItem((array)$child, $typeId, $types, $answers, $signs, $no, $parent);
                }
            }
            if(!$items)continue;
            // 分组标题使用题目真实题型，不把材料父题单独命名为「材料题」
            $actualTypeNames = [];
            foreach($items as $item)
            {
                $itemTypeName = (string)($item['typeName'] ?? '');
                if($itemTypeName !== '' && !in_array($itemTypeName, $actualTypeNames, true))$actualTypeNames[] = $itemTypeName;
            }
            if($actualTypeNames)$groupTypeName = implode('、', $actualTypeNames);

            $dots = [];
            foreach($items as $item)
            {
                $dots[] = [
                    'no' => $item['no'],
                    // index 用于一页一题翻题，取全局题号保证跨分组连续
                    'index' => intval($item['no']) - 1,
                    'id' => $item['id'],
                    'answered' => $item['answered'],
                    'flagged' => $item['flagged'],
                ];
            }
            $groupTitle = ($ordinals[count($groups) + 1] ?? (count($groups) + 1)) . '、' . $groupTypeName;
            $groups[] = [
                'title' => $groupTitle,
                'typeName' => $groupTypeName,
                'count' => count($items),
                'dots' => $dots,
                'questions' => $items,
            ];
        }

        $totalTime = intval($setting['totalTime'] ?? 0);
        $startTime = intval($session->examSessionStartTime);
        $remaining = max(0, $totalTime * 60 - max(0, TIME - $startTime));
        $basicexam = (array)($basic->basicexam ?? []);
        $model = intval($basicexam['model'] ?? 0);
        $formal = $model === 2;
        $faceInterval = intval($basic->basicfacetime ?? 0);
        $examType = intval($session->examSessionType);
        // 试卷展示方式由考场配置决定：模拟考试 autotemplate、正式考试 selftemplate，1 为一页一题
        $displayMode = $formal
            ? intval($basicexam['selftemplate'] ?? 0)
            : intval($basicexam['autotemplate'] ?? 0);
        $displayMode = $displayMode === 1 ? 1 : 0;

        $answeredNumber = 0;
        $validIds = [];
        foreach($groups as $group)
        {
            foreach($group['questions'] as $item)
            {
                $validIds[$item['id']] = true;
                if($item['answered'])$answeredNumber++;
            }
        }

        // 仅保留会话里真实存在的题目 id，避免脏数据回写
        $answerOut = [];
        $signOut = [];
        foreach($answers as $questionId => $value)
        {
            if(isset($validIds[intval($questionId)]))$answerOut[intval($questionId)] = (string)$value;
        }
        foreach((array)$signs as $questionId => $value)
        {
            if(isset($validIds[intval($questionId)]) && trim((string)$value) !== '')$signOut[intval($questionId)] = (string)$value;
        }

        return [
            'model' => $model,
            'formal' => $formal,
            // 正式考试且配置了实人认证间隔时需要定时人脸校验
            'faceRequired' => $formal && $faceInterval > 0,
            'faceInterval' => $faceInterval,
            // 切屏检测次数只在正式考试生效
            'screenNumber' => $formal ? intval($basicexam['screennumber'] ?? 0) : 0,
            'remaining' => $remaining,
            'displayMode' => $displayMode,
            'paper' => [
                'exam' => (string)$session->examSession,
                'totalScore' => RenderService::numberText((float)($setting['totalScore'] ?? 0)),
                'passMark' => RenderService::numberText((float)($setting['passMark'] ?? 0)),
                'totalTime' => $totalTime,
                'typeName' => RenderService::paperTypeName($examType),
                'typeLabel' => RenderService::examTypeName($formal ? 2 : 1),
            ],
            'totalNumber' => $no,
            'answeredNumber' => $answeredNumber,
            'groups' => $groups,
            'answersJson' => json_encode($answerOut, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP),
            'signsJson' => json_encode($signOut, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP),
        ];
    }

    /**
     * 单题数据：题面、材料、选项、已答答案、标记状态
     */
    private function buildItem(array $raw, int $groupTypeId, array $types, array $answers, array $signs, int &$no, string $parent): array
    {
        $no++;
        $id = intval($raw['questionid'] ?? 0);
        $typeId = intval($raw['questiontype'] ?? 0) ?: $groupTypeId;
        $typeName = $types[$typeId]['name'] ?? ($types[$groupTypeId]['name'] ?? ('题型' . $typeId));
        $content = trim((string)($raw['question'] ?? ''));
        $options = RenderService::optionList($raw['questionhtml'] ?? []);
        $mode = $this->answerMode($typeId, $types, $options);
        $answer = (string)($answers[$id] ?? '');
        $letters = strtoupper((string)preg_replace('/[^A-Za-z]/', '', $answer));

        $optionList = [];
        foreach($options as $option)
        {
            $optionList[] = [
                'letter' => $option['value'],
                'text' => $option['text'],
                'selected' => $letters !== '' && str_contains($letters, $option['value']),
            ];
        }

        return [
            'no' => $no,
            'index' => $no - 1,
            'id' => $id,
            'typeId' => $typeId,
            'typeName' => $typeName,
            'tagClass' => RenderService::typeTagClass($typeId),
            'mode' => $mode,
            'isChoice' => $mode !== 'text' && $optionList,
            'isMulti' => $mode === 'multi',
            'contentHtml' => nl2br(e($content)),
            'hasParent' => $parent !== '',
            'parentHtml' => $parent !== '' ? nl2br(e($parent)) : '',
            'options' => $optionList,
            'answer' => $answer,
            'answered' => trim($answer) !== '',
            'flagged' => trim((string)($signs[$id] ?? '')) !== '',
        ];
    }

    /**
     * 作答方式：选择型按题型定义区分单选 / 多选，主观题走文本输入
     */
    private function answerMode(int $typeId, array $types, array $options): string
    {
        $choice = intval($types[$typeId]['choice'] ?? 0);
        if($choice === 2 || $choice === 3)return 'multi';
        if($choice >= 5)return 'text';
        if($choice >= 1)return 'single';
        return $options ? 'single' : 'text';
    }

    /**
     * 题型 id => 名称 / 选择型编号（1 单选、2 多选、3 不定项、4 判断、5+ 主观）
     */
    private function typeMeta(): array
    {
        $map = [];
        foreach(QuestionType::getQuery()->get() as $row)
        {
            $id = intval($row['questid'] ?? 0);
            $map[$id] = [
                'name' => (string)($row['questype'] ?? ''),
                'choice' => intval($row['questchoice'] ?? 0),
            ];
        }
        return $map;
    }
}
