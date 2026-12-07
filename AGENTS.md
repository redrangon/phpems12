# AGENTS.md

本文件为 AI 编码助手（iFlow CLI）提供本仓库的上下文与开发约定。修改代码前请先通读本文件。

## 项目概述

- **项目名称 / 包名**：`phpems/phpems`，版本 `12.0.0`
- **项目类型**：PHP 代码项目 —— 基于自研 MVC 框架的**在线考试 / 教育管理系统**（前台 `App` + 后台 `Master`）
- **最低 PHP 版本**：`>= 8.2`（大量使用 `readonly`、`match`、枚举式写法、类型联合）
- **架构模式**：单入口 + 前端控制器（Front Controller）+ DI 容器 + 流程（Flow）中间件链 + 自研模板引擎
- **命名空间（PSR-4）**：
  - `PHPEMS\App\` → `app/`（业务模块）
  - `PHPEMS\Lib\` → `lib/`（框架内核）
  - `PHPEMS\Plugins\` → `plugins/`（插件，当前目录尚未创建）
  - `PHPEMS\Tests\` → `tests/`（仅开发环境，当前目录尚未创建）
- **前端**：原生 ES Module + Web Components（Lit），使用 importmap 直接加载，**无打包/构建步骤**

### 主要依赖

- 运行时：`guzzlehttp/guzzle`、`phpmailer/phpmailer`、`endroid/qr-code`、`dragonmantank/cron-expression`、`wechatpay/wechatpay`、`alipaysdk/easysdk`
- PHP 扩展：`pdo`、`redis`、`mbstring`、`fileinfo`、`gd`、`openssl`、`zip`、`curl`、`simplexml`、`dom`、`libxml`、`ctype`、`json`
- 开发：`phpunit/phpunit ^9.5`、`mockery/mockery ^1.5`、`phpstan/phpstan ^1.10`

## 目录结构

```
app/                 业务模块（每个模块 = 一个顶级命名空间）
  <Module>/
    Controller/{Master,App}/   控制器：Master=后台，App=前台接口
    Service/Model/             ActiveRecord 模型
    Service/                   业务 Service（如 UserService、ExamService）
    Tpls/{Master,App}/        模板文件（.tpl）
    Service/Event/            事件类（如 app/Task/Service/Event）
boot/                bootstrap：boot.php（Web）、cli.php（CLI）、helpers.php（全局辅助函数）
cli/                 CLI 生成器与脚本（generate_controller/model/lisence/questions）
doc/                 框架使用文档（controller.md、model.md、process_tasks_help.md、xlsx_helper.md）
lib/                 框架内核
  Auth/              认证与 JWT（Auth、NativeJwt、Drivers/）
  Config/            Config 基类 + DataBase/ + Site/ + Pay/
  Core/              Router、Disclose、Request/、Flow/
  DataBase/          DB、DBProvider、QueryBuilder、RedisClient
  DI/                极简 DI 容器
  Http/              Cookie
  Rules/             Controller / Model / ControllerInterface / Message 抽象基类
  Session/           会话驱动
  Tpl/               自研模板引擎（Tpl.php、TplProvider.php）
  Utils/             Excel、File、Pay、Qrcode、Validator、Crypto、Messenger、Office 等
resources/
  components/base/   ~45 个 pe-* Web Components（Lit）
  components/core/   lit.min.js、pe-core.js、pe-request.js、pe-utils.js、pe-theme.css
  styles/phpems/     站点样式与字体
storage/             运行时产物：logs/、templates/（模板编译缓存）、cert/、face/、attach/、tmp/
task/                常驻任务进程脚本（scheduler.php、worker.php、stoper.php）与文档
vendor/              Composer 依赖（勿手工修改）
```

## 构建与运行

### 安装依赖

```bash
composer install
```

### Web 运行

- 入口文件：`index.php` → `boot/boot.php`
- 服务器需将**站点根目录指向本仓库根目录**（Apache 配置见 `.htaccess`，`RewriteBase /compe12`）。
- 重写规则会放行 `uploads|assets|public`、`robots.txt|sitemap.xml` 及静态资源后缀，其余请求全部重写到 `index.php`。

### CLI 运行

CLI 脚本统一通过 `require boot/cli.php` 引导（仅绑定 DI，不执行 `Router::dispatch()`）：

```bash
# 生成控制器
php cli/generate_controller.php --module=User --type=Master --controller=User

