# 插件管理与 Hook / Filter 清单方案（v2）

- 状态：**已实现（2026-12-07）**
- 日期：2026-12-07
- 已确认方向：`app/Plugin` 只做管理模块；插件实体放 `app/<PluginKey>`；`type !== 'system'` 即插件；通过扫描目录发现；不做 ZIP 上传；使用 `system_app.appstatus` 控制启停；建立一个 Demo 插件。

## 1. 需求确认后的结论

1. **不引入嵌套插件目录**。插件仍然是 `app/<PluginKey>` 一级模块，复用现有路由、模板、PSR-4 和 `MCC()`。
2. **不提供 ZIP 上传安装**。新增插件由开发者/运维把插件目录放进 `app/`，后台点“扫描插件”发现。这样避免解压、路径穿越、压缩炸弹和任意文件写入风险。
3. **启停以数据库为准**。读取 `system_app` 的 `appcode` 和 `appstatus`，`appstatus=1` 启用，其他值停用。
4. **新插件默认停用**。第一次被扫描到、但 `system_app` 中还没有记录的插件，按停用处理；管理员在后台启用后才写入 `appstatus=1`。
5. **系统模块只读**。`type=system` 的模块在插件管理页只展示，不允许在此启停或删除；避免误关核心模块。
6. **删除不做物理删除**。本期“删除插件”定义为：停用 → 依赖检查 → 把 `app/<PluginKey>` 移到 `storage/plugin/trash/` → 清理 `system_app` 记录。永久删除文件由开发者在服务器上手工处理，不放进后台。
7. **Hook/Filter 清单以中心清单为准**。新增 `HookCatalog`，管理页展示“可调用 Hook 点”和“已注册监听器”，并提供代码扫描校验，防止文档漏写。

## 2. 关键实现规则

### 2.1 目录与分类

```text
app/
  Plugin/                    # 插件管理模块，type=system
  Demo/                      # 示例插件，type=plugin
  <OtherPlugin>/             # 其他插件，type=plugin 或其他非 system 值
```

- `app/Plugin` 是管理入口，URL 仍为 `index.php/plugin/master`。
- 插件实体目录名必须与 `ModuleConfig::$key` 一致（大小写按目录名，key 统一小写）。
- `ModuleConfig::$type`：
  - `system`：系统功能；
  - 其他合法值：插件。通用插件写 `plugin`，也可以写 `payment`、`theme` 等分类。
- `ModuleDescriptor::isPlugin()` 改为 `type !== 'system'`。
- `key` 限制：小写字母开头，只允许小写字母、数字、下划线，最长 24 字符（对应 `system_app.appcode` 长度）。

### 2.2 `system_app` 状态规则

表已存在，不新增字段、不改表结构：

```sql
x2_system_app(
  appid, appcode, appname, appthumb, appstatus, appsetting
)
```

状态约定：

| appstatus | 含义 |
| --- | --- |
| `1` | 启用 |
| 其他值（通常 `0`） | 停用 |

读取规则：

- 插件：`system_app` 有该 `appcode` 记录时，以 `appstatus` 为准；没有记录时默认停用，等待管理员启用。
- 系统模块：**本期不参与启停**，始终按 `ModuleConfig::$enabled` 的代码默认值处理；`system_app` 中已有的系统行只展示，不影响路由和 Hook。
- 数据库不可用或表不存在：记录错误日志；系统模块按代码默认值，插件按停用处理，页面显示“状态读取失败”。

扫描规则：

- “扫描插件”只刷新 `ModuleRegistry`，并为发现的**插件**补齐缺失的 `system_app` 行；
- 插件补 `appstatus=0`，即新插件先停用；
- 不插入、不修改系统模块的 `system_app` 行；
- **已存在的插件行只读，不覆盖 `appstatus`、`appname`、`appsetting`**；
- 不自动删除孤儿记录；孤儿记录在页面标记，后续再决定是否清理。

启停规则：

- 只允许操作插件；
- 启用：存在则更新 `appstatus=1`，不存在则插入；
- 停用：更新 `appstatus=0`；
- 保留 `appsetting`，不覆盖插件配置；
- 写操作使用事务；
- 变更后下一个请求生效；常驻 `scheduler/worker` 需要重启。

### 2.3 发现、Hook 与路由生效

请求启动顺序不变：

```text
boot.php
  → HookProvider::boot()
      → ModuleRegistry::enabled()
          → ModuleStatus 读取 system_app
          → 只加载启用的插件 Hook
  → Router::dispatch()
```

