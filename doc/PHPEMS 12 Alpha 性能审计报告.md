# PHPEMS 12 Alpha 性能审计报告

审计日期：2026-12-07  
审计范围：`app/`、`lib/`、`resources/`、`task/`、`db.sql`，不含 `vendor/`  
审计方式：核心链路代码走查 + MySQL `EXPLAIN` + 当前演示数据量核对  
说明：本轮没有做压力测试，也没有修改任何业务代码。下面的结论来自真实代码路径、执行计划和可复现的 SQL 结果，适合作为 Alpha 阶段优化清单；上线前仍建议按第 6 节做一次压测复核。

## 一、结论摘要

当前演示数据量很小（题目 273 条、题目关系 259 条、考试记录 11 条、内容 3 条），所以这些问题还没有集中暴露。但代码里有几条典型的高并发放大路径：

1. **正式考试每次自动保存，都会整行读取并重写包含 `longtext` 的考试会话**，包括不需要变化的题目 JSON。题量越大、并发越高，磁盘写入和行锁压力越明显。
2. **练习每答一题，都会重新加载该知识点的全部题目，再全量统计该知识点的答题记录**。一个知识点有几百题时，单题请求会被放大成几百行数据的读取和 PHP 循环。
3. **考试记录页的顶部统计会一次性取出该用户在该考场的全部历史，并逐行 `json_decode(ehstats)`**；成绩单缓存函数在 `ehstats` 已存在时仍会重复解析和重算。
4. **首页、考场列表、分类侧栏存在按行 `count()` 的 N+1**。首页仅首屏就可能产生约 24～28 次 SQL；考场列表也在 25 次以上。
5. **抽题在题型、难度、scale、知识点、材料子题之间循环查询**，并发开考时会在短时间内集中打向关系表和题目表。
6. **考试记录和成员表缺少与真实查询条件匹配的复合索引**。`EXPLAIN` 已经出现 `type=ALL` 的全表扫描，当前只有 11 行所以很快，数据量上来后会先在这里变慢。

另外有一个不属于性能、但会直接影响 Alpha 可用性的 **P0 稳定性缺陷**：`ExamService::finishExamSession()` 中仍有 `explode('', ...)`，在 PHP 8 下会抛 `ValueError`，可能让正式考试在交卷时直接 500。

## 二、风险总表

| 编号 | 级别 | 位置 | 问题 | 主要影响 |
|---|---|---|---|---|
| P0-1 | P0 | `ExamService.php:702,761` | `explode('', ...)` 空分隔符 | 交卷判分可能直接异常，属于可用性阻断 |
| P1-1 | P1 | `Session.php:141-147`、`ExamPaperSession.php:84-89`、`Model.php:103-116` | 自动保存整行读取并更新全部字段，含 `longtext` | 考试期间写放大、行锁、IO 抖动 |
| P1-2 | P1 | `Exercise.php:278-344、351-400`、`AnswerService.php` | 每答一题全量加载题目 + 全量统计答题记录 | 单题请求随题库规模线性变重 |
| P1-3 | P1 | `StatsService.php:128-157`、`ExamService.php:835-854` | 历史统计全量取行并解析 JSON；成绩单重复重算 | 记录页和成绩单页随历史增长变慢 |
| P1-4 | P1 | `ExamService.php:101-175`、`HomeService.php:17-64` | 首页/考场列表逐行统计题量，形成 N+1 | 首屏 SQL 次数多，首页和列表先变慢 |
| P1-5 | P1 | `ExamService.php:443-659` | 抽题在循环中多次查询关系、题目、子题、知识点 | 开考瞬间数据库压力集中 |
| P1-6 | P1 | `db.sql` 中 `x2_exam_history`、`x2_exam_member` | 缺少匹配查询条件的复合索引 | 记录列表、统计、成员校验随数据量退化 |
| P1-7 | P1 | `Question.php:59-88`、`QueryBuilder.php:372-444` | `DISTINCT` 分页统计被 `COUNT(*)` 覆盖；`limit` 无上限 | 分页总数偏大、可被超大分页拖慢 |
| P2-1 | P2 | `Wrong.php`、`Favor.php` | 错题/收藏列表逐行补父题、知识点 | 每页最多多出约 10～20 次查询 |
| P2-2 | P2 | `Content.php:59-88` | 内容列表接口返回完整正文 `contenttext` | 列表响应体随文章正文膨胀 |
| P2-3 | P2 | `Tpl.php:72、290、345-373`、`TplProvider.php:26-30` | 生产环境仍开启模板编译检查 | 每个模板和 `{include}` 都有文件 stat/读取开销 |
| P2-4 | P2 | `Style.php:63-120`、`module/*.js` | 页面以大量 ES module 请求加载，未打包 | 首屏请求数多，移动端更明显 |
| P2-5 | P2 | `QuestionImporter.php:117-230`、`Xlsx/Reader.php` | Excel 全量读入内存；逐题插入、无整批事务 | 大批量导入耗内存、耗时长、可能半批成功 |
| P2-6 | P2 | `Auth.php:66-85`、`MySQLDriver.php:68-78` | 每个请求查 MySQL 校验 token，考试保存再查 salt | 高频答题请求多出 1～2 次数据库查询 |
| P2-7 | P2 | `CertMaker.php`、`resources/.../fonts/simfang.ttf` | 证书绘制加载约 10 MB 字体 | 批量制证时内存和 CPU 开销偏高 |

