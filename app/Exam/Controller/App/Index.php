<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamCategory;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth','Tpl'];
    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'data' => ['Auth','Json']
        ];
        return $flows[$action]??self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    public function Data(): array
    {
        $page = max(1, intval($this->request->page ?? 1));
        $limit = intval($this->request->limit ?? 0);
        if($limit < 1)$limit = 10;
        if($limit > 50)$limit = 50;
        $catId = intval($this->request->catId ?? 0);
        $query = Basic::getQuery()->select(['basicid','basic','basicnumber','basicsubjectid','basicthumb','basicdescribe'])->orderBy('basicid', 'DESC');
        if($catId)
        {
            $tree = ExamCategory::getCategoryTree();
            $ids = ExamCategory::getAllDescendantIds($tree, $catId);
            $ids[] = $catId;
            $query->whereIn('basiccatid', $ids);
        }
        $search = $this->request->search;
        if($search) {
            if($search['basicid']??false)$query->where('basicid', $search['basicid']);
            if($search['keyword']??false)$query->where('basic', 'like', '%'.$search['keyword'].'%');
            if($search['basicsubjectid']??false)$query->where('basicsubjectid', $search['basicsubjectid']);
        }
        $data = $query->paginate($page, $limit);
        $data['data'] = ExamService::withBasicExtras($data['data'], true);
        return $data;
    }

    /**
     * 考场列表页（服务端渲染）：侧栏分类 + 祖先面包屑 + 分页列表
     * 页面为 GET 请求，参数从 $_GET 读取（Json 请求类不解析 query）
     */
    public function Index()
    {
        $catId = intval($_GET['catId'] ?? 0);
        $page = max(1, intval($_GET['page'] ?? 1));
        $limit = 10;

        $category = [];
        $query = Basic::getQuery()->select(['basicid','basic','basicnumber','basicsubjectid','basicthumb','basicdescribe'])->orderBy('basicid', 'DESC');
        if ($catId) {
            $tree = ExamCategory::getCategoryTree();
            $ids = ExamCategory::getAllDescendantIds($tree, $catId);
            $ids[] = $catId;
            $query->whereIn('basiccatid', $ids);
            $category = ExamCategory::find($catId)->getRaw();
        }
        $children = ExamService::withBasicCount(
            ExamCategory::getQuery()->where('catparent', $catId)->orderBy('catlite', 'desc')->get()
        );
        $data = $query->paginate($page, $limit);

        return [
            'tpl' => 'Index',
            'data' => [
                'pageTitle' => $category['catname'] ?? '全部考场',
                'metaDescription' => $category['catdes'] ?? '',
                'catId' => intval($category['catid'] ?? 0),
                'catName' => $category['catname'] ?? '全部考场',
                'backCatId' => intval($category['catparent'] ?? 0),
                'children' => $children,
                'totalAll' => $catId ? 0 : intval(Basic::getQuery()->count()),
                'total' => intval($data['total']),
                'rows' => ExamService::withBasicExtras($data['data'], true),
            ]
        ];
    }
}
