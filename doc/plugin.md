# Plugin、Hook 与 Filter 使用文档

本文档介绍 PHPEMS 当前采用的模块扩展机制，以及 Hook / Filter 的注册、执行和调试方式。

## 1. 设计定位

系统不再单独使用外层 `plugins/` 目录。所有扩展模块统一放在 `app/` 下，复用现有的：

- `PHPEMS\App\` Composer 命名空间；
- `app/<Module>/Controller/...` 路由约定；
- `app/<Module>/Tpls/...` 模板约定；
- `app/<Module>/Service/...` 服务约定。

“系统模块”和“插件模块”的区别只体现在模块配置的 `type` 字段上：

- `system`：系统模块；
- `plugin`：插件模块。

当前阶段 `type` **只作为标识**，不提供后台启停。也就是说：

- `type` 不会影响 Hook 是否注册；
- `type` 不会影响路由是否可访问；
- 一个 `plugin` 模块仍然可以通过 `/模块/类型/控制器/方法` 访问；
- Hook 是否加载只取决于模块的 `enabled` 和 `hookRegistrar`。

如果以后要支持后台停用插件，需要额外在 Router 或前置 Flow 中增加模块启用检查。现阶段不要误以为修改 `type` 就能停用插件。

## 2. 目录结构

```text
lib/Plugin/
  Hook/
    Hook.php              # 业务使用的门面
    HookManager.php       # 注册表、Action / Filter 执行、错误日志
    HookProvider.php      # 启动阶段加载模块 Hook
  Module/
    ModuleConfig.php      # 模块配置基类
    ModuleDescriptor.php  # 模块元数据对象
    ModuleRegistry.php    # 扫描 app 模块配置

app/<Module>/Service/
  ModuleConfig.php        # 模块元数据
  Hook/
    <Module>Hooks.php     # 可选的 Hook 注册类
```

模块配置扫描路径固定为：

```text
app/<Module>/Service/ModuleConfig.php
```

没有配置类的模块按“系统模块、启用、无 Hook”处理，保证旧模块可以逐步接入。

## 3. ModuleConfig

每个模块在 `Service` 下增加一个 `ModuleConfig` 类，继承 `PHPEMS\Lib\Plugin\Module\ModuleConfig`。

### 3.1 系统模块示例

```php
<?php

namespace PHPEMS\App\Exam\Service;

class ModuleConfig extends \PHPEMS\Lib\Plugin\Module\ModuleConfig
{
    protected static string $key = 'exam';
    protected static string $name = '考试';
    protected static string $type = 'system';
}
```

### 3.2 带 Hook 的插件模块示例

```php
<?php

namespace PHPEMS\App\Demo\Service;

use PHPEMS\App\Demo\Service\Hook\DemoHooks;

class ModuleConfig extends \PHPEMS\Lib\Plugin\Module\ModuleConfig
{
    protected static string $key = 'demo';
    protected static string $name = '演示模块';
    protected static string $type = 'plugin';
    protected static string $vendor = 'acme';
    protected static int $priority = 20;
    protected static ?string $hookRegistrar = DemoHooks::class;
}
```

### 3.3 可用字段

| 字段 | 说明 |
| --- | --- |
| `key` | 模块标识，必须和路由段一致，例如 `exam` |
| `name` | 模块显示名称 |
| `type` | `system` 或 `plugin`，当前只作为标识 |
| `enabled` | 是否启用；HookProvider 会跳过未启用模块 |
| `vendor` | 来源标识，插件建议填写 |
| `priority` | 模块注册顺序，数字越小越先注册；监听器内部仍以 Hook 优先级为准 |
| `requires` | 依赖模块 key 列表；依赖未启用时跳过该模块的 Hook |
| `hookRegistrar` | Hook 注册类名，必须提供静态 `register()` 方法 |
| `version` | 可选版本号 |
| `path` | 由 ModuleRegistry 自动填充，配置类不需要填写 |

`ModuleConfig` 只保存静态元数据，不要在配置类里查数据库、读取 Request 或执行复杂逻辑。

## 4. Hook 注册类

模块需要 Hook 时，在 `Service/Hook/<Module>Hooks.php` 中提供一个静态 `register()` 方法。

```php
<?php

