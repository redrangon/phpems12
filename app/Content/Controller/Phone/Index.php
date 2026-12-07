<?php

namespace PHPEMS\App\Content\Controller\Phone;

use PHPEMS\App\Content\Service\Model\Content;
use PHPEMS\App\Content\Service\Model\ContentCategory;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 手机端内容列表：服务端渲染分类、列表和分页，减少首屏 JS 依赖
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
        $limit = 8;

        $category = [];
        $query = Content::getQuery()
            ->select([
                'contentid',
                'contenttitle',
                'contentthumb',
                'contentdescribe',
                'contentinputtime',
                'contentview',
                'contentusername',
                'contentcatid',
                'contentlink',
            ])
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
            ContentCategory::getQuery()
                ->where('catparent', $catId)
                ->orderBy('catlite', 'desc')
                ->get()
        );

        $data = $query->paginate($page, $limit);
        $total = intval($data['total'] ?? 0);
        $pages = max(1, (int)ceil($total / $limit));

        if ($total > 0) {
            array_walk($data['data'], function (&$item) {
                $item['contentinputtime'] = date('Y-m-d', intval($item['contentinputtime']));
                // 站内内容链接统一转为手机端详情，站外链接保持原样
                $item['contentlink'] = str_replace(
                    'index.php/content/app/content',
                    'index.php/content/phone/content',
                    (string)($item['contentlink'] ?? '')
                );
            });
        }

        return [
            'tpl' => 'Index',
            'data' => [
                'pageTitle' => $category['catname'] ?? '内容资讯',
                'metaDescription' => $category['catdes'] ?? 'PHPEMS 内容资讯',
                'catId' => intval($category['catid'] ?? 0),
                'catName' => $category['catname'] ?? '全部内容',
                'backCatId' => intval($category['catparent'] ?? 0),
                'children' => $children,
                'totalAll' => $catId ? 0 : intval(Content::getQuery()->where('contentstatus', 1)->count()),
                'rows' => $data['data'],
                'total' => $total,
                'page' => $page,
                'pages' => $pages,
                'prevPage' => max(1, $page - 1),
                'nextPage' => min($pages, $page + 1),
                'listUrl' => 'index.php/content/phone',
            ],
        ];
    }
}
