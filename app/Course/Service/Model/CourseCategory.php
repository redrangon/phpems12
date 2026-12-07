<?php

namespace PHPEMS\App\Course\Service\Model;

use PHPEMS\Lib\Rules\Model;

class CourseCategory extends Model
{
    protected static $dbName = 'mysql.default';
    protected static $dbTable = 'course_category'; // 表名
    protected static $primaryKeys = ['catid']; // 主键名

    /**
     * 默认值（不含主键字段）
     * 字符串类型默认值为空字符串 ""
     * 整数类型默认值为 0
     * 可空字段默认值为 null
     */
    protected static $defaultValues = [
        'catlite' => 0,
        'catname' => "",
        'catthumb' => "",
        'caturl' => "",
        'catuseurl' => 0,
        'catparent' => 0,
        'catdes' => ""
    ];

    /**
     * 字段校验规则（不含主键字段）
     * required: 必填（NOT NULL 且无默认值的字段）
     * int: 整数类型
     * float: 浮点数类型
     * string: 字符串类型
     * date: 日期类型
     */
    protected static $rules = [
        'catlite' => 'integer',
        'catname' => 'required|string',
        'catthumb' => 'string',
        'caturl' => 'string',
        'catuseurl' => 'integer',
        'catparent' => 'integer',
        'catdes' => 'string'
    ];

    /**
     * 字段校验规则失败后的提示信息
     */
    protected static $ruleMessages = [
        'catname' => '请填写分类名称'
    ];

    private static function buildTree(array $data, int $parentid = 0, array $visited = []): array
    {
        $tree = [];
        foreach ($data as $item) {
            $id = (int)$item['catid'];
            if (isset($visited[$id])) {
                continue; // 防止环
            }
            if ((int)($item['catparent'] ?? 0) === $parentid) {
                $visited[$id] = true;
                $tmp = ['id' => $id, 'title' => $item['catname']];
                $children = self::buildTree($data, $id, $visited);
                if (!empty($children)) {
                    $tmp['children'] = $children;
                }
                $tree[] = $tmp;
            }
        }
        return $tree;
    }

    public static function getCategoryTree():array
    {
        $categories = static::getQuery()->select(['catid','catname','catparent'])->orderBy('catlite','desc')->orderBy('catid','desc')->get();
        return self::buildTree($categories,0);
    }

    /**
     * 给分类列表逐行附加 contentcount（该分类及子孙下已发布内容数）
     */
    public static function withContentCount(array $cats): array
    {
        if (empty($cats)) {
            return $cats;
        }
        $tree = self::getCategoryTree();
        foreach ($cats as &$row) {
            $ids = self::getAllDescendantIds($tree, (int)$row['catid']);
            $ids[] = (int)$row['catid'];
            $row['contentcount'] = intval(Content::getQuery()
                ->where('contentstatus', 1)
                ->whereIn('contentcatid', $ids)
                ->count());
        }
        unset($row);
        return $cats;
    }

    /**
     * 自根到自身的分类祖先链（限深防环）
     * $path = [];
     * if (findPathToId($tree, 12, $path)) {
     *      print_r($path);
     * }
    */
    static function findPathToId(array $tree, $targetId, array &$path = []): bool
    {
        foreach ($tree as $node) {
            $path[] = ['id' => $node['id'], 'title' => $node['title']];   // 只存需要的字段
            if ((string)$node['id'] === (string)$targetId) {
                return true;
            }
            if (!empty($node['children']) && self::findPathToId($node['children'], $targetId, $path)) {
                return true;
            }
            array_pop($path);   // 回溯
        }
        return false;
    }


    /**
     * 1. 获取目标节点下的【直接子节点】ID 数组
     * @param array $tree 树形数据
     * @param int $targetId 目标节点 ID
     * @return array
     */
    static public function getChildIds(array $tree, int $targetId): array
    {
        foreach ($tree as $node) {
            // 找到目标节点
            if ($node['id'] == $targetId) {
                // 判断是否存在 children 且不为空
                if (!empty($node['children']) && is_array($node['children'])) {
                    // 使用 array_column 快速提取子节点的 id (若字段为 catid，改为 'catid')
                    return array_column($node['children'], 'id');
                }
                return []; // 目标节点没有子节点
            }

            // 如果当前节点有 children，继续向下递归查找
            if (!empty($node['children']) && is_array($node['children'])) {
                $result = self::getChildIds($node['children'], $targetId);
                if (!empty($result)) {
                    return $result;
                }
            }
        }
        return []; // 树中不存在该 ID
    }

    /**
     * 2. 获取目标节点下的【所有子孙节点】ID 数组（包含多层嵌套）
     * @param array $tree 树形数据
     * @param int $targetId 目标节点 ID
     * @return array
     */
    static public function getAllDescendantIds(array $tree, int $targetId): array
    {
        foreach ($tree as $node) {
            if ($node['id'] == $targetId) {
                $result = [];
                // 定义内部递归函数，收集所有子孙节点
                $collect = function($children) use (&$collect, &$result) {
                    foreach ($children as $child) {
                        $result[] = $child['id']; // 若字段为 catid，改为 $child['catid']
                        if (!empty($child['children']) && is_array($child['children'])) {
                            $collect($child['children']);
                        }
                    }
                };

                if (!empty($node['children']) && is_array($node['children'])) {
                    $collect($node['children']);
                }
                return $result;
            }

            if (!empty($node['children']) && is_array($node['children'])) {
                $result = self::getAllDescendantIds($node['children'], $targetId);
                if (!empty($result)) {
                    return $result;
                }
            }
        }
        return [];
    }
}
