<?php

namespace PHPEMS\App\Course\Controller\App;

use Exception;
use PHPEMS\App\Course\Service\CourseService;
use PHPEMS\App\Course\Service\Model\CourseLog;
use PHPEMS\App\Course\Service\Model\CourseMember;
use PHPEMS\App\Course\Service\Model\CoursePrice;
use PHPEMS\App\Course\Service\Model\CourseSession;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\App\Member\Service\Model\Member;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Face\FaceProvider;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Course extends Controller implements ControllerInterface
{

    static protected array $publicFlows = ['Auth@user','Course','Json'];
    protected CourseSession $session;
    protected CourseSubject $subject;

    public function __construct(protected RequestInterface $request)
    {
        parent::__construct($this->request);
        $this->session = $this->request->getStore('session');
        $this->subject = $this->request->getStore('subject');

    }

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'subject' => 'Subject',
            'item' => 'Item',
            'finish' => 'Finish',
            'progress' => 'Progress',
            'verify' => 'FaceVerify'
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

    public function FaceVerify(): array
    {
        if(!$this->subject->csfacetime)return ['faceVerify' => 1];
        $user = $this->request->getUser();
        $courseId = $this->request->courseid??null;
        $course = \PHPEMS\App\Course\Service\Model\Course::find($courseId);
        if(!$course->courseid || $course->coursecsid != $this->subject->csid)error(['error' => '课程不存在']);
        $face = $this->faceImage();
        if(!$face)error(['error' => '未上传照片']);
        $member = Member::findByPassport($user->userpassport);
        if(!$member->mphoto || !file_exists($member->mphoto))error(['error' => '用户未认证照片']);
        $source = base64_encode(file_get_contents($member->mphoto));
        if(!FaceProvider::FaceComparison($face,$source))error(['error' => '人脸识别校验失败']);
        $log = CourseLog::findByUserCourse($user->userpassport, $courseId);
        if(!$log->logid)error(['error' => '课程记录不存在']);
        try{
            $faces = $log->logfaces?json_decode($log->logfaces, true):[];
            $faces = is_array($faces)?$faces:[];
            $imagePath = FaceProvider::PreventCheatingAndSave($face,$faces);
            $faces[] = $imagePath;
            $log->logfaces = json_encode($faces, JSON_UNESCAPED_UNICODE);
            $log->save();
        }catch (Exception $e){
            error(['error' => '人脸识别校验失败']);
        }
        $this->session->csnfadtime = TIME;
        $this->session->save();
        // 前端 pe-camera 组件按业务 code === 200 判定验证通过
        return ['code' => 200];
    }

    /**
     * 取出本次请求提交的人脸照片，统一转成 PNG 的 base64（不含 data URL 前缀）
     * 兼容 JSON 里的 base64 字符串与 pe-camera 组件的 multipart 文件上传
     */
    private function faceImage(): ?string
    {
        $face = $this->request->face??null;
        $binary = (string)base64_decode($face,true);
        if($binary === '')error('未检测到图片');
        $image = @imagecreatefromstring($binary);
        if(!$image)error(['error' => '照片格式无法识别，请重新拍照']);
        // 摄像头原始分辨率可能超过校验上限，等比压缩到 640 以内
        $width = imagesx($image);
        $height = imagesy($image);
        $max = 640;
        if(max($width,$height) > $max)
        {
            $scale = $max / max($width,$height);
            $resized = imagescale($image,(int)round($width * $scale),(int)round($height * $scale));
            if($resized)
            {
                imagedestroy($image);
                $image = $resized;
            }
        }
        ob_start();
        imagepng($image);
        $png = (string)ob_get_clean();
        imagedestroy($image);
        return base64_encode($png);
    }

    public function Finish(): array
    {
        $user = $this->request->getUser();
        $courseId = $this->request->courseid??null;
        $course = \PHPEMS\App\Course\Service\Model\Course::find($courseId);
        if(!$course->courseid || $course->coursecsid != $this->subject->csid)error(['error' => '课程不存在']);
        $log = CourseLog::findByUserCourse($user->userpassport, $courseId);
        $changed = false;
        if(!$log->logid)
        {
            $log = CourseLog::fillWithInit([
                'logpassport' => $user->userpassport,
                'logcourseid' => $courseId,
                'logstatus' => 1,
                'logtime' => TIME,
                'logprogress' => 0,
                'logendtime' => TIME
            ]);
            $changed = true;
        }
        elseif(!$log->logstatus)
        {
            $log->logstatus = 1;
            $log->logendtime = TIME;
            $log->logprogress = 0;
            $changed = true;
        }
        elseif(intval($log->logprogress) !== 0)
        {
            $log->logprogress = 0;
            $changed = true;
        }
        if($changed && !$log->save())error(['error' => '保存失败']);
        CourseService::getCourseProgress($user->userpassport,$course->coursecsid);
        return ['msg' => '保存成功'];
    }

    public function Progress(): array
    {
        $user = $this->request->getUser();
        $courseId = $this->request->courseid??null;
        $course = \PHPEMS\App\Course\Service\Model\Course::find($courseId);
        if(!$course->courseid || $course->coursecsid != $this->subject->csid)error(['error' => '课程不存在']);
        $log = CourseLog::findByUserCourse($user->userpassport, $courseId);
        $time = max(0, intval($this->request->time??0));
        if(!$log->logid)$log = CourseLog::fillWithInit([
            'logpassport' => $user->userpassport,
            'logcourseid' => $courseId,
            'logstatus' => 0,
            'logtime' => TIME,
            'logprogress' => $time,
            'logendtime' => 0
        ]);
        else $log->logprogress = $time;
        $log->save();
        // 已完成课时只保留最后播放位置，不再触发实人认证，也不回写完成状态
        if($log->logstatus > 0) return ['msg' => '保存成功'];
        if($this->subject->csfacetime && (TIME - $this->session->csnfadtime > $this->subject->csfacetime * 60))
        {
            return ['faceVerify' => 1];
        }
        return ['msg' => '保存成功'];
    }

    public function Data(): array
    {
        $query = \PHPEMS\App\Course\Service\Model\Course::getQuery()
            ->select(['courseid', 'coursetitle', 'coursemodule', 'coursecsid','coursedirid'])
            ->orderBy('coursesequence', 'desc')
            ->orderBy('courseid', 'DESC');
        $courses = $query->where('coursecsid', $this->subject->csid)->get();
        $ids = [];
        foreach ($courses as $course)
        {
            $ids[] = $course['courseid'];
        }
        $user = $this->request->getUser();
        $logs = CourseLog::findByUserCourses($user->userpassport,$ids);
        $swap = [];
        foreach ($logs as $log)
        {
            $swap[$log['logcourseid']] = $log;
        }
        array_walk($courses, function (&$course) use ($swap) {
            $course['logstatus'] = $swap[$course['courseid']]['logstatus']??0;
            $course['logprogress'] = $swap[$course['courseid']]['logprogress']??0;
        });
        return $courses;
    }

    public function Subject(): array
    {
        return $this->subject->getRaw();
    }

    public function Item():array
    {
        $courseId = $this->request->courseId??null;
        if(!$courseId)return [];
        $course = \PHPEMS\App\Course\Service\Model\Course::find($courseId);
        $user = $this->request->getUser();
        $log = CourseLog::findByUserCourse((string)$user->userpassport, intval($courseId));
        $raw = $course->getRaw();
        $raw['logstatus'] = intval($log->logstatus ?? 0);
        $raw['logprogress'] = intval($log->logprogress ?? 0);
        return $raw;
    }

    public function Index():array
    {
        $csId = $this->subject->csId??null;
        $courseSubject = CourseSubject::find($csId)->getRaw()??[];
        return [
            'tpl' => 'Course',
            'data' => [
                'subject' => $courseSubject,
                'pageTitle' => $courseSubject['cstitle'],
            ]
        ];
    }
}