# 生成模型（支持多表，逗号分隔；读取数据库真实表结构，表名不含前缀）
php cli/generate_model.php --module=User --table=user,user_group

# 其他生成器
php cli/generate_lisence.php
php cli/generate_questions.php
```

> **`cli/generate_controller.php` 的模板已过时，生成结果无法直接运行**。它会产出非静态的
> `getRoutes()` / `withFlows()` / `withOutFlows()`、非静态的 `protected array $publicFlows`，
> 并重新声明 `protected Json $request;`，这三处都会触发 PHP Fatal error。
> 使用后必须手工改为 `static protected array $publicFlows = [...]`、`static public function getRoutes(): array`、
> `static public function withFlows($action = 'index'): array`（返回 `static::$publicFlows`），
> 并删除 `$request` 属性声明。可直接以 `app/User/Controller/Master/User.php` 为模板。
> `cli/generate_model.php` 的输出则与 `lib/Rules/Model.php` 约定一致，可放心使用。

### 后台任务 / 常驻进程

```bash
php task/scheduler.php once   # 单次执行（推荐，配合 Supervisor / 计划任务）
php task/scheduler.php        # 持续运行（默认 once）
php task/worker.php           # 任务消费 worker
php task/stoper.php           # 停止服务
```

详见 `task/任务系统 CLI 脚本使用文档.md`、`task/PHP 任务调度服务 (ScheduleService) 帮助文档.md`、`doc/process_tasks_help.md`。

### 测试与静态分析（composer scripts）

```bash
composer test              # phpunit
composer test:unit         # 仅 Unit 套件
composer test:integration  # 仅 Integration 套件
composer test:coverage     # 生成 coverage 报告
composer analyze           # phpstan analyse lib app --level=5
```

> 注意：`tests/` 与 `phpunit.xml` 当前尚未创建；如需运行测试，请先补齐这些文件。

## 框架核心机制

### 请求生命周期

```
index.php
  → define PEPATH / PE_VERSION
  → boot/boot.php
      → composer autoload + boot/helpers.php
      → DI 绑定（RequestInterface、mysql.default、mysql.phpems、redis.default、tpl.default、style.default）
      → Router::regFlow(['Init'])
      → Router::dispatch()
          → 解析路由 → 解析控制器类 → 组装并执行 Flow 中间件链 → 调用 action
          → Disclose::export($result)   # 统一输出 JSON 或渲染 TPL
```

### 路由

- 规则：`/{module}/{type}/{controller}/{action}`，例如 `/user/master/user/data`
- 插件：`/plugins/{name}/{type}/{controller}/{action}`
- 控制器类名：`PHPEMS\App\{Module}\Controller\{Type}\{Controller}`，`{Type}` 为 `Master`（后台）或 `App`（前台）
- 路由片段仅允许 `\w+`，会被转为**小写**；`action` 缺省为 `index`
- 路由解析由 `lib/Core/Request/` 负责：
  - `Json.php`：读取 `php://input` 的 JSON body，从 `PATH_INFO` 取路由
  - `Request.php`：从 `$_GET['route']` 取路由（`-` 分隔）
  - `RequestProvider` 依据 `Site::responseType` 自动选择（当前配置为 `json`）
- `boot/helpers.php` 的 `r()` 提供默认值：非插件路由补全为 `[core, app, index]`，插件路由补全为 `[plugins, app, index]`

### 流程（Flow）中间件

- 位置：`lib/Core/Flow/`，现有 `Init`、`Auth`、`Json`、`Tpl`、`Course`、`Exam`
- 每个 Flow 是一个可调用对象，典型签名为 `handle(callable $next)`，返回 `$next()`
- 组装顺序：`全局 flows + 控制器的 withFlows($action)` → 去掉 `withOutFlows($action)` → `array_reverse()` → 逐层包裹成闭包链
- 命名支持 `Class@method`，默认方法为 `handle`（如 `Auth@admin`、`Json`、`Tpl`）
- 异常统一由 `Router::dispatch()` 捕获，写入 `Site::errorLogPath` 后交给 `Disclose::export()` 输出