## 三、详细发现

### P0-1：交卷判分存在 PHP 8 运行时异常

`ExamService::finishExamSession()` 第 702、761 行使用了：

```php
$tmp = explode('', $userAnswers[$question['questionid']] ?? []);
```

PHP 8 对空分隔符会抛 `ValueError: explode(): Argument #1 ($separator) cannot be empty`。触发条件是题型 `questchoice == 3` 且用户答案与标准答案不完全相等，也就是说，**多选题/不定项题答错时反而可能让交卷失败**。这不是性能问题，但会直接阻断正式考试，建议在 Alpha 发布前优先修复，并按实际存储格式改为 `str_split()` 或正确的分隔符。

### P1-1：考试自动保存整行读写，`longtext` 被反复重写

调用链是：

- `Session::Save()` 先 `ExamPaperSession::findBySessionId()`；
- 该方法执行 `SELECT *`，把 `examsessionquestion`（`longtext`）一并取出；
- 随后只修改 `examSessionUserAnswer` 和 `examSessionSign`；
- 但 `Model::save()` 在更新时把 `$this->properties` 全部传给 `update()`。

结果是每次自动保存都：

1. 读取整行，包括不需要的题目 JSON；
2. 反序列化/保留整个大字段；
3. 再把整行（含题目 JSON）写回。

一场 50 题、会话 JSON 约 20 KB 的考试，单次保存就是一次 20 KB 级读写；如果前端按题自动保存，一场考试会重复几十次。并发开考时，这不是慢查询问题，而是 **写放大 + 行锁持有时间 + redo log 增长**。建议：

- `Save()` 使用只包含 `examsessionid`、`examsessiontoken`、`examsessionuseranswer`、`examsessionstarttime` 的字段查询；
- 增加按列更新能力，或直接 `update()` 只写答案和签名两列；
- 更彻底的做法是把“题目快照”和“用户答案”拆表，答案按题一行，避免每次重写整份试卷。

### P1-2：练习答题链路按“整知识点”加载

`Exercise::Answer()` 的关键路径是：

- `loadQuestions($pointId)`：先查关系表拿到该知识点全部题目 ID，再取全部题目，再取全部材料子题；
- 然后在 PHP 中遍历全部题目，只为找到当前 `questionId`；
- 判题后写入答题记录；
- 最后调用 `AnswerService::stats()`，把该用户在该知识点下的答题记录全部取出并在 PHP 中累加；
- 每答一题都会重复以上过程。

