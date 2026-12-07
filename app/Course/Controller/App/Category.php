<?php

namespace PHPEMS\App\Course\Controller\App;

use PHPEMS\App\Content\Service\Model\ContentCategory;
use PHPEMS\App\Core\Service\Model\App;
use PHPEMS\App\Course\Service\Model\CourseCategory;
use PHPEMS\App\Course\Service\Model\CourseSubject;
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

    public function Bread():array
    {
        $catId = intval($this->request->catId);
        if(!$catId)return [];
        $tree = CourseCategory::getCategoryTree();
        $path = [];
        CourseCategory::findPathToId($tree,$catId,$path);
        return $path;
    }

    public function Data(): array
    {
        $catId = intval($this->request->catId);
        $query = CourseCategory::getQuery()->where('catparent',$catId)->orderBy('catlite','desc');
        $data = $query->get();
        if($data)
        {
            $tree = CourseCategory::getCategoryTree();
            foreach($data as &$row)
            {
                $ids = CourseCategory::getAllDescendantIds($tree, (int)$row['catid']);
                $ids[] = (int)$row['catid'];
                $row['subjectcount'] = CourseSubject::getQuery()
                    ->whereIn('cscatid', $ids)
                    ->count();
            }
            unset($row);
        }
        return $data;
    }

    public function Item():array
    {
        $catId = intval($this->request->catId);
        if(!$catId)return [];
        $category = CourseCategory::find($catId);
        $category = $category->getRaw();
        return $category??[];
    }

    public function Index():array
    {
        return [];
    }
}