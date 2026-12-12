<?php

namespace PHPEMS\App\Content\Controller\App;

use PHPEMS\App\Content\Service\Model\Content;
use PHPEMS\App\Content\Service\Model\ContentCategory;
use PHPEMS\App\Core\Service\Model\App;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Json'];
    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'bread' => 'Bread',
            'item' => 'Item'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Auth@handle','Tpl']);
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

    public function Data(): array
    {
        $catId = intval($this->request->catId);
        $data = ContentCategory::getQuery()->where('catparent',$catId)->orderBy('catlite','desc')->get();
        return ContentCategory::withContentCount($data);
    }

    public function Bread():array
    {
        $catId = intval($this->request->catId);
        if(!$catId)return [];
        $tree = ContentCategory::getCategoryTree();
        $path = [];
        ContentCategory::findPathToId($tree,$catId,$path);
        return $path;
    }

    public function Item():array
    {
        $catId = intval($this->request->catId);
        if(!$catId)return [];
        $category = ContentCategory::find($catId);
        $category = $category->getRaw();
        return $category??[];
    }

    /**
     * 分类列表页（服务端渲染）：侧栏子分类 + 祖先面包屑 + 分页列表
     * 页面为 GET 请求，参数从 $_GET 读取（Json 请求类不解析 query）
     */
    public function Index():array
    {
        $catId = intval($_GET['catId'] ?? 0);
        $page = max(1, intval($_GET['page'] ?? 1));
        $limit = 10;
        $category = [];
        $query = Content::getQuery()
            ->select(['contentid','contenttitle','contentthumb','contentdescribe','contentinputtime','contentview','contentusername','contentcatid','contentlink'])
            ->where('contentstatus', 1)
            ->orderBy('contentsequence', 'desc')
            ->orderBy('contentid', 'desc');
        if ($catId) {
            $tree = ContentCategory::getCategoryTree();
            $ids = ContentCategory::getAllDescendantIds($tree, $catId);
            $ids[] = $catId;
            $query->whereIn('contentcatid', $ids);
            $category = ContentCategory::find($catId)->getRaw();
        }
        $children = ContentCategory::withContentCount(
            ContentCategory::getQuery()->where('catparent', $catId)->orderBy('catlite', 'desc')->get()
        );
        $data = $query->paginate($page, $limit);
        if($data['total'] > 0) {
            array_walk($data['data'], function (&$item) {
                $item['contentinputtime'] = date('Y-m-d H:i:s', $item['contentinputtime']);
            });
        }
        return [
            'tpl' => 'Index',
            'data' => [
                'pageTitle' => $category['catname']??'全部内容',
                'metaDescription' => $category['catdes']??'',
                'catId' => $category['catid']??0,
                'catName' => $category['catname']??'全部内容',
                'backCatId' => intval($category['catparent']??0),
                'children' => $children,
                'totalAll' => $catId ? 0 : array_sum(array_map(fn($c) => intval($c['contentcount']), $children)),
                'rows' => $data['data'],
            ]
        ];
    }
}