一个知识点有 500 题时，单次答题会加载 500 题的题干、选项、答案、解析，再遍历找 1 题；50 次答题就是约 2.5 万行题目的重复读取。建议：

- 直接按 `questionid + pointid` 查询目标题，不再加载整个知识点；
- 材料题只查当前题对应的父题和子题；
- 统计改为 SQL 聚合（`COUNT`、`SUM`），或者维护答题汇总表；
- 如果产品必须保留整页题目，至少把题目池缓存到 Redis，并按版本失效。

### P1-3：考试记录统计全量扫描，成绩单重复解析

`StatsService::summary()` 当前是：

```php
$query = HistoryModel::getQuery()
    ->select(['ehscore', 'ehispass', 'ehstats'])
    ->where('ehbasicid', $basicId);
// 再按 passport / examType 追加条件
$rows = $query->get();
foreach ($rows as $row) {
    $stats = json_decode((string)($row['ehstats'] ?? ''), true);
    // 累加 totalTypeNumber / rightTypeNumber
}
```

它没有 SQL 聚合、没有分页，也没有限制。用户考试记录越多，单次打开记录页要传输和解析的 `ehstats` 就越多。`History::Index()` 还在同一页先做 `paginate()` 的 count，再做这次全量 summary，形成两次扫描。

更明显的是 `ExamService::cacheExamHistoryDetail()`：它在 `ehstats` 已经存在时仍然：

- 读取整条 `history_detail`；
- 解码 `ehdscores`、`ehdsetting`、`ehdquestion`、`ehdanswer`；
- 重新调用 `buildHistoryStats()`；
- 再保存 `history`。

当前 `history_detail.ehdquestion` 平均约 19 KB，成绩单每被查看一次就重复解析和重算一次。建议：

- `cacheExamHistoryDetail()` 先判断 `$history->ehstats` 非空且状态允许，直接返回；
- 交卷时直接生成并保存汇总列（总题数、正确数、通过标记、最高分），`summary()` 用一条聚合 SQL；
- 如果必须保留 JSON，至少把 `summary()` 改成只查汇总列，不再在 PHP 中逐行解析；
- 注意当前 `ehstats` 是懒生成：用户不打开成绩单，记录页统计可能按空值计算，这也是统计口径风险。

### P1-4：首页和列表存在明显的逐行 count

`ExamService::withBasicExtras()` 在 `withQuestionCount = true` 时，对每一条考场记录调用 `countBasicQuestions()`；而 `countBasicQuestions()` 每次至少执行：

- 一次关系表 + 题目表的题目查询；
- 一次材料子题查询。

首页取 8 个考场，就是约 16 次统计查询；再加价格、科目、知识点批量查询和内容/课程查询，首页首屏约 **24～28 次 SQL**。考场列表页还要叠加 `withBasicCount()` 的分类逐行 count，整体在 **25 次以上**。

同类问题还有：

- `ExamService::withBasicCount()`：每个分类一次 `count()`；
- `CourseService::withSubjectCount()`：每个分类一次 `count()`；
- `ContentCategory::withContentCount()`：每个分类一次 `count()`。

分类越多，查询次数线性增长。建议：

- 题量统计改为一次 `GROUP BY qkpointid` 或一次关系表扫描后在 PHP 中按考场去重汇总；
- 分类计数改为“一次分组查询 + PHP 树形汇总”；
- 首页数据加 30～60 秒缓存，题目/关系变更时主动失效；
- 更长期的做法是把 `questioncount` 冗余到 `basic` 表，由题库变更任务维护。

### P1-5：抽题在循环中反复查库

`drawPaper()` 和 `drawScalePaper()` 的核心问题是“按题型/难度/scale 循环查询”：

