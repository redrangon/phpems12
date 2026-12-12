# 考试模块练习中心菜单扩展

## 目标

练习中心菜单由服务端单一定义，PC 与手机共用 `label`，`icon` / `href` / `order` 支持按平台解析；插件通过过滤器向练习菜单追加入口，渲染后与系统菜单一致。正式考试菜单单独构建，不开放插件注入。

## 数据模型

定义位于 `app/Exam/Service/ExamMenuService.php`：

```php
[
    'key' => 'homework',
    'label' => '课后练习',
    'icon' => ['app' => 'edit', 'phone' => 'edit'],
    'href' => [
        'app' => 'index.php/exam/app/exercise/page',
        'phone' => 'index.php/exam/phone/exercise/page',
    ],
    'order' => ['app' => 10, 'phone' => 10],
    'disabled' => false,
]
```

- `key`、`label` 必填，且 `label` 两端一致。
- `icon` / `href` / `order` 可以写成单值（两端共用），也可以写成 `app` / `phone` 映射。写成映射时两个平台都必须提供，否则该项在当前平台被丢弃并记录到 `storage/logs/menu.log`。
- `disabled=true` 时允许 `href` 为空，模板显示“即将开放”；禁用项不会成为 `active`。
- `platforms` 可选，数组值如 `['app']`，用于让某项只在指定平台出现。

## 过滤器契约

Tag：`exam.menu.practice`

```php
Hook::addFilter('exam.menu.practice', function (array $items, array $context) {
    $items[] = [
        'key' => 'plugin_entry',
        'label' => '插件入口',
        'icon' => ['app' => 'star', 'phone' => 'star'],
        'href' => [
            'app' => 'index.php/exam/app/question',
            'phone' => 'index.php/exam/phone/question',
        ],
        'order' => ['app' => 90, 'phone' => 90],
        'platforms' => ['app', 'phone'],
    ];
    return $items;
}, 10, 2, 'your_plugin');
```

`$context` 包含：

- `platform`：`app` 或 `phone`
- `active`：当前页 key
- `user`：当前用户对象，未登录时为 `null`

执行顺序：内置定义 → 按平台解析 → 过滤器 → 校验/去重/排序 → 计算 `active`。

服务端会强制校验：

- `key` / `label` 不能为空，重复 `key` 只保留第一个（内置项优先）。
- 非禁用项必须有 `href`，且只接受 `index.php/`、站内 `/`、`http(s)://` 开头。
- `icon` 只允许字母、数字、下划线、短横线，非法值回退为 `circle`。
- `order` 转整数后升序排列，同值保持注入顺序。
- `active` 由服务端按当前页 key 重算，插件传入的 `active` 会被忽略。
- 过滤器返回非数组或抛出异常时，回退到内置菜单并写日志。

## 正式考试隔离

`ExamMenuService::formal()` 只解析内置正式考试菜单，不调用任何过滤器。因此插件无法向正式考试页注入入口。正式考试仍只包含“正式考试 / 考试记录”。

## 接入位置

- 菜单构建：`app/Exam/Service/ExamMenuService.php`
- 兼容入口：`ExamService::appMenu()` / `ExamService::formalMenu()`
- PC 渲染：`app/Exam/Tpls/App/ExerciseMenu.tpl`、`FormalMenu.tpl`（沿用原模板）
- 手机渲染：`app/Exam/Tpls/Phone/Menu.tpl`，在练习、模拟、记录、收藏、错题、试题库列表页引入
- 手机样式：`resources/styles/css/phone/exam.css` 的 `.exam-phone-menu`
- 示例插件：`app/ExamMenuExample`（默认停用，后台启用后菜单末尾出现“插件菜单示例”）

## 验收

1. `php cli/plugin_check.php` 应显示 `Result: healthy`，`exam.menu.practice` 已登记。
2. 启用示例插件后，PC 与手机练习页菜单末尾出现“插件菜单示例”，链接分别指向各端试题库。
3. 停用示例插件后，该入口消失，其余菜单不变。
4. 正式考试页只显示“正式考试 / 考试记录”，不出现练习菜单或插件入口。
5. 手机练习、模拟、记录、收藏、错题、试题库页均出现横向菜单，当前页高亮；正式考试流程不显示练习菜单。
