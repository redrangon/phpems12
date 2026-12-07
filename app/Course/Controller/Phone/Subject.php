<?php

namespace PHPEMS\App\Course\Controller\Phone;

use PHPEMS\App\Course\Service\Model\Course as CourseModel;
use PHPEMS\App\Course\Service\Model\CourseMember;
use PHPEMS\App\Course\Service\Model\CoursePrice;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 手机端课程详情：课程信息、套餐、开通状态与课程大纲
 */
class Subject extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth', 'Tpl'];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
        ];
    }

    static public function withFlows($action = 'index'): array
    {
        return self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'): array
    {
        return [];
    }

    public function Index(): array
    {
        $csId = intval($_GET['csId'] ?? 0);
        $subject = [];
        $prices = [];
        $outline = [];
        $lessonCount = 0;
        $my = [
            'opened' => 0,
            'endtime' => 0,
            'endtimeDate' => '',
        ];

        if ($csId) {
            $subject = CourseSubject::find($csId)->getRaw();
            if (!empty($subject['csid'])) {
                $subject['cstime'] = !empty($subject['cstime']) ? date('Y-m-d', intval($subject['cstime'])) : '';
                $prices = CoursePrice::findByCsId($csId);
                $rows = CourseModel::getQuery()
                    ->select(['courseid', 'coursetitle', 'coursemodule', 'coursedirid', 'coursesequence'])
                    ->where('coursecsid', $csId)
                    ->orderBy('coursesequence', 'desc')
                    ->orderBy('courseid', 'asc')
                    ->get();

                $lessonCount = 0;
                $validIds = [];
                foreach ($rows as $row) {
                    $validIds[intval($row['courseid'])] = true;
                    if ((string)$row['coursemodule'] !== 'dir') {
                        $lessonCount++;
                    }
                }

                // 按 coursedirid 递归组装章节树；目录自身不参与课时计数
                $childrenByParent = [];
                foreach ($rows as $row) {
                    $parentId = intval($row['coursedirid']);
                    if ($parentId > 0 && !isset($validIds[$parentId])) {
                        $parentId = 0;
                    }
                    $childrenByParent[$parentId][] = $row;
                }
                $buildOutline = function (int $parentId) use (&$buildOutline, $childrenByParent): array {
                    $nodes = [];
                    foreach ($childrenByParent[$parentId] ?? [] as $row) {
                        $module = (string)$row['coursemodule'];
                        $isDir = $module === 'dir';
                        $children = $isDir ? $buildOutline(intval($row['courseid'])) : [];
                        $nodes[] = [
                            'id' => intval($row['courseid']),
                            'label' => trim((string)$row['coursetitle']),
                            'isDir' => $isDir,
                            'module' => $module,
                            'subtitle' => $isDir ? '' : $this->typeLabel($module),
                            'children' => $children,
                        ];
                    }
                    return $nodes;
                };
                $outline = $buildOutline(0);

                $user = $this->request->getUser();
                if ($user?->userpassport) {
                    $member = CourseMember::findByPassportAndSubjectId($user->userpassport, $csId);
                    if ($member->cmid && intval($member->cmendtime) >= TIME) {
                        $my = [
                            'opened' => 1,
                            'endtime' => intval($member->cmendtime),
                            'endtimeDate' => date('Y-m-d', intval($member->cmendtime)),
                        ];
                    }
                }
            }
        }

        $user = $this->request->getUser();
        $currentUrl = 'index.php/course/phone/subject?csId=' . $csId;

        return [
            'tpl' => 'Subject',
            'data' => [
                'pageTitle' => $subject['cstitle'] ?? '课程详情',
                'metaDescription' => $subject['csdescribe'] ?? '',
                'subject' => $subject,
                'prices' => $prices,
                'outline' => $outline,
                'outlineJson' => json_encode($outline, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT),
                'lessonCount' => $lessonCount,
                'my' => $my,
                'user' => $user ? $user->getRaw() : null,
                'loginRedirect' => urlencode($currentUrl),
                'csId' => $csId,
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