- 每个题型、每个难度查询关系表和题目表；
- 每个材料父题再单独查一次子题；
- `drawScalePaper()` 还对每个知识点执行 `Point::find()`，然后读取 `pointquestions`；
- 代码中还有 `[...$ids[$level], ...$question]` 这种反复展开大数组的写法，题库大时会产生额外内存复制。

如果一张试卷有 4 个题型、3 个难度、多个 scale，开考瞬间很容易产生几十次查询。建议：

- 一次性取出相关 `point` 的 `pointquestions`，在内存中构建题型/难度池；
- 一次性取出候选题目和子题，按父题分组；
- 对 `pointquestions` 做版本化缓存，题目关系变更时刷新；
- 抽题只用内存数组，避免在循环里访问数据库。

### P1-6：索引与真实查询条件不匹配

用当前数据库执行 `EXPLAIN` 的结果：

| 查询 | 执行计划 |
|---|---|
| 考试记录统计 | `type=ALL`、`key=NULL`、`rows=11`，全表扫描 |
| 考试记录列表 | `type=index`、`key=PRIMARY`、`rows=10`、`Using where; Backward index scan` |
| 成员有效性校验 | `type=ref`、`key=empassport`、`rows=2`，只用了 passport 索引 |

`x2_exam_history` 现有索引 `ehtype(ehtype, ehbasicid, ehtime)` 以 `ehtype` 开头，而记录页和统计常常只按 `ehbasicid + ehpassport` 过滤，无法有效使用。`x2_exam_member` 只有 `empassport` 和 `embasicid` 两个单列索引，查询 `empassport + embasicid + emendtime` 时只能先用 passport 缩小，再回表过滤时间。

建议至少增加：

```sql
ALTER TABLE x2_exam_history
  ADD INDEX idx_basic_passport_id (ehbasicid, ehpassport, ehid);

ALTER TABLE x2_exam_member
  ADD INDEX idx_passport_basic_end (empassport, embasicid, emendtime);

ALTER TABLE x2_content
  ADD INDEX idx_status_seq (contentstatus, contentsequence, contentid);

ALTER TABLE x2_exam_question_relation
  ADD INDEX idx_point_question (qkpointid, qkquestionid);
```

如果正式考试经常带 `ehtype = 2` 过滤，再补一个 `(ehbasicid, ehpassport, ehtype, ehid)`。索引不是越多越好，建议加完后用真实数据重新跑一遍 `EXPLAIN`，确认 `rows` 和 `Extra` 确实改善。

### P1-7：试题库分页总数会被 `DISTINCT` 统计放大

`Question::Data()` 使用了：

```php
->select(['DISTINCT questionid', 'question', ...])
->join(关系表, ...)
```

但 `QueryBuilder::count()` 会把 select 列替换成 `COUNT(*)`，`DISTINCT` 丢失。于是一道题如果挂在多个知识点上，分页总数就会按关系行数重复计算。

我用当前 `basicid = 1` 的 39 个知识点做了复现：

- 连接后的 `COUNT(*)`：**259**
- 实际 `COUNT(DISTINCT questionid)`：**257**

当前只差 2 条，是因为演示数据里只有一道题挂在 3 个知识点上；题目多知识点标注越普遍，偏差越大，表现为“页数多出来、最后一页为空”。

同时 `Question::Data()` 的 `limit` 没有上限，`keyword` 使用 `%keyword%` 前后模糊匹配，既无法走普通索引，也允许调用方传入超大分页。建议：

- 增加 `countDistinct()` 或显式 `COUNT(DISTINCT ...)` 子查询；
- `limit` 统一限制在 20～100，`page` 做正整数校验；
- 关键词搜索改为前缀匹配或全文索引，至少加长度和结果数限制。

### P2-1：错题本和收藏列表的逐行补数据

`Wrong::loadWrongs()` 对每条错题执行 `Question::find()` 取父题，再执行 `Point::find()` 取知识点；一页 10 条最多多出约 20 次查询。`Favor::loadFavors()` 对材料子题逐条查父题，也有同类问题。