新增两层保护：

1. **Hook 层**：`HookProvider` 只对有效启用的模块执行 `hookRegistrar::register()`。
2. **路由层**：`Router` 在解析控制器前检查模块；插件停用或依赖不满足时统一 404。

系统模块不受路由保护影响，保持原有行为。

### 2.4 新增插件流程

本期不做上传，只做目录发现：

1. 开发者把插件目录放到 `app/<PluginKey>`；
2. 插件必须包含 `Service/ModuleConfig.php`，且 `type !== 'system'`；
3. 插件建表脚本放 `app/<PluginKey>/Database/Migrations/`，并在 `ModuleConfig::$schemaTables` 声明表名；
4. 后台点“扫描插件”；
5. 在服务器执行 `php cli/migrate.php migrate --scope=plugin:<key>`；
6. 页面出现新插件，状态为“停用”，数据库状态为“已就绪”或“待安装”；
7. 管理员确认后点“启用”，写入 `system_app.appstatus=1`；
8. 下一个请求开始加载其 Hook，路由可访问。

扫描只读取 `ModuleConfig` 元数据，不执行插件业务方法。插件代码仍属于可信代码，后台不提供在线编辑。

管理入口规则：

- 默认入口为 `index.php/<PluginKey>/master`，仅当 `app/<PluginKey>/Controller/Master/Index.php` 存在时自动识别；
- 可在 `ModuleConfig::$adminEntry` 配置当前插件下的自定义路由，例如 `demo/master`；
- 插件列表只在插件已启用、入口有效且依赖满足时显示“管理”按钮；
- “管理”按钮新标签打开插件后台页，插件自身的 `Auth@admin` 继续负责鉴权；
- 系统模块、停用插件、依赖不满足或无入口的插件不显示“管理”。

### 2.5 删除插件流程

后台“删除”是移入回收站，不是永久删除：

1. 必须是插件，不能是 `system`；
2. 必须已停用；
3. 检查反向依赖：有其他启用插件 `requires` 它时拒绝；
4. 把 `app/<PluginKey>` 移到 `storage/plugin/trash/<PluginKey>-<YmdHis>/`；
5. 删除对应的 `system_app` 记录；
6. 写审计日志；
7. 页面提示“已移入回收站，可在服务器手工恢复或永久删除”。

路径校验：

- `realpath()` 必须在 `app` 根目录内；
- 拒绝符号链接；
- 只接受合法 key，不接受请求传入的任意路径；
- 移动失败则回滚数据库操作，不留下“记录已删、文件还在”的半完成状态。

### 2.6 数据库安装与迁移

结论：插件安装采用“迁移文件 + CLI 执行”，不做手工整库导入，也不做后台一键执行。

规则：

- 核心表先 `php cli/migrate.php baseline` 标记一次基线，不补历史迁移文件；
- 之后的表结构变更一律新增迁移文件，一个文件一条语句；
- 表名必须写 `{{prefix}}` 占位符，插件迁移只能操作 `<前缀><key>_` 前缀的表；
- 记录表 `x2_system_migration` 保存 scope、批次、checksum、状态和日志；
- 已执行文件被修改视为漂移，默认拒绝，`--force` 才同步 checksum；
- 执行失败不回滚 DDL，修复后 `--retry` 续跑；
- 插件启用前校验“迁移全部完成 + 声明表存在”，未就绪直接拒绝并提示命令；
- 后台只读展示 `待安装 / 安装中 / 安装失败 / 缺表`，不提供执行按钮；
- 卸载插件不动数据表。

完整说明见 `doc/migration.md`。

### 2.7 Hook / Filter 清单

清单分两部分：

1. **可调用 Hook 点**：业务代码触发、开发人员可监听的 tag；
2. **已注册监听器**：当前哪些模块监听了哪个 tag、优先级、参数个数、来源。

维护方式：

- 新增 `app/Plugin/Service/HookCatalog.php`，集中维护说明；
- 业务代码中的 tag 必须是字符串字面量，禁止变量拼接；
- 新增 `HookInspector` 扫描 `app/` 和 `lib/`，与清单比对；
- 管理页显示“未文档化”“文档有但代码没有”“类型不一致”告警；
- `HookManager` 增加 `listeners()` 只读方法，暴露运行期监听器；
- 生成 `doc/hook-filter.md` 供开发人员直接查阅。

## 3. Demo 插件

目录：

