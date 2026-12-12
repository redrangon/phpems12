<?php

namespace PHPEMS\App\Exam\Controller\Master;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\RenderService;
use PHPEMS\App\Exam\Service\Model\ExamPaperSession;
use PHPEMS\Lib\Core\Request\Json;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Session extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'force' => 'ForceSave',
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

    public function ForceSave():array
    {
        $sessionId = $this->request->sessionid??null;
        if(!$sessionId)error(['error' => '参数错误！']);
        $session = ExamPaperSession::findBySessionId($sessionId);
        $session->examSessionUserAnswer = json_decode($session->examSessionUserAnswer,true);
        $session->examSessionSetting = json_decode($session->examSessionSetting,true);
        $session->examSessionQuestion = json_decode($session->examSessionQuestion,true);
        $session->examSessionFaceList = json_decode($session->examSessionFaceList,true);
        $result = ExamService::finishExamSession($session);
        return ['ehid' => $result];
    }

    /**
     * 获取数据列表
     */
    public function Data(): array
    {
        $basicId = $this->request->basicId??null;
        if(!$basicId)error(['error' => '错误的参数']);
        $page = $this->request->page??1;
        $limit = $this->request->limit??20;
        $search = $this->request->search??null;
        $query = ExamPaperSession::getQuery()->select(['esid','examsessionid','examsession','examsessionpassport','examsessionstarttime','examsessionip','examsessionclient'])
            ->where('examsessionbasicid', $basicId)
            ->where('examsessiontype',2);
        if($search['passport']??false)$query->where('examsessionpassport',$search['passport']);
        $data = $query->paginate($page,$limit);
        array_walk($data['data'],function(&$item){
            $item['examsessionstarttime'] = RenderService::dateText(intval($item['examsessionstarttime']), 'Y-m-d H:i:s', '');
        });
        return $data;
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Session'
        ];
    }
}
