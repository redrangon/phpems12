<?php

namespace PHPEMS\App\Course\Service;

use PHPEMS\App\Course\Service\Model\Course;
use PHPEMS\App\Course\Service\Model\CourseCategory;
use PHPEMS\App\Course\Service\Model\CourseLog;
use PHPEMS\App\Course\Service\Model\CourseMember;
use PHPEMS\App\Course\Service\Model\CoursePrice;
use PHPEMS\App\Course\Service\Model\CourseProgress;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\Lib\DataBase\QueryBuilder;

class CourseService
{
    /**
     * 给分类列表逐行附加 subjectcount（该分类及子孙下的课程数量）
     * 注意：不要改用 CourseCategory::withContentCount()，那是从内容模块照搬的方法，
     * 内部引用了未导入的 Content 类，且统计口径是文章数而非课程数。
     */
    public static function withSubjectCount(array $cats): array
    {
        if (empty($cats)) {
            return $cats;
        }
        $tree = CourseCategory::getCategoryTree();
        foreach ($cats as &$row) {
            $ids = CourseCategory::getAllDescendantIds($tree, (int)$row['catid']);
            $ids[] = (int)$row['catid'];
            $row['subjectcount'] = intval(CourseSubject::getQuery()
                ->whereIn('cscatid', $ids)
                ->count());
        }
        unset($row);
        return $cats;
    }

    /**
     * 给课程（科目）列表逐行附加最低价、课时数，并格式化开课日期
     * 列表接口与模板首屏共用，保证异步翻页与首屏直出的字段完全一致
     */
    public static function withListExtras(array $rows): array
    {
        if (empty($rows)) {
            return $rows;
        }
        $ids = array_column($rows, 'csid');
        $priceMap = [];
        foreach (CoursePrice::getQuery()->select(['cpcsid','MIN(cpamount) AS minprice'])->whereIn('cpcsid', $ids)->groupBy('cpcsid')->get() as $p)
        {
            $priceMap[$p['cpcsid']] = intval($p['minprice']);
        }
        $lessonMap = [];
        foreach (Course::getQuery()->select(['coursecsid','COUNT(*) AS lessoncount'])->where('coursemodule','!=','dir')->whereIn('coursecsid', $ids)->groupBy('coursecsid')->get() as $l)
        {
            $lessonMap[$l['coursecsid']] = intval($l['lessoncount']);
        }
        foreach ($rows as &$item)
        {
            $item['cstime'] = date('Y-m-d', intval($item['cstime']));
            $item['minprice'] = $priceMap[$item['csid']] ?? null;
            $item['lessoncount'] = $lessonMap[$item['csid']] ?? 0;
        }
        unset($item);
        return $rows;
    }

    public static function getCourseLogQueryWithCourse():QueryBuilder
    {
        $logTable = CourseLog::getTableName();
        $courseKey = Course::getPrimaryKey();
        return Course::getQuery()->leftJoin($logTable, 'logcourseid', '=', $courseKey);
    }

    public static function getCourseSubjectQueryWithMember():QueryBuilder
    {
        $memberTable = CourseMember::getTableName();
        $subjectKey = CourseSubject::getPrimaryKey();
        return CourseSubject::getQuery()->join($memberTable, 'cmcsid', '=', $subjectKey);
    }

    public static function getCourseProgress(string $passport, int $csId):void
    {
        $progress = CourseProgress::findByPassportWithCourseId($passport,$csId);
        if(!$progress->pcpStatus)
        {
            if(!$progress->pcpId)$progress = CourseProgress::fillWithInit([
                'cpcsid' => $csId,
                'cppassport' => $passport,
                'cpstatus' => 0
            ]);
            $courseNumber = Course::getQuery()->where('coursecsid',$csId)
                ->where('coursemodule','!=','dir')
                ->count();
            $finishNumber = self::getCourseLogQueryWithCourse()->where('coursecsid',$csId)
                ->where('logpassport',$passport)
                ->where('logstatus',1)
                ->count();
            if($courseNumber)
            {
                if($finishNumber >= $courseNumber)
                {
                    $progress->cpStatus = 1;
                    $progress->save();
                }
                else
                {
                    if(!$progress->cpId)$progress->save();
                }
            }
        }
    }
}