```text
app/Demo/
  Service/ModuleConfig.php
  Service/DemoHooks.php
  Controller/Master/Index.php
  Database/Migrations/2026_12_08_103000_create_demo_note.sql
  Tpls/Master/LayOut.tpl
  Tpls/Master/Index.tpl
```

`ModuleConfig`：

- `key = 'demo'`
- `name = '演示插件'`
- `type = 'plugin'`
- `vendor = 'phpems'`
- `version = '1.0.0'`
- `priority = 80`
- `hookRegistrar = DemoHooks::class`
- `schemaTables = ['demo_note']`

`DemoHooks`：

- 只注册一个 `template.data` Filter，`source = 'demo'`；
- 给模板数据增加 `demoBanner`，不修改业务数据；
- 用于验证“启用后监听器出现、停用后监听器消失”。

页面：

- `/demo/master` 展示一个简单卡片，说明插件已启用；
- 未启用时由路由保护返回 404；
- 后台插件列表可看到 `demo`，初始为停用，启用后可访问。

## 4. 任务清单

| 编号 | 任务 | 主要产出 | 依赖 | 验收 |
| --- | --- | --- | --- | --- |
| T1 | 模块分类基础 | `ModuleConfig`、`ModuleDescriptor` 支持“非 system 即插件” | 无 | 10 个系统模块不变；Demo 显示为插件 |
| T2 | 数据库状态接入 | `ModuleStatus` 读取 `system_app`；`ModuleRegistry` 合并有效状态 | T1 | 有记录按 `appstatus`；插件无记录默认停用 |
| T3 | Hook 与路由生效 | `Router` 插件路由保护；`HookProvider` 按有效状态加载 | T2 | 停用 Demo 后 Hook 不加载、路由 404；启用后恢复 |
| T4 | 插件管理后端 | `app/Plugin` 的 ModuleConfig、PluginManager、控制器 | T1/T2/T3 | 列表、详情、扫描、启停、删除接口可用 |
| T5 | 插件管理页面 | `Index.tpl`：系统/插件分栏、搜索、详情抽屉、操作按钮 | T4 | 页面可完成扫描/启停/删除；系统模块只读 |
| T6 | Hook 清单与校验 | `HookCatalog`、`HookInspector`、`HookManager::listeners()` | T4 | 清单页显示 15 个实际 tag 和监听器；漏写有告警 |
| T7 | Hook 清单页面 | `Hook.tpl`：Action/Filter 分栏、参数、示例、监听器、健康状态 | T6 | 开发人员可搜索、查看、复制示例 |
| T8 | Demo 插件 | `app/Demo` 全套骨架 | T1-T3 | 扫描可见、默认停用、启用后页面可访问 |
| T9 | 文档更新 | `doc/plugin.md`、`doc/hook-filter.md`、本方案 | T4-T7 | 文档与代码一致，无 `response.*` 假 Hook |
| T10 | 验收与回归 | `cli/plugin_check.php`（只读检查）+ 页面/接口验收 | 全部 | `php -l` 通过；启停/删除/404/权限/CSRF 均符合预期 |
| T11 | 数据库迁移 | 迁移记录表、`Migrator`、`cli/migrate.php`、插件 `schemaTables`、启用前置校验、页面只读展示 | T4 | 基线可登记；插件迁移可执行、可重跑；漂移与越权语句被拦截；未就绪插件拒绝启用 |

建议实施顺序：T1 → T2 → T3 → T8 → T4 → T5 → T6 → T7 → T9 → T10。

实现结果（2026-12-07）：

- T1-T8、T10 已落地；`cli/plugin_check.php` 输出 `healthy`，HookCatalog 15 个 tag 均有代码触发点。
- `system_app` 已补 `demo` 行，`appstatus=0`；`user`、`exam` 保持 `appstatus=1` 未改。
- Demo 停用 `/demo/master` 返回 404；启用后返回 200，并渲染 `template.data` 注入的 `demoBanner`。
- 插件列表、Hook 清单和详情接口已接好；列表/清单页面模板已通过编译测试。
- T9 文档已同步：`doc/plugin.md`、`doc/hook-filter.md`、本文档；`AGENTS.md` 未改。

实现结果（2026-12-08，T11 数据库迁移）：

