<?php

namespace PHPEMS\App\Content\Controller\Phone;

use PHPEMS\App\Content\Service\Model\Content as ContentModel;
use PHPEMS\App\Content\Service\Model\ContentCategory;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 手机端内容详情：正文服务端直出，保留 SEO 所需的标题与摘要
 */
class Content extends Controller implements ControllerInterface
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
        $contentId = intval($_GET['contentId'] ?? 0);
        $item = [];
        $category = [];

        if ($contentId) {
            $item = ContentModel::find($contentId)->getRaw();
            if ($item && intval($item['contentstatus']) === 1) {
                $item['contentinputtime'] = date('Y-m-d', intval($item['contentinputtime']));
                if (!empty($item['contentmodifytime'])) {
                    $item['contentmodifytime'] = date('Y-m-d', intval($item['contentmodifytime']));
                } else {
                    $item['contentmodifytime'] = '';
                }
                if (!empty($item['contentcatid'])) {
                    $category = ContentCategory::find(intval($item['contentcatid']))->getRaw();
                }
                // 站内原文链接统一转为手机端详情，站外链接保持原样
                $item['contentlink'] = str_replace(
                    'index.php/content/app/content',
                    'index.php/content/phone/content',
                    (string)($item['contentlink'] ?? '')
                );
            } else {
                $item = [];
            }
        }

        $catId = intval($category['catid'] ?? 0);

        return [
            'tpl' => 'Content',
            'data' => [
                'pageTitle' => $item ? strval($item['contenttitle']) : '内容详情',
                'metaDescription' => $item ? strval($item['contentdescribe'] ?? '') : '',
                'metaKeywords' => $item ? strval($item['contentkeywords'] ?? '') : '',
                'item' => $item,
                'catId' => $catId,
                'catName' => $category['catname'] ?? '内容资讯',
                'backCatId' => intval($category['catparent'] ?? 0),
                'listUrl' => 'index.php/content/phone' . ($catId ? '?catId=' . $catId : ''),
            ],
        ];
    }
}