### 响应与输出（`lib/Core/Disclose.php`）

- `Site::responseType = 'json'`（当前）：输出 `application/json`
  - Flow `Json` 会把业务返回值包裹为 `{ "code": 200, "data": <返回值> }`；若返回值含 `msg` 则提升为顶层 `msg` 并从 `data` 中移除
  - 异常：`PDOException` → `{ code: 300, error: "数据库执行错误" }`；其他 `Throwable` → `{ code, error: 消息 }`
  - 会通过 `Auth::enforceRotation()` 轮换令牌，并可能附带顶层 `token` 字段
- `responseType = 'tpl'`：调用 `TplProvider` 渲染模板（`Tpl` Flow 会直接 `render()` 并 `exit()`）

## 开发约定

### 控制器（Controller）

- 继承 `PHPEMS\Lib\Rules\Controller`，实现 `PHPEMS\Lib\Rules\ControllerInterface`
- **必须使用 `static` 声明**（基类与接口均为静态，写成非静态会导致 PHP Fatal error）：
  - `static protected array $publicFlows = ['Auth@admin','Json'];`：默认启用的 Flow 列表
  - `static public function getRoutes(): array`：`action 名 => 方法名` 映射
  - `static public function withFlows($action = 'index'): array`：`return $flows[$action] ?? static::$publicFlows;`
  - `static public function withOutFlows($action = 'index'): array`：`return $outFlows[$action] ?? [];`
- **不要重新声明 `$request` 属性**：基类构造函数已声明 `protected RequestInterface $request`，子类以不同类型重新声明会触发 Fatal error
- 基类构造函数自动注入 `RequestInterface`（由 DI 提供），在方法内以 `$this->request` 使用
- 方法名与路由 key 大小写可以不一致（如 `'modify' => 'modify'`、`'add' => 'Add'`、`'password' => 'modifyPassword'`），以 `getRoutes()` 映射为准
- 参考实现：`app/User/Controller/Master/User.php`（JSON CRUD）、`app/Core/Controller/Master/Index.php`（TPL）
- **action 必须返回数组**：JSON 接口返回业务数据数组；模板接口返回 `['tpl' => '模板名', 'data' => [...]]`
- 校验/业务失败使用 `error(['error' => '提示', 'code' => 300])` 或 `error('提示')` 抛出，由框架统一转换输出

### 模型（Model）

- 继承 `PHPEMS\Lib\Rules\Model`，采用 ActiveRecord 风格
- 需声明：`protected static $dbName = 'mysql.default'`、`$dbTable`、`$primaryKeys`、`$defaultValues`、`$rules`、`$ruleMessages`
- 常用 API：
  - `Model::fill($data)`：补齐默认值；`Model::fillWithInit($data)`：补齐默认值并实例化
  - `Model::validate($data)`：按 `$rules` 校验，失败抛出首条错误；实例方法 `toValidate()`
  - `Model::find($id, $dbName = null)`：按主键查找，返回实例（未找到为空实例）
  - `$model->save()` / `$model->delete()`：自动区分 insert / update（依据主键是否存在）
  - `Model::getQuery()->...`：返回 `QueryBuilder`，支持 `where`、`whereIn`、`orderBy`、`paginate($page, $limit)` 等；实例未定义的方法会通过 `__call` 转发给 `QueryBuilder`
  - `$model->属性名` 读写会**自动转小写**；`getRaw()` 获取原始数组
- 业务查询建议封装在 `Service/` 中（如 `UserService::getUserWithGroupQuery()`）
- 字段规则参考 `app/User/Service/Model/User.php`

### 请求对象（`$this->request`）

- 属性式读取：`$this->request->field`（等价于 `get('field')`）
- 方法：`get($key)`、`getRaw()`、`getRawInput()`、`getUser()`、`setUser()`、`getFile($key)`、`getFiles()`、`getRoute($key)`、`getStore()` / `setStore()`
- 上传文件统一封装为 `FileUploader`（`lib/Utils/FileService/`）

