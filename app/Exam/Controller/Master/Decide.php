<?php

namespace PHPEMS\App\Exam\Controller\Master;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\App\Exam\Service\Model\ExamCategory;
use PHPEMS\App\Exam\Service\Model\ExamPaperSession;
use PHPEMS\App\Exam\Service\Model\History;
use PHPEMS\App\Exam\Service\Model\HistoryDetail;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\App\Exam\Service\Model\Section;
use PHPEMS\App\Member\Service\Model\Member;
use PHPEMS\Lib\AI\AIClient;

use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Decide extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'detail' => 'Detail',
            'decide' => 'Decide',
            'ai' => 'AI'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Tpl']);
        }
        return static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [
            'index' => ['Json']
        ];
        return $outFlows[$action]??[];
    }

    public function AI():array
    {
        $questionString = json_encode([
            'parent' => $this->request->parent??null,
            'question' => $this->request->question??null,
            'questionanswer' => $this->request->questionanswer??null,
            'answer' => $this->request->answer??null,
            'maxscore' => $this->request->maxscore??0,
        ], JSON_UNESCAPED_UNICODE);
        $aiClient = new AIClient();
        $prompt = <<<prompt
你是一个考题的解答专家，请根据考题的描述，给出考题的答案。
JSON格式考题描述：{$questionString}；
其中 parent 为当试题为材料题时的材料内容，没有材料时为null；
question为试题题干；
questionasnwer为标准答案内容；
answer为用户答案；
maxscore为试题总分；
请评判该题得分，得分范围为0-试题总分；
请以“综上所属，该题最后得分为：试题得分”结尾。
prompt;
;
        $result = $aiClient->ask($prompt);
        return [$result];
    }

    public function Decide():array
    {
        $ehId = $this->request->ehid??null;
        $examScore = $this->request->examScore??[];
        if(!$ehId || empty($examScore))error(['error' => '参数错误！']);
        $history = History::find($ehId);
        if(!$history->ehid)error(['error' => '记录不存在']);
        $detail = HistoryDetail::findByEhId($ehId);
        if(!$detail->ehdid)error(['error' => '记录错误']);
        $setting = json_decode($detail->ehdsetting,true)??[];
        $scores = json_decode($detail->ehdscores,true)??[];
        foreach($examScore as $questionid => $score)
        {
            if(isset($setting['questionScore'][$questionid]))
            {
                if($score > $setting['questionScore'][$questionid])$score = $setting['questionScore'][$questionid];
                $scores[$questionid] = $score;
            }
        }
        $detail->ehdscores = json_encode($scores, JSON_UNESCAPED_UNICODE);
        $history->ehscore = array_sum($scores);
        if($history->ehscore >= $setting['passMark'])
        {
            $history->ehispass = 1;
        }
        else $history->ehispass = 0;
        $history->ehteacher = $this->request->getUser()->username;
        $history->ehdecidetime = TIME;
        $history->ehstatus = 1;
        try{
            History::getDB()->transaction(function () use ($detail, $history) {
                $detail->save();
                $history->save();
            });
            return [];
        }catch (\Exception $e)
        {
            error(['error' => '保存失败']);
        }
    }

    /**
     * 获取数据列表
     */
    public function Data():array
    {
        $query = \PHPEMS\App\Exam\Service\Model\History::getQuery()->orderBy('ehid', 'DESC');
        $page = $this->request->page ?? 1;
        $limit = $this->request->limit ?? 20;
        $basicId = $this->request->basicId??null;
        $query->where('ehbasicid', $basicId);
        $query->where('ehstatus', 0);
        $search = $this->request->search;
        if($search) {
            $query = $this->buildSearchQuery($query,$search);
        }
        $histories = $query->paginate($page, $limit);
        $passports = [];
        foreach($histories['data'] as $item) {
            $passports[] = $item['ehpassport'];
        }
        $passports = array_unique($passports);
        $data = Member::getQuery()->select(['mpassport','mname'])
            ->whereIn('mpassport', $passports)->get();
        $members = [];
        foreach($data as $item) {
            $members[$item['mpassport']] = $item;
        }
        if($histories['total'] > 0) {
            array_walk($histories['data'], function (&$item) use ($members){
                $item['ehendtime'] = RenderService::dateText(intval($item['ehendtime']), 'Y-m-d H:i:s', '');
                $item['ehstarttime'] = RenderService::dateText(intval($item['ehstarttime']), 'Y-m-d H:i:s', '');
                $item['ehdecidetime'] = RenderService::dateText(intval($item['ehdecidetime']), 'Y-m-d H:i:s', '');
                $item['typeName'] = RenderService::examTypeName(intval($item['ehtype']));
                $item['mname'] = $members[$item['ehpassport']]['mname']??'';
            });
        }
        return $histories;
    }

    public function Detail():array
    {
        $ehId = $this->request->ehId;
        $history = \PHPEMS\App\Exam\Service\Model\History::find($ehId);
        $detail = HistoryDetail::findByEhId($ehId);
        $detail->ehdscores = json_decode($detail->ehdscores,true);
        $detail->ehdsetting = json_decode($detail->ehdsetting,true);
        $detail->ehdquestion = json_decode($detail->ehdquestion,true);
        $detail->ehdanswer = json_decode($detail->ehdanswer,true);
        $formatedQuestions = [];
        foreach($detail->ehdquestion as $key => $sessionQuestions)
        {
            if(!empty($sessionQuestions['questions']) && is_array($sessionQuestions['questions']))
            {
                $formatedQuestions[$key] = [...$sessionQuestions['questions']];
            }
            if(!empty($sessionQuestions['rowsQuestions']) && is_array($sessionQuestions['rowsQuestions']) )
            {
                $tmp = $sessionQuestions['rowsQuestions'];
                foreach($tmp as $rows)
                {
                    $parent = $rows['question'];
                    foreach($rows['children'] as $index => $question)
                    {
                        $question['parent'] = $parent;
                        $question['childindex'] = $index;
                        $formatedQuestions[$key][] = $question;
                    }
                }
            }
        }
        $detail->ehdquestion = $formatedQuestions;
        $history->detail = $detail->getRaw();
        return $history->getRaw();
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Decide',
        ];
    }
}
