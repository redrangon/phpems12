<?php

namespace PHPEMS\App\Course\Controller\App;

use PHPEMS\App\Core\Service\Model\App;
use PHPEMS\App\Course\Service\CourseService;
use PHPEMS\App\Course\Service\Model\CourseCategory;
use PHPEMS\App\Course\Service\Model\CourseMember;
use PHPEMS\App\Course\Service\Model\CourseSubject;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@handle', 'Tpl'];
    static public function getRoutes():array
    {
        return [
            'index' => 'Index'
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

    /**
     * 课程列表页（服务端渲染）：侧栏子分类 + 祖先面包屑 + 分页列表
     * 页面为 GET 请求，参数从 $_GET 读取（Json 请求类不解析 query）
     */
    public function Index()
    {
        $catId = intval($_GET['catId'] ?? 0);
        $page = max(1, intval($_GET['page'] ?? 1));
        $limit = 12;

        $category = [];
        $query = CourseSubject::getQuery()->orderBy('cssequence','desc')->orderBy('csid','DESC');
        if ($catId) {
            $tree = CourseCategory::getCategoryTree();
            $ids = CourseCategory::getAllDescendantIds($tree, $catId);
            $ids[] = $catId;
            $query->whereIn('cscatid', $ids);
            $category = CourseCategory::find($catId)->getRaw();
        }
        $children = CourseService::withSubjectCount(
            CourseCategory::getQuery()->where('catparent', $catId)->orderBy('catlite', 'desc')->get()
        );
        $data = $query->paginate($page, $limit);

        return [
            'tpl' => 'Index',
            'data' => [
                'pageTitle' => $category['catname'] ?? '全部课程',
                'metaDescription' => $category['catdes'] ?? '',
                'catId' => intval($category['catid'] ?? 0),
                'catName' => $category['catname'] ?? '全部课程',
                'backCatId' => intval($category['catparent'] ?? 0),
                'children' => $children,
                'totalAll' => $catId ? 0 : array_sum(array_map(fn($c) => intval($c['subjectcount']), $children)),
                'rows' => CourseService::withListExtras($data['data']),
                'total' => intval($data['total'] ?? 0),
            ]
        ];
    }
}