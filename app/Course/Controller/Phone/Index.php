<?php

namespace PHPEMS\App\Course\Controller\Phone;

use PHPEMS\App\Course\Service\CourseService;
use PHPEMS\App\Course\Service\Model\CourseCategory;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 手机端课程列表：服务端渲染分类、课程卡片和分页
 */
class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Tpl'];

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
        $catId = intval($_GET['catId'] ?? 0);
        $page = max(1, intval($_GET['page'] ?? 1));
        $limit = 6;

        $category = [];
        $query = CourseSubject::getQuery()
            ->orderBy('cssequence', 'desc')
            ->orderBy('csid', 'desc');

        if ($catId) {
            $tree = CourseCategory::getCategoryTree();
            $ids = CourseCategory::getAllDescendantIds($tree, $catId);
            $ids[] = $catId;
            $query->whereIn('cscatid', $ids);
            $category = CourseCategory::find($catId)->getRaw();
        }

        $children = CourseService::withSubjectCount(
            CourseCategory::getQuery()
                ->where('catparent', $catId)
                ->orderBy('catlite', 'desc')
                ->get()
        );

        $data = $query->paginate($page, $limit);
        $total = intval($data['total'] ?? 0);
        $pages = max(1, (int)ceil($total / $limit));
        $rows = CourseService::withListExtras($data['data']);

        return [
            'tpl' => 'Index',
            'data' => [
                'pageTitle' => $category['catname'] ?? '全部课程',
                'metaDescription' => $category['catdes'] ?? 'PHPEMS 在线课程',
                'catId' => intval($category['catid'] ?? 0),
                'catName' => $category['catname'] ?? '全部课程',
                'backCatId' => intval($category['catparent'] ?? 0),
                'children' => $children,
                'totalAll' => $catId ? 0 : intval(CourseSubject::getQuery()->count()),
                'rows' => $rows,
                'total' => $total,
                'page' => $page,
                'pages' => $pages,
                'prevPage' => max(1, $page - 1),
                'nextPage' => min($pages, $page + 1),
                'listUrl' => 'index.php/course/phone',
            ],
        ];
    }
}