namespace PHPEMS\App\Demo\Service\Hook;

use PHPEMS\Lib\Plugin\Hook\HookManager;

final class DemoHooks
{
    public static function register(HookManager $manager): void
    {
        $manager->addAction(
            'core.boot.after',
            static function (HookManager $hookManager): void {
                // 这里做启动后的轻量初始化
            },
            10,
            1,
            'demo'
        );

        $manager->addFilter(
            'response.data',
            static function (array $data, array $payload): array {
                $data['demo'] = true;
                return $data;
            },
            10,
            2,
            'demo'
        );
    }
}
```

注册顺序由 `HookProvider` 控制：

1. 读取 `ModuleRegistry::enabled()`；
2. 检查 `requires` 依赖；
3. 调用模块的 `hookRegistrar::register()`；
4. 冻结 Hook 注册表；
5. 触发 `core.boot.after`。

注册完成后不允许再新增监听器，运行期注册会记录日志并忽略。

## 5. Action 与 Filter

### 5.1 Action

Action 用于“发生了某件事”的通知，监听器返回值被忽略。

```php
Hook::addAction(
    'model.save.after',
    static function ($model, bool $result, bool $isUpdate): void {
        if (!$result) {
            return;
        }
        // 记录审计日志、发送通知、清理缓存等
    },
    10,
    3,
    'demo'
);

Hook::doAction('model.save.after', $model, true, false);
```

### 5.2 Filter

Filter 用于逐级变换一个值，监听器必须返回新值。

```php
Hook::addFilter(
    'response.data',
    static function (array $data, array $payload): array {
        $data['server_time'] = date('Y-m-d H:i:s');
        return $data;
    },
    20,
    2,
    'demo'
);

$data = Hook::applyFilters('response.data', $data, $payload);
```

Filter 规则：

- 第一个参数是当前值；
- 后续参数是上下文；
- 必须返回新值；
- 返回 `null` 被视为“未修改”，系统保留上一个值并记录警告；
- 如果需要清空数据，请返回空数组、空字符串等明确值，不要返回 `null`；
- 监听器抛异常时，系统记录日志并保留上一个值，继续执行后续监听器。

### 5.3 优先级与参数个数

- 默认优先级为 `10`，数字越小越先执行；
- 同优先级按注册顺序执行；
- `acceptedArgs` 控制监听器最多接收几个参数；
- Filter 的第一个参数固定为当前值；
- 如果监听器声明了两个参数，注册时应把 `acceptedArgs` 设为 `2`。

```php
Hook::addFilter(
    'paper.questions.data',
    static function (array $questions, $paper, array $examsetting): array {
        return $questions;
    },
    10,
    3
);
```

### 5.4 回调形式

支持以下回调：

```php
// 闭包
Hook::addAction('demo.event', static function (): void {
});

// 静态类方法
Hook::addAction('demo.event', [DemoHooks::class, 'onDemo']);

// 非静态类方法，通过 DI 实例化
Hook::addAction('demo.event', 'PHPEMS\\App\\Demo\\Service\\Hook\\DemoHooks@onDemo');

