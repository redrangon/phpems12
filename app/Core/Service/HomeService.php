<?php

namespace PHPEMS\App\Core\Service;

use PHPEMS\App\Content\Service\Model\Content;
use PHPEMS\App\Content\Service\Model\ContentCategory;
use PHPEMS\App\Course\Service\CourseService;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;

class HomeService
{
    /**
     * 首页数据：桌面端和手机端共用同一份查询与 SEO 数据。
     */
    public static function getHomeData(): array
    {
        $categoryMap = [];
        foreach (ContentCategory::getQuery()->select(['catid', 'catname'])->get() as $category) {
            $categoryMap[intval($category['catid'])] = (string)$category['catname'];
        }

        $contents = Content::getQuery()
            ->select(['contentid', 'contenttitle', 'contentthumb', 'contentdescribe', 'contentinputtime', 'contentview', 'contentcatid', 'contentlink'])
            ->where('contentstatus', 1)
            ->orderBy('contentinputtime', 'desc')
            ->orderBy('contentid', 'desc')
            ->limit(9)
            ->get();

        $news = [];
        foreach ($contents as $row) {
            $time = intval($row['contentinputtime']);
            $news[] = [
                'id' => intval($row['contentid']),
                'title' => (string)$row['contenttitle'],
                'thumb' => (string)$row['contentthumb'],
                'summary' => trim((string)$row['contentdescribe']),
                'catName' => $categoryMap[intval($row['contentcatid'])] ?? '资讯',
                'view' => intval($row['contentview'] ?? 0),
                'date' => $time ? date('Y-m-d', $time) : '',
                'dateIso' => $time ? date('c', $time) : ''
            ];
        }
        $featured = $news ? array_shift($news) : null;

        $courses = CourseService::withListExtras(
            CourseSubject::getQuery()
                ->select(['csid', 'cstitle', 'csthumb', 'csdescribe', 'csnumber', 'cstime', 'cscatid'])
                ->orderBy('cstime', 'desc')
                ->orderBy('csid', 'desc')
                ->limit(8)
                ->get()
        );

        $exams = ExamService::withBasicExtras(
            Basic::getQuery()
                ->select(['basicid', 'basic', 'basicnumber', 'basicsubjectid', 'basicthumb', 'basicdescribe'])
                ->orderBy('basicid', 'desc')
                ->limit(8)
                ->get(),
            true
        );

        return [
            'pageTitle' => '首页 - PHPEMS 在线模拟考试系统',
            'metaDescription' => 'PHPEMS 在线模拟考试系统，提供最新资讯、全真模拟考场和在线课程，支持在线练习、正式考试与成绩分析。',
            'metaKeywords' => '在线考试,模拟考试,在线课程,试题库,PHPEMS',
            'heroTitle' => 'PHPEMS 12',
            'heroSubtitle' => '自学从这里开始：看资讯、进考场、学课程，一站式在线学习与测评。',
            'featured' => $featured,
            'news' => $news,
            'exams' => $exams,
            'courses' => $courses,
        ];
    }
}