- 新增 `x2_system_migration` 记录表，`baseline` 已登记，表数 51。
- Demo 迁移 `2026_12_08_103000_create_demo_note.sql` 已执行，`x2_demo_note` 已建，状态 `done`，批次 2。
- 重复执行 `executed=0`；改动文件后 `status` 显示 `checksum drifted`，`migrate` 拒绝，`--force` 后恢复。
- 插件迁移越权建表（`x2_bad_scope`）被拦截；`DROP TABLE` 被拦截。
- 临时新增未执行迁移后 Demo 显示“待安装”，`enable` 被拒绝；移除后恢复“已就绪”，启用/停用正常，`demo.appstatus` 已恢复 0。
- `php cli/migrate.php verify` 输出 `clean`；插件列表页与 Hook 页 200，`/demo/master` 仍 404。

## 5. 修改文件列表

### 5.1 修改现有文件

| 文件 | 修改内容 | 风险 |
| --- | --- | --- |
| `lib/Plugin/Module/ModuleConfig.php` | `type` 允许 `system` 或任意合法标识符；非法值回退 `system` 并记日志；补充 key/type 说明 | 中：影响所有模块分类 |
| `lib/Plugin/Module/ModuleDescriptor.php` | `isPlugin()` 改为 `type !== 'system'`；补充系统/插件注释 | 低 |
| `lib/Plugin/Module/ModuleRegistry.php` | 发现模块后合并 `ModuleStatus`；增加 `plugins()`、`systemModules()`、`isRunnable()`；缓存重置 | 中：所有请求都会经过 |
| `lib/Core/Router.php` | 解析控制器前检查插件有效状态；停用/依赖不满足统一 404 | 中：影响插件路由 |
| `lib/Plugin/Hook/HookManager.php` | 只增加 `listeners()` 只读查询方法；不改变注册/执行逻辑 | 低 |
| `doc/plugin.md` | 更新为“`app/Plugin` 管理模块 + `app/<Key>` 插件 + `system_app` 启停 + 目录扫描 + 无 ZIP + 回收站删除” | 低 |
| `doc/插件管理与Hook清单方案.md` | 本文档，记录 v2 决策、任务、文件、边界 | 低 |
| `AGENTS.md` | 修正旧 `PHPEMS\Plugins` 命名空间说明，补充插件管理约定（可选） | 低 |

### 5.2 新增文件

| 文件 | 作用 |
| --- | --- |
| `lib/Plugin/Module/ModuleStatus.php` | 读取 `system_app`，提供 `appcode => appstatus` 映射；数据库失败时安全回退 |
| `app/Plugin/Service/ModuleConfig.php` | 管理模块元数据：`key=plugin`、`type=system` |
| `app/Plugin/Service/PluginManager.php` | 插件列表、详情、扫描、启停、移入回收站、依赖检查、审计 |
| `app/Plugin/Service/HookCatalog.php` | Hook/Filter 中心清单与示例 |
| `app/Plugin/Service/HookInspector.php` | 扫描代码 tag、与清单比对、健康检查 |
| `app/Plugin/Controller/Master/Index.php` | 插件管理页面控制器 |
| `app/Plugin/Controller/Master/Module.php` | 列表/详情/扫描/启停/删除 API |
| `app/Plugin/Controller/Master/Hook.php` | Hook/Filter 清单页面与 API |
| `app/Plugin/Tpls/Master/Index.tpl` | 插件列表页、详情抽屉、扫描/启停/删除操作 |
| `app/Plugin/Tpls/Master/Hook.tpl` | Hook/Filter 清单页、详情抽屉、巡检结果 |
| `app/Plugin/Tpls/Master/LayOut.tpl` | 插件管理后台布局与子菜单 |
| `app/Demo/Service/ModuleConfig.php` | Demo 插件元数据，`type=plugin` |
| `app/Demo/Service/DemoHooks.php` | Demo 的 Hook 注册类，注册 `template.data` Filter |
| `app/Demo/Controller/Master/Index.php` | Demo 后台页面与 `status` JSON 接口 |
| `app/Demo/Tpls/Master/Index.tpl` | Demo 页面模板 |
| `app/Demo/Tpls/Master/LayOut.tpl` | Demo 页面布局 |
| `doc/hook-filter.md` | 开发人员使用的 Hook/Filter 清单文档 |
| `cli/plugin_check.php` | 只读检查：模块分类、system_app 状态、Hook 清单缺失项 |
| `sql/x2_system_migration.sql` | 迁移记录表建表脚本 |
| `lib/Migration/MigrationException.php` | 迁移错误统一异常 |
| `lib/Migration/MigrationFile.php` | 迁移文件解析、命名校验、checksum |
| `lib/Migration/MigrationRepository.php` | 记录表读写、自动建表 |
| `lib/Migration/Migrator.php` | 收集文件、编译校验、前置检查、执行、基线、巡检 |
| `cli/migrate.php` | `status / migrate / baseline / verify` 命令 |
| `app/Demo/Database/Migrations/2026_12_08_103000_create_demo_note.sql` | Demo 示例迁移，保留供测试 |
| `doc/migration.md` | 迁移机制完整说明 |