建议先收集父题 ID、知识点 ID，用一次 `whereIn` 批量取回，再在 PHP 中映射；类型元数据可以在请求内静态缓存，避免同一页重复查。

### P2-2：内容列表接口返回完整正文

`Content::Data()` 没有指定 `select()`，因此会返回 `contenttext`（`mediumtext`）等完整正文字段，而列表只使用标题、摘要、时间等字段。当前 3 篇内容平均正文约 3.8 KB，看起来不严重；但文章正文可能远大于此，10 条一页时响应体会明显膨胀。

建议列表显式选择字段，正文只在详情接口返回。

### P2-3：模板编译检查在生产环境仍然开启

`Tpl` 默认 `compile_check = true`，`TplProvider` 也没有在生产配置中关闭。每次 `fetch()` 都会执行 `needsCompile()`：

- `filemtime()` 模板文件；
- `filemtime()` 编译文件；
- 读取编译文件头；
- 校验父模板依赖的修改时间。

每个 `{include}` 又是一次独立的 `fetch()`，一个页面有 10 个 include 就是约 20 次文件状态检查。建议生产环境关闭编译检查，部署时预编译并清理旧编译产物；开发环境再打开。

### P2-4：前端模块请求数偏多

`Style` 的默认入口是 `desktop.core.js + desktop.base.js` 或 `phone.core.js + phone.base.js`。当前 `desktop.base.js` 直接 import 18 个模块，`phone.base.js` 直接 import 13 个模块，核心入口还有 5～6 个 import。即使浏览器会去重，单页仍会产生约 17～24 个 ES module 请求。

这不是“资源总体积巨大”的问题（组件目录约 989 KB），而是**首屏请求数和模块解析开销**。建议：

- 用构建工具把 base 入口打成 1～2 个包；
- 只在后台/富文本页面懒加载 `desktop.form/data/picker/rich`；
- 给静态资源加版本号，利用长期缓存；
- 移动端优先保证首屏只加载必要组件。

另外 `resources/styles/phpems/fonts/simfang.ttf` 约 10.09 MB，主要用于证书绘制，不会随普通页面加载；但批量制证时每次绘制都可能加载大字体，建议做字体子集或改用更小的字体。

### P2-5：Excel 导入的内存与写入方式

`Xlsx\Reader` 通过 `ZipArchive::getFromName()` 取出整个 worksheet XML，再用 `simplexml_load_string()` 解析，所有行都会进入内存；`QuestionImporter::importXlsxQuestion()` 则是逐题 `save()`、逐条关系 `save()`，材料父题还在循环里反复 `count()` 和 `update()`，并且没有整批事务。

几百题还能接受，几千到几万题时会出现：

- 内存占用随文件大小线性增长；
- 单条自动提交导致导入非常慢；
- 中途失败留下半批题目和关系。

建议：限制单次导入行数、使用分批/流式读取、整批事务、批量 insert，必要时把导入放到任务队列执行。

### P2-6：每个高频请求的认证查询

`Auth::validateRequestToken()` 每次请求都会通过 `MySQLDriver::getAuthToken()` 查一次 `system_session`；考试保存还会调用 `Auth::getSessionSalt()` 再查一次；`Flow\Auth` 还会 `User::find()`。虽然 Session 本身走 Redis，但认证 token、salt 和用户资料仍在 MySQL。

在高频答题场景下，这些查询会叠加到每个答案请求上。建议：

- 请求内静态缓存 token/salt/user；
- 把 token、salt 放入 Redis，与 Session 同源；
- `Flow\Exam` 已经查过的 `ExamSession`、`Basic` 放入 request store，避免后续重复查。

### P2-7：证书字体与批量制证

`CertMaker` 使用 `simfang.ttf`（约 10.09 MB）进行 `imagettftext` 绘制。单张证书问题不大，但批量制证时反复加载大字体，内存和 CPU 都会偏高。建议使用字体子集、缓存字体路径，或把批量制证放到后台任务。

