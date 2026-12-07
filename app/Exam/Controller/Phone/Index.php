<?php

namespace PHPEMS\App\Exam\Controller\Phone;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\ExamCategory;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 手机端考场列表：服务端渲染分类、考场卡片和分页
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
        $query = Basic::getQuery()
            ->select(['basicid', 'basic', 'basicnumber', 'basicsubjectid', 'basicthumb', 'basicdescribe', 'basiccatid', 'basicexam'])
            ->orderBy('basicid', 'desc');

        if ($catId) {
            $tree = ExamCategory::getCategoryTree();
            $ids = ExamCategory::getAllDescendantIds($tree, $catId);
            $ids[] = $catId;
            $query->whereIn('basiccatid', $ids);
            $category = ExamCategory::find($catId)->getRaw();
        }

        $children = ExamService::withBasicCount(
            ExamCategory::getQuery()
                ->where('catparent', $catId)
                ->orderBy('catlite', 'desc')
                ->get()
        );

        $data = $query->paginate($page, $limit);
        $total = intval($data['total'] ?? 0);
        $pages = max(1, (int)ceil($total / $limit));
        $rows = ExamService::withBasicExtras($data['data']);

        foreach ($rows as &$row) {
            $exam = json_decode((string)($row['basicexam'] ?? ''), true) ?: [];
            $row['model'] = intval($exam['model'] ?? 0);
            $row['modelLabel'] = $row['model'] === 2 ? '正式考试' : '自由练习';
            unset($row['basicexam']);
        }
        unset($row);

        return [
            'tpl' => 'Index',
            'data' => [
                'pageTitle' => $category['catname'] ?? '全部考场',
                'metaDescription' => $category['catdes'] ?? 'PHPEMS 在线考试',
                'catId' => intval($category['catid'] ?? 0),
                'catName' => $category['catname'] ?? '全部考场',
                'backCatId' => intval($category['catparent'] ?? 0),
                'children' => $children,
                'totalAll' => $catId ? 0 : intval(Basic::getQuery()->count()),
                'rows' => $rows,
                'total' => $total,
                'page' => $page,
                'pages' => $pages,
                'prevPage' => max(1, $page - 1),
                'nextPage' => min($pages, $page + 1),
                'listUrl' => 'index.php/exam/phone',
            ],
        ];
    }
}
