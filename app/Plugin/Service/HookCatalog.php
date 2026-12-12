<?php

namespace PHPEMS\App\Plugin\Service;

/**
 * Hook / Filter 基线清单。
 *
 * 这里是后台“Hook 清单”的文档来源；HookInspector 会扫描代码实际调用，
 * 用来发现“代码有、清单没有”“清单有、代码没有”“Action/Filter 类型写错”。
 *
 * 新增 Hook 时先在这里登记，再在代码调用点补 Trigger 注释。
 */
final class HookCatalog
{
    /**
     * @return array<int, array<string, mixed>>
     */
    public static function all(): array
    {
        return [
            self::entry(
                'core.boot.after',
                'action',
                'HookProvider 完成模块 Hook 注册并冻结后触发。',
                ['manager' => ['HookManager', 'Hook 执行器实例']],
                'void',
                'lib/Plugin/Hook/HookProvider.php',
                "Hook::addAction('core.boot.after', function (\$manager) {\n    // 启动完成后的初始化\n}, 10, 1, 'demo');"
            ),
            self::entry(
                'router.action.before',
                'action',
                '路由进入控制器方法前触发。',
                ['class' => ['string', '控制器类名'], 'action' => ['string', '动作名'], 'route' => ['array', '路由段']],
                'void',
                'lib/Core/Router.php',
                "Hook::addAction('router.action.before', function (\$class, \$action, \$route) {\n    // 路由前置\n}, 10, 3, 'demo');"
            ),
            self::entry(
                'router.action.after',
                'action',
                '控制器方法执行完成后触发。',
                ['result' => ['mixed', '控制器返回值'], 'class' => ['string', '控制器类名'], 'action' => ['string', '动作名'], 'route' => ['array', '路由段']],
                'void',
                'lib/Core/Router.php',
                "Hook::addAction('router.action.after', function (\$result, \$class, \$action, \$route) {\n    // 路由后置\n}, 10, 4, 'demo');"
            ),
            self::entry(
                'router.exception',
                'action',
                '路由执行抛出异常时触发，异常仍会继续交给 Disclose 输出。',
                ['exception' => ['Throwable', '异常对象'], 'class' => ['string', '控制器类名'], 'route' => ['array', '路由段']],
                'void',
                'lib/Core/Router.php',
                "Hook::addAction('router.exception', function (\$e, \$class, \$route) {\n    // 异常记录\n}, 10, 3, 'demo');"
            ),
            self::entry(
                'auth.after_user',
                'action',
                '认证流程拿到用户后触发。',
                ['user' => ['mixed', '当前用户对象或数组']],
                'void',
                'lib/Core/Flow/Auth.php',
                "Hook::addAction('auth.after_user', function (\$user) {\n    // 用户登录后处理\n}, 10, 1, 'demo');"
            ),
            self::entry(
                'model.save.before',
                'filter',
                '模型保存前过滤待写入字段。',
                ['data' => ['array', '待写入字段'], 'model' => ['Model', '模型实例'], 'isUpdate' => ['bool', '是否更新']],
                'array',
                'lib/Rules/Model.php',
                "Hook::addFilter('model.save.before', function (\$data, \$model, \$isUpdate) {\n    return \$data;\n}, 10, 3, 'demo');"
            ),
            self::entry(
                'model.save.after',
                'action',
                '模型保存后触发。',
                ['model' => ['Model', '模型实例'], 'result' => ['bool', '保存结果'], 'isUpdate' => ['bool', '是否更新']],
                'void',
                'lib/Rules/Model.php',
                "Hook::addAction('model.save.after', function (\$model, \$result, \$isUpdate) {\n    // 保存后处理\n}, 10, 3, 'demo');"
            ),
            self::entry(
                'model.delete.before',
                'action',
                '模型删除前触发。',
                ['model' => ['Model', '模型实例']],
                'void',
                'lib/Rules/Model.php',
                "Hook::addAction('model.delete.before', function (\$model) {\n    // 删除前检查\n}, 10, 1, 'demo');"
            ),
            self::entry(
                'model.delete.after',
                'action',
                '模型删除后触发。',
                ['model' => ['Model', '模型实例'], 'result' => ['bool', '删除结果']],
                'void',
                'lib/Rules/Model.php',
                "Hook::addAction('model.delete.after', function (\$model, \$result) {\n    // 删除后清理\n}, 10, 2, 'demo');"
            ),
            self::entry(
                'model.found',
                'action',
                '模型 find() 查询到记录后触发。',
                ['model' => ['Model', '模型实例'], 'id' => ['mixed', '主键'], 'dbName' => ['?string', '数据库连接名']],
                'void',
                'lib/Rules/Model.php',
                "Hook::addAction('model.found', function (\$model, \$id, \$dbName) {\n    // 查询后处理\n}, 10, 3, 'demo');"
            ),
            self::entry(
                'template.before_render',
                'action',
                '模板渲染前触发。',
                ['tpl' => ['string', '模板名'], 'data' => ['array', '模板数据']],
                'void',
                'lib/Core/Flow/Tpl.php',
                "Hook::addAction('template.before_render', function (\$tpl, \$data) {\n    // 渲染前处理\n}, 10, 2, 'demo');"
            ),
            self::entry(
                'template.data',
                'filter',
                '模板渲染前过滤模板数据。',
                ['data' => ['array', '模板数据'], 'result' => ['array', '控制器返回数据'], 'tpl' => ['?string', '模板名']],
                'array',
                'lib/Core/Flow/Tpl.php',
                "Hook::addFilter('template.data', function (\$data, \$result, \$tpl) {\n    \$data['demo'] = 'ok';\n    return \$data;\n}, 10, 3, 'demo');"
            ),
            self::entry(
                'exam.menu.practice',
                'filter',
                '练习中心菜单解析后、排序前过滤；正式考试菜单不执行该过滤器。',
                ['items' => ['array', '已按平台解析的菜单项'], 'context' => ['array', 'platform / active / user 上下文']],
                'array',
                'app/Exam/Service/ExamMenuService.php',
                "Hook::addFilter('exam.menu.practice', function (\$items, array \$context) {\n    \$items[] = [\n        'key' => 'demo_entry',\n        'label' => '示例入口',\n        'href' => ['app' => 'index.php/exam/app/question', 'phone' => 'index.php/exam/phone/question'],\n        'icon' => 'star',\n        'order' => 90,\n    ];\n    return \$items;\n}, 10, 2, 'demo');"
            ),
            self::entry(
                'paper.setting.data',
                'filter',
                '试卷设置数据保存前过滤。',
                ['setting' => ['array', '试卷设置'], 'data' => ['array', '完整请求数据']],
                'array',
                'app/Exam/Controller/Master/Paper.php',
                "Hook::addFilter('paper.setting.data', function (\$setting, \$data) {\n    return \$setting;\n}, 10, 2, 'demo');"
            ),
            self::entry(
                'paper.questions.data',
                'filter',
                '试卷题目数据返回前过滤。',
                ['questions' => ['array', '题目列表'], 'paper' => ['array', '试卷数据'], 'setting' => ['array', '试卷设置']],
                'array',
                'app/Exam/Controller/Master/Paper.php',
                "Hook::addFilter('paper.questions.data', function (\$questions, \$paper, \$setting) {\n    return \$questions;\n}, 10, 3, 'demo');"
            ),
            self::entry(
                'paper.export.questions',
                'filter',
                '试卷导出前过滤题目。',
                ['questions' => ['array', '题目列表'], 'paper' => ['array', '试卷数据'], 'types' => ['array', '题型映射']],
                'array',
                'app/Exam/Controller/Master/Paper.php',
                "Hook::addFilter('paper.export.questions', function (\$questions, \$paper, \$types) {\n    return \$questions;\n}, 10, 3, 'demo');"
            ),
        ];
    }

    /**
     * @return array<string, array<string, mixed>>
     */
    public static function map(): array
    {
        $map = [];
        foreach (self::all() as $entry) {
            $map[$entry['tag']] = $entry;
        }
        return $map;
    }

    private static function entry(
        string $tag,
        string $type,
        string $summary,
        array $params,
        string $returns,
        string $source,
        string $example
    ): array {
        $paramRows = [];
        foreach ($params as $name => [$paramType, $desc]) {
            $paramRows[] = ['name' => $name, 'type' => $paramType, 'desc' => $desc];
        }

        return [
            'tag' => $tag,
            'type' => $type,
            'summary' => $summary,
            'params' => $paramRows,
            'returns' => $returns,
            'source' => $source,
            'example' => $example,
        ];
    }
}
