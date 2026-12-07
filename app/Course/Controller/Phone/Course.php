<?php

namespace PHPEMS\App\Course\Controller\Phone;

use PHPEMS\App\Course\Service\Model\Course as CourseModel;
use PHPEMS\App\Course\Service\Model\CourseLog;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\Lib\Core\Request\RequestInterface;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 手机端课程学习页。
 * 课程目录服务端直出，课时内容由 course/app/course/item 异步读取，
 * 视频播放进度仍复用桌面端 course/app/course/progress、finish 接口。
 */
class Course extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth', 'Course', 'Tpl'];
    protected CourseSubject $subject;

    public function __construct(protected RequestInterface $request)
    {
        parent::__construct($this->request);
        $this->subject = $this->request->getStore('subject');
    }

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
        ];
    }

    static public function withFlows($action = 'index'): array
    {
        return ['Auth', 'Course', 'Tpl'];
    }

    static public function withOutFlows($action = 'index'): array
    {
        return ['Json'];
    }

    public function Index(): array
    {
        $subject = $this->subject;
        $user = $this->request->getUser();
        $rows = CourseModel::getQuery()
            ->select([
                'courseid', 'coursetitle', 'coursemodule', 'coursecsid', 'coursedirid',
                'coursethumb', 'coursesequence', 'coursedescribe', 'coursepath',
            ])
            ->where('coursecsid', intval($subject->csid))
            ->orderBy('coursesequence', 'desc')
            ->orderBy('courseid', 'ASC')
            ->get();

        $courseIds = [];
        foreach ($rows as $row) {
            if (intval($row['coursemodule'] === 'dir' ? 0 : $row['courseid'])) {
                $courseIds[] = intval($row['courseid']);
            }
        }

        $logs = [];
        if ($courseIds) {
            foreach (CourseLog::findByUserCourses((string)$user->userpassport, $courseIds) as $log) {
                $logs[intval($log['logcourseid'])] = $log;
            }
        }

        $lessons = [];
        foreach ($rows as $row) {
            $id = intval($row['courseid']);
            $isDir = (string)$row['coursemodule'] === 'dir';
            $row['is_dir'] = $isDir;
            $row['courseid'] = $id;
            $row['coursedirid'] = intval($row['coursedirid']);
            $row['logstatus'] = intval($logs[$id]['logstatus'] ?? 0);
            $row['logprogress'] = intval($logs[$id]['logprogress'] ?? 0);
            $row['typeLabel'] = $this->typeLabel((string)$row['coursemodule']);
            if (!$isDir) {
                $lessons[] = $row;
            }
        }

        $activeId = intval($_GET['courseId'] ?? 0);
        $active = null;
        foreach ($lessons as $lesson) {
            if ($lesson['courseid'] === $activeId) {
                $active = $lesson;
                break;
            }
        }
        if (!$active && $lessons) {
            $active = $lessons[0];
        }

        // 目录按文件夹分组；没有文件夹的课时归到“课程内容”
        $sections = [];
        $dirTitles = [];
        foreach ($rows as $row) {
            if ((string)$row['coursemodule'] === 'dir') {
                $dirTitles[$row['courseid']] = (string)$row['coursetitle'];
            }
        }
        foreach ($lessons as $lesson) {
            $dirId = $lesson['coursedirid'];
            if (!isset($sections[$dirId])) {
                $sections[$dirId] = [
                    'id' => $dirId,
                    'title' => $dirId > 0 ? ($dirTitles[$dirId] ?? '课程内容') : '课程内容',
                    'lessons' => [],
                ];
            }
            $sections[$dirId]['lessons'][] = $lesson;
        }

        $doneCount = 0;
        foreach ($lessons as $lesson) {
            if ($lesson['logstatus'] > 0) {
                $doneCount++;
            }
        }

        $outline = [];
        foreach ($sections as $section) {
            $sectionDone = 0;
            $sectionLessons = [];
            foreach ($section['lessons'] as $lesson) {
                if ($lesson['logstatus'] > 0) {
                    $sectionDone++;
                }
                $sectionLessons[] = [
                    'id' => intval($lesson['courseid']),
                    'label' => (string)$lesson['coursetitle'],
                    'isDir' => false,
                    'subtitle' => intval($lesson['logstatus']) > 0 ? '已学完' : (string)$lesson['typeLabel'],
                ];
            }
            $outline[] = [
                'id' => 'section-' . intval($section['id']),
                'label' => (string)$section['title'],
                'isDir' => true,
                'progress' => [
                    'done' => $sectionDone,
                    'total' => count($sectionLessons),
                ],
                'children' => $sectionLessons,
            ];
        }

        $subjectRaw = $subject->getRaw();
        $faceMode = intval($subjectRaw['csfacetime'] ?? 0) > 0;
        $noSeek = intval($subjectRaw['csprogress'] ?? 0) === 1;

        return [
            'tpl' => 'Course',
            'data' => [
                'pageTitle' => $subject->cstitle . ' - 课程学习',
                'metaDescription' => (string)$subject->csdescribe,
                'subject' => $subjectRaw,
                'active' => $active,
                'faceMode' => $faceMode,
                'noSeek' => $noSeek,
                'lessonCount' => count($lessons),
                'doneCount' => $doneCount,
                'outline' => $outline,
                'outlineJson' => json_encode($outline, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT),
            ],
        ];
    }

    private function typeLabel(string $module): string
    {
        return match ($module) {
            'video' => '视频',
            'md' => '图文',
            'html' => '图文',
            default => '内容',
        };
    }
}