// 普通可调用函数
Hook::addAction('demo.event', 'demo_function');
```

非静态类方法需要确保该类可以被 DI 正常实例化。不要在监听器里依赖“当前请求一定存在”的隐藏状态，必要上下文请通过参数传入。

## 6. 已提供的 Hook 标签

### 6.1 生命周期与请求

| 标签 | 类型 | 参数 | 说明 |
| --- | --- | --- | --- |
| `core.boot.after` | Action | `HookManager` | Hook 注册完成并冻结后触发 |
| `router.action.before` | Action | `$class, $action, $route` | 控制器方法执行前，Auth 等 Flow 已执行 |
| `router.action.after` | Action | `$result, $class, $action, $route` | 控制器成功返回后；控制器内部直接 exit 的文件下载等操作不会触发 |
| `router.exception` | Action | `Throwable $e, $class, $route` | 路由捕获异常后、写错误日志前 |
| `auth.after_user` | Action | `User $user` | Auth Flow 确认用户身份后 |
| `response.before_export` | Action | `array $payload` | Disclose 输出前；模板页不走这里 |
| `response.data` | Filter | `$data, array $payload` | 成功 JSON 响应的 data，不能修改 code / msg |
| `response.error` | Action | `array $payload` | 错误响应输出前 |
| `template.data` | Filter | `$data, array $result, ?string $tpl` | 模板渲染前的数据 |
| `template.before_render` | Action | `?string $tpl, array $data` | 模板实际渲染前 |

### 6.2 Model

| 标签 | 类型 | 参数 | 说明 |
| --- | --- | --- | --- |
| `model.save.before` | Filter | `$properties, $model, bool $isUpdate` | 写入前修改属性数组 |
| `model.save.after` | Action | `$model, bool $result, bool $isUpdate` | 保存后触发，`result` 表示是否成功 |
| `model.delete.before` | Action | `$model` | 删除前 |
| `model.delete.after` | Action | `$model, bool $result` | 删除后 |
| `model.found` | Action | `$model, $id, ?string $dbName` | `Model::find()` 找到记录后 |

`model.save.before` 是通用写过滤器，风险较高。身份、权限、租户、金额、支付状态等安全字段不要通过它修改，应使用业务 Service 的专用扩展点。

### 6.3 试卷业务

| 标签 | 类型 | 参数 | 说明 |
| --- | --- | --- | --- |
| `paper.setting.data` | Filter | `$setting, array $data` | 新增或修改试卷时，保存前的 examsetting |
| `paper.questions.data` | Filter | `$questions, ExamPaper $paper, array $examsetting` | 后台看题数据，返回后会同步 lite 顺序 |
| `paper.export.questions` | Filter | `$questions, ExamPaper $paper, array $questionTypes` | 导出 docx 前的题型题目数据 |

## 7. 常用案例

### 7.1 监听模型保存，写入审计日志

```php
<?php

namespace PHPEMS\App\Demo\Service\Hook;

use PHPEMS\Lib\Plugin\Hook\HookManager;

