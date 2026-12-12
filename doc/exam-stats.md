# 考试统计中心（P0）

## 入口与权限

- 后台入口：考试管理 → 统计中心
- 页面地址：`index.php/exam/master/stats`
- 仅后台管理员可访问，不向学生端开放。
- 实现方式为系统功能，不是插件；未新增答题事件表，未修改学生答题与判分流程。

## 数据口径

统计分为两类，页面已明确区分：

1. **练习累计数据**：读取 `x2_exam_answer` 的累计字段，用于题目错误榜、知识点错误榜、题型分析和用户画像。
2. **正式考试快照**：读取 `x2_exam_history` 的 `ehstats` 等快照数据，只用于正式考试场次、平均分、最高分、通过率和分数趋势。

练习榜单的计算方式：

- 作答次数：`SUM(eanswertimes)`
- 错误次数：`SUM(eanswerwrongcount)`
- 正确率：`SUM(eanswerrightcount) / SUM(eanswertimes)`
- 错误率：`SUM(eanswerwrongcount) / SUM(eanswertimes)`
- 题目数：`COUNT(DISTINCT eanswerquestionid)`
- 最近作答：`MAX(eanswerlasttime)`

复习概览读取 `x2_exam_review`：

- 复习记录数；
- 涉及用户数；
- `reviewnexttime <= 当前时间` 记为待复习，其余记为已排期。

正式考试趋势按 `ehstarttime` 的日期聚合：

- 场次：当天 `ehstatus = 1` 的记录数；
- 平均分：当天 `ehscore` 平均值；
- 通过率：当天 `ehispass = 1` 的场次占比。

## 样本门槛

- 常量：`ExamStatsService::MIN_SAMPLE = 30`
- 默认只有累计作答次数达到 30 次的题目、知识点、题型、用户才进入主榜。
- 页面提供「显示样本不足」开关：打开后返回全部记录，并给不足 30 次的记录打「样本不足」标签，仅作为辅助查看，不改变默认主榜口径。
- 当前测试数据大多低于 30 次，因此默认主榜可能为空，这是预期行为。

## 筛选条件

页面支持：

- 考场（`basicId`）
- 科目（`subjectId`）
- 题型（`typeId`）
- 题干/知识点关键字（`keyword`）
- 开始日期、结束日期（`range`）
- 是否显示样本不足（`includeLow`）

筛选条件同时作用于总览、题目榜、知识点榜、题型榜、用户榜、趋势和复习列表；用户画像详情沿用当前筛选条件。

## 页面结构

- 六个总览指标：练习累计作答、练习用户/题目、正式考试场次、正式考试通过率、待复习题目、样本门槛。
- 六个 Tab：题目错误榜、知识点、题型分析、用户画像、分数趋势、错题与复习。
- 用户画像使用抽屉展示：练习汇总、薄弱题型、薄弱知识点、最近正式考试、复习计数。

## 代码位置

- 服务：`app/Exam/Service/ExamStatsService.php`
- 控制器：`app/Exam/Controller/Master/Stats.php`
- 模板：`app/Exam/Tpls/Master/Stats.tpl`
- 后台菜单：`app/Exam/Tpls/Master/LayOut.tpl`

## 已知边界

- P0 不提供 CSV/Excel 导出。
- 正式考试只做趋势与通过率，不与练习累计错误率混算。
- 不新增答题事件表，因此无法按单次作答时间做更细的事件级分析；后续如需要，再单独设计事件采集。
