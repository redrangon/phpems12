<?php

namespace PHPEMS\App\Exam\Controller\Master;

use PHPEMS\App\Exam\Service\ExamService;
use PHPEMS\App\Exam\Service\Model\Point;
use PHPEMS\App\Exam\Service\Model\Subject;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

use PHPEMS\Lib\Utils\FileProvider;

class Section extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'all' => 'All',
            'data' => 'Data',
            'modify' => 'Modify',
            'delete' => 'Delete',
            'add' => 'Add',
            'import' => 'Import',
            'export' => 'Export',
            'refresh' => 'RefreshCache',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Tpl']);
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
     * 导出章节+知识点（children 带 pointid，供后续 AI 生成试题时标注所属知识点）
     */
    public function Export():array
    {
        $subjectId = $this->request->subjectId??$this->request->subjectid??null;
        if(!$subjectId)error(['error' => '缺少科目参数']);
        $subject = Subject::find($subjectId);
        if(!$subject->subjectId)error(['error' => '科目不存在']);
        return ['code' => 200, 'data' => ExamService::exportSectionWithPoint((int)$subjectId)];
    }

    /**
     * 批量导入章节与知识点
     *
     * 文件格式与导出文件一致；children 既可以是知识点名称数组，也可以是导出的对象数组。
     */
    public function Import():array
    {
        $subjectId = $this->request->subjectid??$this->request->subjectId??null;
        if(!$subjectId)error(['error' => '参数错误']);
        $subject = Subject::find($subjectId);
        if(!$subject->subjectId)error(['error' => '科目不存在']);
        $file = $this->request->getFile('file');
        if(!$file)error(['error' => '请选择要导入的 JSON 文件']);
        if($file->getSize() > 5 * 1024 * 1024)error(['error' => '文件不能超过 5MB']);

        $service = new FileProvider();
        try{
            $result = $service->upload($file);
        }catch (\Throwable $e){
            error(['error' => '文件上传失败：'.$e->getMessage()]);
        }
        if(empty($result['success']))error(['error' => $result['error'] ?? '文件上传失败']);

        $raw = @file_get_contents($result['path']);
        if($raw === false)error(['error' => '文件读取失败，请重试']);
        try{
            $JSON = json_decode($raw,true,512,JSON_THROW_ON_ERROR);
        }catch (\JsonException $e){
            error(['error' => 'JSON 解析失败：'.$e->getMessage()]);
        }
        if(!is_array($JSON) || !array_is_list($JSON) || empty($JSON))error(['error' => 'JSON 顶层必须是非空的章节数组']);

        $sectionCount = 0;
        $pointCount = 0;
        foreach($JSON as $item)
        {
            if(!is_array($item))error(['error' => 'JSON 结构错误：每个章节必须是对象']);
            if(trim((string)($item['section'] ?? '')) === '')error(['error' => 'JSON 结构错误：存在缺少 section 字段的章节']);
            if(isset($item['children']) && !is_array($item['children']))error(['error' => 'JSON 结构错误：children 必须是数组']);
            $sectionCount++;
            $pointCount += count($item['children'] ?? []);
        }
        if($sectionCount > 300)error(['error' => '单次最多导入 300 个章节']);
        if($pointCount > 3000)error(['error' => '单次最多导入 3000 个知识点']);

        try{
            $stats = ExamService::importSectionWithPoint($JSON,$subjectId);
        }catch (\Throwable $e){
            error(['error' => '导入失败：'.$e->getMessage()]);
        }
        if($stats['sections'] < 1)error(['error' => '没有可导入的章节数据']);

        // 新导入的知识点缓存为空，会显示 0 题，这里直接重建
        foreach($stats['pointIds'] as $pointId)
        {
            ExamService::refreshPointCache($pointId);
        }

        $message = '已导入 '.$stats['sections'].' 个章节、'.$stats['points'].' 个知识点';
        if($stats['points'] > 0)$message .= '，缓存已更新';
        return ['msg' => $message];
    }

    public function RefreshCache():array
    {
        $ids = $this->request->ids??null;
        if(!is_array($ids))$ids = $ids ? [$ids] : [];
        $ids = array_values(array_unique(array_filter(array_map('intval',$ids))));
        if(empty($ids)) error(['error' => '记录不存在']);
        $points = Point::getQuery()->select(['pointid'])
            ->whereIn('pointsectionid',$ids)
            ->get();
        $count = 0;
        foreach($points as $point)
        {
            ExamService::refreshPointCache((int)$point['pointid']);
            $count++;
        }
        $message = $count > 0 ? '已刷新 '.$count.' 个知识点的缓存' : '所选章节下没有知识点，无需刷新';
        return ['msg' => $message];
    }

    /**
     * 添加操作
     */
    public function Add():array
    {
        // 获取请求数据
        $data = [
            'section' => $this->request->section??null,
            'sectionsubjectid' => $this->request->sectionsubjectid??null,
            'sectiondescribe' => $this->request->sectiondescribe??'',
            'sectionsequence' => $this->request->sectionsequence??0
        ];

        // TODO: 实现添加逻辑
        // 示例：
        $model = \PHPEMS\App\Exam\Service\Model\Section::fillWithInit($data);
        $result = $model->toValidate();
        if($result !== true)return $result;
        if(!$model->save()) error(['error' => '添加失败']);
        return ['msg' => '添加成功'];
    }

    /**
     * 修改操作
     */
    public function modify():array
    {
        // TODO: 实现修改逻辑
        // 示例：
        $sectionId = $this->request->sectionid;
        $model = \PHPEMS\App\Exam\Service\Model\Section::find($sectionId);
        if(!$model->sectionid) error(['error' => '记录不存在']);
        $data = [
            'section' => $this->request->section??null,
            'sectiondescribe' => $this->request->sectiondescribe??null,
            'sectionsequence' => $this->request->sectionsequence??null,
        ];
        $data = array_filter($data, function ($value) {
            return $value !== null;
        });
        foreach ($data as $key => $value) {
            $model->$key = $value;
        }
        if(!$model->save()) error(['error' => '修改失败']);
        return ['msg' => '修改成功'];
    }

    /**
     * 删除操作：仅允许删除没有知识点的空章节
     */
    public function Delete():array
    {
        $ids = $this->request->ids??[];
        if(!is_array($ids))$ids = [$ids];
        $ids = array_values(array_unique(array_filter(array_map('intval',$ids))));
        if(empty($ids)) error(['error' => '未选择要删除的记录']);

        $sections = \PHPEMS\App\Exam\Service\Model\Section::getQuery()
            ->select(['sectionid','section'])
            ->whereIn('sectionid', $ids)
            ->get();
        if(empty($sections)) error(['error' => '章节不存在或已被删除']);
        $names = [];
        foreach($sections as $item)
        {
            $names[(int)$item['sectionid']] = (string)$item['section'];
        }

        $rows = Point::getQuery()->select(['pointsectionid'])->whereIn('pointsectionid', $ids)->get();
        $counts = [];
        foreach($rows as $row)
        {
            $sectionId = (int)$row['pointsectionid'];
            $counts[$sectionId] = ($counts[$sectionId] ?? 0) + 1;
        }
        $blocked = [];
        foreach($ids as $id)
        {
            $number = $counts[$id] ?? 0;
            if($number > 0)$blocked[] = ($names[$id] ?? ('ID '.$id)).'（'.$number.' 个知识点）';
        }
        if($blocked)
        {
            $shown = array_slice($blocked,0,3);
            $more = count($blocked) > 3 ? ' 等 '.count($blocked).' 个章节' : '';
            error(['error' => '以下章节下还有知识点，不能删除：'.implode('、',$shown).$more.'。请先删除知识点后再试。']);
        }

        \PHPEMS\App\Exam\Service\Model\Section::getQuery()->whereIn('sectionid', $ids)->delete();
        return ['msg' => '删除成功'];
    }

    public function All():array
    {
        $subjectId = $this->request->subjectid??null;
        if(!$subjectId)error(['error' => '参数错误']);
        $query = \PHPEMS\App\Exam\Service\Model\Section::getQuery();
        $items = $query->select(['sectionid','section'])->where('sectionsubjectid', $subjectId)->get();
        $sections = [];
        foreach ($items as $item) {
            $sections[$item['sectionid']] = $item['section'];
        }
        return $sections;
    }

    /**
     * 获取数据列表
     */
    public function Data(): array
    {
        // TODO: 实现数据查询逻辑
        // 示例：
        $query = \PHPEMS\App\Exam\Service\Model\Section::getQuery()->orderBy('sectionsequence', 'ASC')->orderBy('sectionid', 'ASC');
        $page = $this->request->page ?? 1;
        $limit = $this->request->limit ?? 20;
        $subjectid = $this->request->subjectid??null;
        if($subjectid)$query->where('sectionsubjectid', $subjectid);
        $search = $this->request->search;
        if($search) {
            if($search['keyword']??false)$query->where('section', 'like', '%'.$search['keyword'].'%');
        }
        $result = $query->paginate($page, $limit);

        // 附带每个章节的知识点数量：列表里能直接看出哪些章节不能删除
        $sectionIds = array_column($result['data'] ?? [], 'sectionid');
        $counts = [];
        if($sectionIds)
        {
            $rows = Point::getQuery()->select(['pointsectionid'])->whereIn('pointsectionid', $sectionIds)->get();
            foreach($rows as $row)
            {
                $sectionId = (int)$row['pointsectionid'];
                $counts[$sectionId] = ($counts[$sectionId] ?? 0) + 1;
            }
        }
        foreach($result['data'] as &$item)
        {
            $item['pointcount'] = $counts[(int)$item['sectionid']] ?? 0;
        }
        unset($item);

        return $result;
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Section'
        ];
    }
}
