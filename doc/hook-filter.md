# Hook / Filter 清单

来源：`app/Plugin/Service/HookCatalog.php`。后台 `插件 → Hook/Filter 清单` 和 `php cli/plugin_check.php` 都会用这份基线检查代码里的实际调用。

## Action

| Tag | 参数 | 触发位置 | 说明 |
| --- | --- | --- | --- |
| `core.boot.after` | `HookManager $manager` | `lib/Plugin/Hook/HookProvider.php` | 模块 Hook 注册完成并冻结后触发 |
| `router.action.before` | `string $class, string $action, array $route` | `lib/Core/Router.php` | 控制器方法执行前 |
| `router.action.after` | `mixed $result, string $class, string $action, array $route` | `lib/Core/Router.php` | 控制器方法返回后 |
| `router.exception` | `Throwable $e, string $class, array $route` | `lib/Core/Router.php` | 路由捕获异常后 |
| `auth.after_user` | `User $user` | `lib/Core/Flow/Auth.php` | 认证流程拿到用户后 |
| `model.save.after` | `Model $model, bool $result, bool $isUpdate` | `lib/Rules/Model.php` | 模型保存后 |
| `model.delete.before` | `Model $model` | `lib/Rules/Model.php` | 模型删除前 |
| `model.delete.after` | `Model $model, bool $result` | `lib/Rules/Model.php` | 模型删除后 |
| `model.found` | `Model $model, mixed $id, ?string $dbName` | `lib/Rules/Model.php` | `Model::find()` 找到记录后 |
| `template.before_render` | `?string $tpl, array $data` | `lib/Core/Flow/Tpl.php` | 模板渲染前 |

## Filter

| Tag | 参数 | 返回 | 触发位置 | 说明 |
| --- | --- | --- | --- | --- |
| `model.save.before` | `array $properties, Model $model, bool $isUpdate` | `array` | `lib/Rules/Model.php` | 模型保存前修改字段 |
| `template.data` | `array $data, array $result, ?string $tpl` | `array` | `lib/Core/Flow/Tpl.php` | 模板渲染前修改数据 |
| `exam.menu.practice` | `array $items, array $context` | `array` | `app/Exam/Service/ExamMenuService.php` | 练习中心菜单注入；正式考试菜单不执行 |
| `paper.setting.data` | `mixed $setting, array $data` | `array` | `app/Exam/Controller/Master/Paper.php` | 试卷设置保存前 |
| `paper.questions.data` | `array $questions, ExamPaper $paper, array $examsetting` | `array` | `app/Exam/Controller/Master/Paper.php` | 后台看题数据 |
| `paper.export.questions` | `array $questions, ExamPaper $paper, array $questionTypes` | `array` | `app/Exam/Controller/Master/Paper.php` | 导出前题目数据 |

## 使用约定

1. 业务代码里的 tag 必须写字符串字面量，禁止变量拼接，否则巡检器无法识别。
2. Action 监听器返回值会被忽略；Filter 必须返回新值，返回 `null` 会被视为未修改并记录警告。
3. `acceptedArgs` 按监听器实际声明参数设置，Filter 第一个参数固定是当前值。
4. 新增 tag 先登记到 `HookCatalog.php`，再在触发点调用；否则后台会报“未登记”。
5. `HookProvider` 启动完成后会冻结注册表，运行期只能查看，不能再动态注册。
6. 早期文档中的 `response.before_export`、`response.data`、`response.error` 当前没有触发点，已从基线移除。
