<?php

namespace PHPEMS\App\Exam\Controller\Master;

use PHPEMS\App\Exam\Service\ExamStatsService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

/**
 * 考试后台统计中心
 *
 * 只做后台管理员统计展示，读取现有练习/正式考试/复习数据，不采集新的答题事件。
 */
class Stats extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@admin', 'Json'];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
            'filters' => 'Filters',
            'overview' => 'Overview',
            'questions' => 'Questions',
            'points' => 'Points',
            'types' => 'Types',
            'users' => 'Users',
            'user' => 'UserDetail',
            'trend' => 'Trend',
            'reviews' => 'Reviews',
        ];
    }

    static public function withFlows($action = 'index'): array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Tpl']);
        }
        return static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'): array
    {
        $outFlows = [
            'index' => ['Json']
        ];
        return $outFlows[$action] ?? [];
    }

    public function Index(): array
    {
        return ['tpl' => 'Stats'];
    }

    public function Filters(): array
    {
        return ExamStatsService::filterOptions();
    }

    public function Overview(): array
    {
        return ExamStatsService::overview($this->filter());
    }

    public function Questions(): array
    {
        return ExamStatsService::questionStats($this->filter(), $this->page(), $this->limit());
    }

    public function Points(): array
    {
        return ExamStatsService::pointStats($this->filter(), $this->page(), $this->limit());
    }

    public function Types(): array
    {
        return ExamStatsService::typeStats($this->filter(), $this->page(), $this->limit());
    }

    public function Users(): array
    {
        return ExamStatsService::userStats($this->filter(), $this->page(), $this->limit());
    }

    public function UserDetail(): array
    {
        $result = ExamStatsService::userDetail($this->userId(), $this->filter());
        if ($result === null) {
            error(['error' => '用户不存在']);
        }
        return $result;
    }

    public function Trend(): array
    {
        return ExamStatsService::trend($this->filter());
    }

    public function Reviews(): array
    {
        return ExamStatsService::reviewStats($this->filter(), $this->page(), $this->limit());
    }

    private function filter(): array
    {
        $range = $this->request->range ?? [];
        if (is_string($range)) {
            $range = [$range, ''];
        }
        return [
            'basicId' => intval($this->request->basicId ?? 0),
            'subjectId' => intval($this->request->subjectId ?? 0),
            'typeId' => intval($this->request->typeId ?? 0),
            'pointId' => intval($this->request->pointId ?? 0),
            'userId' => $this->userId(),
            'range' => array_values((array)$range),
            'keyword' => trim((string)($this->request->keyword ?? '')),
            'includeLow' => intval($this->request->includeLow ?? 0) === 1,
        ];
    }

    private function userId(): int
    {
        return intval($this->request->id ?? $this->request->userId ?? 0);
    }

    private function page(): int
    {
        return max(1, intval($this->request->page ?? 1));
    }

    private function limit(): int
    {
        return max(1, min(100, intval($this->request->limit ?? 20)));
    }
}