### 依赖注入（DI）

- 容器：`PHPEMS\Lib\DI\DI`，全局辅助函数 `DI($class, $args = null)`
- 已绑定键：`RequestInterface`、`mysql.default`、`mysql.phpems`、`redis.default`、`tpl.default`、`style.default`
- 优先使用构造器注入或 `DI(...)`，不要在业务代码里直接 `new` 数据连接 / 请求对象

### 全局辅助函数（`boot/helpers.php`）

| 函数 | 说明 |
| --- | --- |
| `r($route)` | 规范化路由数组并补全默认段 |
| `DI($class, $args = null)` | 从容器解析实例 |
| `e($str)` | HTML 转义输出（`htmlspecialchars`，`ENT_QUOTES`，UTF-8） |
| `error(string\|array $msg)` | 抛出业务异常，交由统一输出层处理 |
| `vite($baseDir = '')` | 扫描 `public/assets/main*.js` 返回入口文件名 |

### 路由 / 常量

- 常量：`PEPATH`（项目根）、`PE_VERSION`、`TIME`、`SSL`
- 时区在 `Flow\Init` 中固定为 `Asia/Shanghai`

## 模板引擎（`lib/Tpl/Tpl.php`）

- 模板目录：`app/{Module}/Tpls/{Type}/`（插件为 `plugins/{Name}/Tpls/{Type}/`）
- 编译缓存：`storage/templates/app/{Module}/{Type}/`（插件为 `storage/templates/plugins/{Name}/{Type}/`）
- 由 `TplProvider::Create()` 依据当前路由自动定位目录
- 语法：
  - 继承 / 区块：`{extends file="LayOut"}`、`{block name="masterContent"}...{/block}`
  - 引入：`{include file="xxx"}`；注释：`{* ... *}`
  - 变量：`{$var}`（默认经 `e()` 转义）、点号访问 `{$user.username}`、修饰符 `{$name|upper}`、`{$text|truncate:20}`
  - 控制结构：`{foreach}`、`{if}`、`{for}`、`{while}`；原样输出：`{literal}...{/literal}`
  - **`{php}` 标签已被永久禁用**，会被替换为 HTML 注释，请勿使用
- 常用修饰符：`upper`、`lower`、`capitalize`、`truncate`、`strip`、`nl2br`、`date`、`default`、`json_encode`、`count`、`implode`、`nofilter`，以及任意同名 PHP 函数
- 参考模板：`app/Core/Tpls/Master/Index.tpl`、`app/Core/Tpls/Master/LayOut.tpl`

## 前端组件（Lit Web Components）

- 组件目录：`resources/components/base/pe-*.js`，核心运行时在 `resources/components/core/`
- 命名与实现约定：
  - 组件类继承 `Pe.LitElement`（即 Lit 的 `LitElement`）
  - 使用 `static properties` 声明响应式属性，`static styles = css\`...\`` 定义样式
  - 样式变量统一使用 `--pe-*` CSS 自定义属性（主题见 `core/pe-theme.css`）
  - 对外事件通过 `Pe.emit(this, 'pe-xxx')` 派发（`bubbles: true, composed: true`）
  - 文件末尾使用 `Pe.define('pe-xxx', PeXxx)` 注册自定义元素
- 加载方式（**按端 + 按职能分组，模板里不再写组件 import**）：
  - 聚合入口在 `resources/components/module/`：`desktop.core|base|form|picker|data|rich.js`、`phone.core|base|form|data.js`。每个入口用 `import` 汇总一组组件，首行 `import './<端>.core.js'` 保证 `Pe.define` 先就绪，不依赖 `<script>` 的排列顺序
  - `lib/Utils/Style.php` 负责注入：`$globalJsFiles` 只保留 importmap，`$defaultJsFiles` 按 `app`/`master`/`phone` 注入 core + base（`master` 另加 form/picker/data/rich）
  - 模块间差异由 `ModuleConfig::getStyle()` 的 `js` 追加档位；只被个别模块使用的重组件（如 `pe-camera`、编辑器）在对应 `ModuleConfig` 单件引入
  - 自写 `<head>` 的独立布局/整页（9 个 `Tpls/Master/LayOut.tpl`、`app/Exam/Tpls/App/Paper.tpl`）不走 `{$style.js}`，需自行挂同一批分组入口
  - 组件一旦归入某档，**不要**再在模板或页面里逐个 `import`；本项目同时在线规模有限，分组带来的冗余可以接受，不按单页体积做取舍
