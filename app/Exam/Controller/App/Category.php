<?php

namespace PHPEMS\App\Exam\Controller\App;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\ExamCategory;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;


class Category extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Json'];
    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'item' => 'Item',
            'bread' => 'Bread',
            'data' => 'Data'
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
     * 分类祖先链：从顶级分类到当前分类，供面包屑使用
     */
    public function Bread():array
    {
        $catId = intval($this->request->catId);
        if(!$catId)return [];
        $tree = ExamCategory::getCategoryTree();
        $path = [];
        ExamCategory::findPathToId($tree,$catId,$path);
        return $path;
    }

    /**
     * 当前分类的直接子分类，并附带「本分类及子孙分类下的考场数量」
     */
    public function Data(): array
    {
        $catId = intval($this->request->catId);
        $data = ExamCategory::getQuery()->where('catparent',$catId)->orderBy('catlite','desc')->get();
        return ExamService::withBasicCount($data);
    }

    public function Item():array
    {
        $catId = intval($this->request->catId);
        if(!$catId)return [];
        $category = ExamCategory::find($catId);
        $category = $category->getRaw();
        return $category??[];
    }

    public function Index():array
    {
        $catId = intval($this->request->catId);
        if(!$catId)return [];
        $category = ExamCategory::find($catId);
        $category = $category->getRaw();
        return $category??[];
    }
}
