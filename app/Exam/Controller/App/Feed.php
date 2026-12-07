<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\Model\FeedBack;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Feed extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth','Json'];
    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'add' => 'Add'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [];
        return $flows[$action]??self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    public function Data(): array
    {
        return [];
    }

    public function Add(): array
    {
        $user = $this->request->getUser();
        if(!$user->userid)
        {
            error(['error' => '请先登录后再提交反馈', 'code' => 401]);
        }

        $fbType = trim((string)($this->request->fbtype ?? ''));
        $fbContent = trim((string)($this->request->fbcontent ?? ''));
        $fbQuestionId = intval($this->request->fbquestionid ?? 0);

        if($fbQuestionId <= 0 || $fbType === '' || $fbContent === '')
        {
            error(['error' => '错误的参数']);
        }
        if(!in_array($fbType, FeedBack::TYPES, true))
        {
            error(['error' => '反馈类型不正确']);
        }

        $question = Question::find($fbQuestionId);
        if(!$question->questionid)
        {
            error(['error' => '题目不存在或已删除']);
        }

        $data = [
            'fbtype' => $fbType,
            'fbcontent' => $fbContent,
            'fbquestionid' => $fbQuestionId,
            'fbuserid' => $user->userid,
            'fbtime' => TIME,
            'fbstatus' => 0
        ];
        $feed = FeedBack::fillWithInit($data);
        $feed->toValidate();
        $feed->save();
        return ['msg' => '反馈已提交'];
    }

    public function Index():array
    {
        return [];
    }
}