- 前端请求封装：`resources/components/core/pe-request.js`（基于 `fetch`，默认发送 `X-Requested-With: JSONHttpRequest`，自动 JSON 化 body）；单例由 `desktop.core.js` / `phone.core.js` 统一挂到 `window.Pe.request`，页面直接调用 `Pe.request.post(...)`，**不要**再手写 `Pe.request = peRequest`，也不要覆盖 `Pe.request.post`
- 新增组件时：加入 `module/` 下对应的档位文件即可

## 配置

- `lib/Config/` 下为纯 PHP 配置类，均继承 `PHPEMS\Lib\Config\Config`
- 数据库：`lib/Config/DataBase/MySql.php`（`default` 连接：MySQL，字符集 `utf8mb4`，**表前缀 `x2_`**）、`Redis.php`
- 站点：`lib/Config/Site/Site.php` —— 关键项包括 `baseUri`、`responseType`（当前 `json`）、`errorLogPath`（`storage/logs/error.log`）、`AILogPath`、`tmpDir`、证书 / 人脸图片保存路径、`wasmKeyFile`
- 其他：`lib/Config/Site/{AI,Attach,Cookie,Face,Mail}.php`、`lib/Config/Pay/`
- **注意**：配置文件当前包含明文数据库口令等敏感信息，请勿在提交、日志或回复中扩散

## 数据库约定

- 表前缀 `x2_`（模型 `$dbTable` 只写不含前缀的表名）
- 考试相关存在**按科目分表**的命名：`questions_{subjectid}`、`quest2knows_{subjectid}`（见 `doc/process_tasks_help.md`）
- 模型生成器会自动推断 `$defaultValues` / `$rules`（`required`、`integer`、`float`、`string`、`date`）

## 编码规范

- 严格遵循 PSR-4 目录与命名空间映射；类名 `StudlyCaps`，文件名与类名一致
- 方法名与路由 key 存在混用大小写的情况（如 `getRoutes()` 中 `'add' => 'Add'`、`'modify' => 'modify'`），**修改时以现有映射为准，不要擅自统一**
- 注释、错误提示、文档使用中文；错误提示面向终端用户，应简明友好
- 仅做被要求的最小改动，避免无关重构；不要引入未使用的抽象、兼容层或 `_` 前缀变量
- 只信任内部代码与框架保证，在系统边界（用户输入、外部接口）做校验
- 不要手改 `vendor/`；依赖变更通过 `composer.json` 管理

## 变更检查清单

1. 新增模块/控制器/模型时优先使用 `cli/generate_*.php` 生成骨架，再补业务逻辑；**控制器生成结果必须按上文修正为 `static` 写法**
2. JSON 接口务必确认是否启用 `Json` Flow（否则返回结构不符合前端约定）
3. 涉及登录态的后台接口需保留 `Auth@admin`（或对应权限 Flow）
4. 模板改动检查是否使用了 `{php}`（禁用）或漏写转义修饰符
5. 前端组件新增或调整后，确认 `resources/components/module/` 中对应档位已包含该组件；模板与页面内不应再出现组件 `import`
6. 提交前运行 `composer analyze`（PHPStan level 5）；测试目录就绪后运行 `composer test`

## vibe coding
1. 出现token上限截断，分批写入文件
2. 校验参数是否缺失，缺失考虑由于token上限截断，尝试分批写入。

## 会话交接
- 涉及「试卷管理 `app/Exam/Tpls/Master/Paper.tpl`」时，先读 `skill/session-handoff.md`（含功能状态、函数定位、接口契约、踩坑清单），避免重复扫描源码。