final class DemoHooks
{
    public static function register(HookManager $manager): void
    {
        $manager->addAction(
            'model.save.after',
            static function ($model, bool $result, bool $isUpdate): void {
                if (!$result) {
                    return;
                }
                $table = $model::getTableName();
                file_put_contents(
                    PEPATH . '/storage/logs/model-audit.log',
                    date('Y-m-d H:i:s') . " {$table} " . ($isUpdate ? 'update' : 'insert') . "\n",
                    FILE_APPEND
                );
            },
            10,
            3,
            'demo'
        );
    }
}
```

注意：这段只记录表名，不记录字段值，避免把密码、令牌等敏感数据写进日志。

### 7.2 给 JSON 响应增加统一字段

```php
$manager->addFilter(
    'response.data',
    static function (array $data, array $payload): array {
        if (($payload['code'] ?? 0) === 200) {
            $data['server_time'] = date('c');
        }
        return $data;
    },
    10,
    2,
    'demo'
);
```

只修改 `data`，不要尝试在 `response.data` 里修改 `code` 或 `msg`。

### 7.3 模板渲染前补充公共数据

```php
$manager->addFilter(
    'template.data',
    static function (array $data, array $result, ?string $tpl): array {
        $data['currentYear'] = date('Y');
        return $data;
    },
    10,
    3,
    'demo'
);
```

### 7.4 保存试卷前规范题型顺序

```php
$manager->addFilter(
    'paper.setting.data',
    static function ($setting, array $data): array {
        if (!is_array($setting)) {
            $setting = [];
        }
        $setting['lite'] = array_values(array_unique(array_map(
            'intval',
            (array)($setting['lite'] ?? [])
        )));
        return $setting;
    },
    10,
    2,
    'demo'
);
```

这个过滤器适合做数据归一化，不要在这里绕过业务校验直接写库。

### 7.5 调整后台看题的题型分组

```php
$manager->addFilter(
    'paper.questions.data',
    static function (array $questions, $paper, array $examsetting): array {
        // 示例：把题型 3 放到最前面，其余保持原顺序
        if (!isset($questions[3])) {
            return $questions;
        }
        $first = [3 => $questions[3]];
        unset($questions[3]);
        return $first + $questions;
    },
    10,
    3,
    'demo'
);
```

控制器会根据过滤后的数组重新生成 `lite` 顺序，因此前台展示、答案页和成绩页会跟随新的分组顺序。

### 7.6 监听异常并接入外部错误平台

```php
$manager->addAction(
    'router.exception',
    static function (\Throwable $e, string $class, array $route): void {
        // 这里只上报，不要修改异常，也不要输出敏感参数
        // report_error($e, $class, $route);
    },
    10,
    3,
    'demo'
);
```

### 7.7 移除监听器与测试

```php
Hook::removeFilter('response.data', $callback, 10);
Hook::removeAction('model.save.after', $callback, 10);
```

测试时可以调用 `HookProvider::reset()` 清空注册表和模块缓存，再重新注册测试监听器：

```php
\PHPEMS\Lib\Plugin\Hook\HookProvider::reset();
```

## 8. 错误处理与性能

- 单个 Action 监听器抛异常：记录日志，继续执行后续监听器；
- 单个 Filter 监听器抛异常：记录日志，保留上一个值，继续执行后续监听器；
- Filter 返回 `null`：记录警告，保留上一个值；
- 同一标签递归超过 20 层：记录日志并停止继续执行；
- 注册完成后 Hook 表冻结，运行期注册会被忽略并记录日志。

没有监听器时，Action 和 Filter 会直接返回，不产生额外业务开销。模块扫描结果在单次请求内静态缓存，不查数据库，也不做目录递归扫描。

日志写入：

```text
storage/logs/error.log
```

日志中会出现 `[plugin]` 或 `[hook]` 前缀，包含标签、来源模块和错误信息，不会默认记录监听器参数。

## 9. 安全边界

- 认证、权限、管理员身份、会话身份、支付金额、支付状态、订单状态等安全敏感值，建议只用 Action 观察，不要用 Filter 修改；
- `model.save.before` 只适合做字段归一化，不适合做权限绕过或金额改写；
- Hook 监听器只能来自代码中的显式注册，不能来自请求参数、数据库配置或后台上传；
- 模块代码和系统代码处于同一个 PHP 执行环境，没有沙箱；安装模块等同于允许其执行任意 PHP 代码；
- 模板输出、响应数据过滤器涉及 HTML / JSON 注入风险，只允许可信模块使用；
- 当前 `type=plugin` 不提供“停用即禁止访问路由”的能力，不能把它当成安全隔离机制。

## 10. 迁移与兼容

- 现有系统模块可以保持 `type=system`，不影响原有路由和业务；
- 没有 `ModuleConfig` 的模块会自动按系统模块处理；
- 原先 `PHPEMS\Plugins` 命名空间和 `TplProvider` 的 `plugins` 分支保留兼容，不再作为新扩展的入口；
- 新模块统一放在 `app/<Module>`，插件建议使用 vendor 前缀命名，避免模块名和命名空间冲突；
- 如果主程序升级会整体覆盖 `app` 目录，需要为插件模块配置部署排除或单独备份策略。
