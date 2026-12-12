<?php

namespace PHPEMS\App\Content\Controller\App;

use PHPEMS\App\Content\Service\Model\ContentCategory;
use PHPEMS\App\Core\Service\Model\App;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Content extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Json'];
    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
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

    /**
     * 详情数据（页面与服务接口共用）：仅返回已审核内容，时间格式化为字符串
     */
    private function buildDetail(int $contentId): array
    {
        if (!$contentId)return [];
        $item = \PHPEMS\App\Content\Service\Model\Content::find($contentId)->getRaw();
        if (!$item || intval($item['contentstatus']) !== 1)return [];
        $item['contentinputtime'] = date('Y-m-d H:i:s', intval($item['contentinputtime']));
        return $item;
    }

    /**
     * 前台详情接口
     */
    public function Item(): array
    {
        return $this->buildDetail(intval($this->request->contentId));
    }

    public function Data(): array
    {
        $page = $this->request->page ?? 1;
        $limit = $this->request->limit ?? 20;
        $catId = $this->request->catId??null;

        $query = \PHPEMS\App\Content\Service\Model\Content::getQuery()->orderBy('contentsequence','desc')->orderBy('contentid', 'DESC');
        $query->where('contentstatus', 1);
        if($catId)
        {
            $catTree = ContentCategory::getCategoryTree();
            $children = ContentCategory::getAllDescendantIds($catTree, $catId);
            $children[] = $catId;
            $query->whereIn('contentcatid', $children);
        }

        $data = $query->paginate($page, $limit);

        if($data['total'] > 0) {
            array_walk($data['data'], function (&$item) {
                $item['contentinputtime'] = date('Y-m-d H:i:s', $item['contentinputtime']);
                if($item['contentmodifytime'] > 0) {
                    $item['contentmodifytime'] = date('Y-m-d H:i:s', $item['contentmodifytime']);
                } else {
                    $item['contentmodifytime'] = '';
                }
            });
        }
        return $data;
    }

    /**
     * 详情页（服务端渲染）：正文由模板输出，支持 contenttemplate 指定模板
     */
    public function Index():array
    {
        $contentId = intval($_GET['contentId'] ?? 0);
        $item = $this->buildDetail($contentId);
        $children = ContentCategory::withContentCount(
            ContentCategory::getQuery()->where('catparent', 0)->orderBy('catlite', 'desc')->get()
        );
        return [
            'tpl' => 'Content',
            'data' => [
                'pageTitle' => $item ? strval($item['contenttitle']) : '内容详情',
                'metaDescription' => $item ? strval($item['contentdescribe']) : '',
                'metaKeywords' => $item ? strval($item['contentkeywords']) : '',
                'item' => $item,
                'children' => $children,
                'totalAll' => array_sum(array_map(fn($c) => intval($c['contentcount']), $children)),
            ]
        ];
    }
}