### 5.3 明确不修改

- 不改 `app/User`、`app/Exam` 等 10 个现有系统模块的业务代码和模板。
- 不改 `db.sql`，不新增/修改现有表字段；插件表通过迁移文件新增（首个为 `x2_system_migration` 与 Demo 示例 `x2_demo_note`）。
- 不改 `vendor/`。
- 不新增 ZIP 上传、解压、远程下载代码。
- 不新增嵌套插件路由，不修改 `MCC()`、`TplProvider`、Composer PSR-4。
- 不把 `system_app` 中 `user`、`exam` 等现有系统记录改成停用。
- 不做插件永久删除；只移动到 `storage/plugin/trash/`。
- 不做插件在线编辑、在线安装、插件市场。
- 不做 Hook 运行期动态注册；`HookProvider` 仍然只 boot 一次并冻结。

## 6. 操作边界

### 6.1 文件系统边界

- 只写 `app/Plugin`、`app/Demo`、`lib/Plugin/Module`、`lib/Core/Router.php`、`doc/`、`cli/plugin_check.php`。
- 扫描只读 `app/*/Service/ModuleConfig.php`，不修改插件文件。
- 删除插件只允许移动 `app/<PluginKey>` 到 `storage/plugin/trash/`，且必须通过 `realpath` 校验。
- 不处理符号链接；发现符号链接直接拒绝。
- 移动前确认目标目录不存在，避免覆盖。
- 移动失败时保留数据库记录，不回滚成“记录已删、文件还在”。

### 6.2 数据库边界

- 只写 `x2_system_app` 的**插件行**：`appcode`、`appname`、`appstatus`、`appsetting`。
- 新增 `x2_system_migration` 只由 CLI 写入；后台只读。
- 插件表只允许通过 `plugin:<key>` 作用域迁移创建，且必须以本插件前缀命名。
- 迁移禁止 `DROP / TRUNCATE / DELETE / UPDATE / REPLACE / RENAME` 等语句。
- 不修改核心表历史结构：核心只做基线，后续变更追加迁移。
- 系统模块行只读：不插入、不更新、不删除 `user`、`exam` 等系统记录。
- 扫描只补齐缺失的插件行，不覆盖已有行的 `appstatus`、`appname`、`appsetting`。
- 启停只改插件行的 `appstatus`，保留 `appsetting`。
- 删除插件时只删除对应插件行。
- 不新增索引、不新增字段、不修改表引擎。
- 所有写操作使用事务；失败回滚。
- 数据库不可用时，系统模块按代码默认值，插件按停用；不阻塞系统页面。

### 6.3 运行与生效边界

- 启停、删除在下一个 HTTP 请求生效。
- 常驻 `scheduler.php`、`worker.php` 不会自动重新加载模块；页面提示需要重启。
- 停用插件只影响插件自身 Hook 和路由，不影响系统模块。
- Hook 注册完成后仍然冻结；后台只能查看，不能动态注册监听器。
- 插件扫描会加载 `ModuleConfig` 类；插件代码是可信任代码，不提供沙箱。

### 6.4 安全边界

- 所有管理接口使用 `Auth@admin`，POST 使用全局 `Csrf`。
- 插件 key 使用正则白名单，拒绝路径字符。
- 删除要求二次确认，服务端按 key 重新校验插件类型、启用状态和依赖。
- 审计日志记录：操作人、时间、动作、插件 key、结果、IP；不记录敏感配置。
- 不提供 ZIP 上传，避免不可信文件进入 `app/`。
- 系统模块在插件管理页只读，不允许删除或停用。

### 6.5 本期不做

- ZIP 上传安装、远程插件市场、插件签名、在线更新。
- 插件依赖版本约束、循环依赖自动修复。
- 嵌套插件包 `app/Plugin/<Vendor>/<Key>`。
- 永久删除插件文件。
- 迁移 rollback / down、后台执行迁移、插件整库 SQL 导入包、跨插件表操作。
- 系统模块启停。
- Hook 运行期动态注册。
- 插件配置编辑界面（`appsetting` 本期只保留，不编辑）。