## 四、建议的整改顺序

### 第 1 批：Alpha 发布前必须处理

1. 修复 `explode('', ...)`，补一条“多选题答错后交卷”的回归用例。
2. 给 `x2_exam_history`、`x2_exam_member` 增加复合索引，并用 `EXPLAIN` 验证。
3. `Session::Save()` 改为只查/只更新必要列，停止每次重写 `examsessionquestion`。
4. `cacheExamHistoryDetail()` 在 `ehstats` 已存在时直接返回。
5. `Question::Data()` 修复 `DISTINCT` 总数，并给 `limit` 加上限。

### 第 2 批：Alpha 期间完成

1. `Exercise::Answer()` 改为目标题查询 + SQL 聚合统计。
2. 首页、考场列表、分类侧栏的逐行 `count()` 改成批量分组查询。
3. `StatsService::summary()` 改用汇总列或 SQL 聚合。
4. 错题本、收藏列表批量取父题和知识点。
5. 内容列表接口只返回列表字段。

### 第 3 批：Beta 前完成

1. 抽题预加载 + 题库池缓存。
2. 生产环境关闭模板编译检查，部署时预编译。
3. 前端入口打包、懒加载、静态资源版本化。
4. Excel/成员批量导入改为事务 + 批量写入 + 队列。
5. 认证 token/salt 迁移到 Redis，减少高频请求的 MySQL 查询。

## 五、验收与压测建议

### 5.1 查询次数基线

在 `QueryBuilder` 增加仅在调试环境启用的查询计数器，记录每个请求的 SQL 条数。建议 Alpha 阶段先设定以下基线：

- 首页：不超过 30 条；
- 考场列表：不超过 30 条；
- 练习答题：不超过 8 条（优化后）；
- 错题本/收藏：不超过 8 条（优化后）；
- 考试记录页：不超过 6 条，且不出现全表扫描。

### 5.2 执行计划验收

对以下查询逐一跑 `EXPLAIN`，要求不出现 `type=ALL`，并尽量出现 `Using index`：

- 考试记录列表；
- 考试记录统计；
- 成员有效期校验；
- 试题库分页 count；
- 内容列表分页。

### 5.3 数据量与并发场景

建议至少准备一套放大数据：

- 题目 1 万条、题目关系 2 万条；
- 单个知识点 500～1000 题；
- 考试历史 10 万条、历史详情 10 万条；
- 50～100 个并发用户同时答题/自动保存。

重点观察：

- 交卷接口 P95 和错误率；
- 自动保存的数据库写入延迟、行锁等待；
- 记录页和成绩单页的响应时间；
- 首页和考场列表的 SQL 次数与 P95；
- 模板目录的文件 stat 次数；
- Excel 导入的峰值内存。

## 六、附：本次核对到的数据与证据

- `x2_exam_question`：273 行
- `x2_exam_question_relation`：259 行
- `x2_exam_history`：11 行
- `x2_exam_history_detail`：11 行，`ehdquestion` 平均约 19 KB
- `x2_exam_answer`：20 行
- `x2_exam_paper_session`：当前 0 行（表结构含 `examsessionquestion longtext`）
- `x2_content`：3 行，正文平均约 3.8 KB
- `EXPLAIN` 考试记录统计：`type=ALL`、`key=NULL`
- `EXPLAIN` 考试记录列表：`key=PRIMARY`、`Using where; Backward index scan`
- 试题库分页复现：`COUNT(*) = 259`，`COUNT(DISTINCT questionid) = 257`（`basicid=1`，39 个知识点）
- 组件目录：114 个文件，约 988.7 KB；`simfang.ttf` 约 10.09 MB（证书字体）

以上数据说明：当前问题主要是“规模放大后才显现”的结构性问题，不是现有小数据下的功能故障。Alpha 阶段先把 P0 和 P1 中成本最低的几项处理掉，能显著降低正式考试和首页先崩的风险。