## 7. 当前 Hook / Filter 基线

### 7.1 Action

| tag | 参数 | 来源 |
| --- | --- | --- |
| `core.boot.after` | `HookManager $manager` | `lib/Plugin/Hook/HookProvider.php` |
| `router.action.before` | `string $class, string $action, array $route` | `lib/Core/Router.php` |
| `router.action.after` | `mixed $result, string $class, string $action, array $route` | `lib/Core/Router.php` |
| `router.exception` | `Throwable $e, string $class, array $route` | `lib/Core/Router.php` |
| `auth.after_user` | `User $user` | `lib/Core/Flow/Auth.php` |
| `model.save.after` | `Model $model, bool $result, bool $isUpdate` | `lib/Rules/Model.php` |
| `model.delete.before` | `Model $model` | `lib/Rules/Model.php` |
| `model.delete.after` | `Model $model, bool $result` | `lib/Rules/Model.php` |
| `model.found` | `Model $model, mixed $id, ?string $dbName` | `lib/Rules/Model.php` |
| `template.before_render` | `?string $tpl, array $data` | `lib/Core/Flow/Tpl.php` |

### 7.2 Filter

| tag | 参数 | 返回 | 来源 |
| --- | --- | --- | --- |
| `model.save.before` | `array $properties, Model $model, bool $isUpdate` | `array` | `lib/Rules/Model.php` |
| `template.data` | `array $data, array $result, ?string $tpl` | `array` | `lib/Core/Flow/Tpl.php` |
| `paper.setting.data` | `mixed $setting, array $data` | `array` | `app/Exam/Controller/Master/Paper.php` |
| `paper.questions.data` | `array $questions, ExamPaper $paper, array $examsetting` | `array` | `app/Exam/Controller/Master/Paper.php` |
| `paper.export.questions` | `array $questions, ExamPaper $paper, array $questionTypes` | `array` | `app/Exam/Controller/Master/Paper.php` |

注意：`doc/plugin.md` 中现有的 `response.before_export`、`response.data`、`response.error` 在代码中没有触发点，本期从文档移除，等实现后再补回清单。

## 8. 验收标准

1. `app/Plugin` 页面可打开，系统模块和插件可通过类型筛选区分。
2. 10 个系统模块仍为 `type=system`，页面只读，状态不受插件管理操作影响。
3. `app/Demo` 被扫描后发现，初始 `appstatus=0`；启用后 `appstatus=1`。
4. 停用 Demo 后 `/demo/master` 返回 404，`template.data` 监听器消失；启用后恢复。
5. 扫描不会覆盖 `system_app` 中已有 `user`、`exam` 记录的状态和配置。
6. 删除 Demo 后，目录被移动到 `storage/plugin/trash/`，对应 `system_app` 行被删除，页面不再显示。
7. 删除系统模块、删除未停用插件、删除被依赖插件均被拒绝。
8. Hook 清单页显示 15 个实际 tag；人为漏写一条时出现“未文档化”告警。
9. 非管理员访问返回 403；缺少 CSRF 的 POST 返回 403。
10. `php -l` 覆盖所有新增/修改 PHP 文件；`cli/plugin_check.php` 输出无错误。
11. `doc/plugin.md`、`doc/hook-filter.md` 与代码一致。
12. 插件启用且入口有效时列表出现“管理”，可打开 `/demo/master`；停用后按钮消失，直接访问仍 404。
13. `php cli/migrate.php baseline` 只登记一次基线；重复执行不覆盖。
14. `php cli/migrate.php migrate` 重复执行输出 `executed=0`；改动已执行文件后 `status` 显示漂移、`migrate` 拒绝、`--force` 可同步。
15. 插件迁移操作非本插件前缀表、或包含 `DROP/TRUNCATE/DELETE` 时被拒绝。
16. 存在未执行迁移或声明表缺失时，插件显示“待安装/缺表”，`enable` 被拒绝并提示命令。
17. `php cli/migrate.php verify` 输出 `clean`；插件列表页、Hook 页可正常打开。

## 9. 已确认结论

1. 系统模块在插件管理页只读，`appstatus` 只控制插件。
2. 删除 = 移入 `storage/plugin/trash/` 回收站，本期不做永久删除。
3. 新插件首次扫描默认停用，必须管理员手动启用。
4. 不做 ZIP 上传；插件由开发者/运维放入 `app/<PluginKey>` 后扫描发现。
