<?php

namespace PHPEMS\App\Plugin\Service;

use PHPEMS\App\Core\Service\Model\App;
use PHPEMS\Lib\Cache\Cache;
use PHPEMS\Lib\DataBase\DBProvider;
use PHPEMS\Lib\Migration\MigrationFile;
use PHPEMS\Lib\Migration\MigrationRepository;
use PHPEMS\Lib\Plugin\Hook\Hook;
use PHPEMS\Lib\Plugin\Module\ModuleDescriptor;
use PHPEMS\Lib\Plugin\Module\ModuleRegistry;
use PHPEMS\Lib\Plugin\Module\ModuleStatus;
use Throwable;

/**
 * 插件管理服务。
 *
 * 只管理 type !== system 的模块：
 * - 通过扫描 app/<module>/Service/ModuleConfig.php 发现；
 * - 用 system_app.appstatus 启停；
 * - 不提供 ZIP 上传、不物理删除插件目录，删除只移动到 storage/plugin/trash/。
 */
final class PluginManager
{
    /** 迁移记录缓存（scope/name => row），单次请求内复用。 */
    private static ?array $migrationRows = null;
    /** 表存在性缓存（表名 => bool）。 */
    private static array $tableExists = [];

    public static function list(array $search = [], int $page = 1, int $limit = 20, int $userId = 0): array
    {
        $page = max(1, $page);
        $limit = max(1, min(200, $limit));
        $keyword = strtolower(trim((string)($search['keyword'] ?? '')));
        $type = strtolower(trim((string)($search['type'] ?? '')));
        $status = strtolower(trim((string)($search['status'] ?? '')));

        $statusRows = self::statusRows();
        $listenerCounts = self::listenerCounts();
        $rows = [];

        foreach (ModuleRegistry::all() as $module) {
            $row = self::toRow($module, $statusRows, $listenerCounts);
            $haystack = strtolower(implode(' ', [
                $row['key'],
                $row['name'],
                $row['vendor'],
                $row['type'],
            ]));
            if ($keyword !== '' && !str_contains($haystack, $keyword)) {
                continue;
            }
            if ($type !== '' && $type !== ($row['isSystem'] ? 'system' : 'plugin')) {
                continue;
            }
            if ($status !== '' && $status !== $row['status']) {
                continue;
            }
            $rows[] = $row;
        }

        $total = count($rows);
        $data = array_slice($rows, ($page - 1) * $limit, $limit);

        return [
            'data' => $data,
            'page' => $page,
            'total' => $total,
            'limit' => $limit,
            'dbAvailable' => ModuleStatus::dbAvailable(),
            'dbError' => ModuleStatus::dbAvailable() ? '' : (string)ModuleStatus::lastError(),
        ];
    }

    public static function detail(string $key, int $userId = 0): array
    {
        $module = self::requireModule($key);
        $statusRows = self::statusRows();
        $listenerCounts = self::listenerCounts();
        $row = self::toRow($module, $statusRows, $listenerCounts);
        $row['listeners'] = self::listenersFor($module->key);
        $row['dependencies'] = self::dependencyRows($module);
        $row['dependents'] = self::dependentRows($module->key);
        $row['migrations'] = $module->isPlugin() ? self::installInfo($module)['migrations'] : [];
        $row['statusRow'] = $statusRows[$module->key] ?? null;

        return $row;
    }

    /**
     * 只补齐缺失的插件 system_app 行，默认 appstatus=0；不插入、不修改系统模块行。
     */
    public static function scan(int $userId = 0): array
    {
        $statusRows = self::statusRows();
        $added = [];

        foreach (ModuleRegistry::plugins() as $module) {
            if (isset($statusRows[$module->key])) {
                continue;
            }
            self::setStatus($module, 0, $userId);
            $added[] = $module->key;
        }

        self::clearPluginCache();
        self::log('scan', ['added' => $added], $userId);

        return [
            'added' => $added,
            'count' => count($added),
            'msg' => $added === [] ? '没有发现新的插件' : '已登记 ' . count($added) . ' 个插件，默认停用',
        ];
    }

    public static function enable(string $key, int $userId = 0): array
    {
        $module = self::requirePlugin($key);

        foreach (self::dependencyRows($module) as $dependency) {
            if (!$dependency['enabled']) {
                error(['error' => '依赖未启用：' . $dependency['name'] . '（' . $dependency['key'] . '）', 'code' => 400]);
            }
        }

        $install = self::installInfo($module);
        if (in_array($install['state'], ['pending', 'running', 'failed', 'missing'], true)) {
            error([
                'error' => '插件数据库未就绪（' . $install['stateText'] . '），请先在服务器执行：'
                    . 'php cli/migrate.php migrate --scope=plugin:' . $module->key,
                'code' => 400,
            ]);
        }

        self::setStatus($module, 1, $userId);
        self::log('enable', ['key' => $module->key], $userId);

        return ['key' => $module->key, 'msg' => '插件已启用'];
    }

    public static function disable(string $key, int $userId = 0): array
    {
        $module = self::requirePlugin($key);
        self::setStatus($module, 0, $userId);
        self::log('disable', ['key' => $module->key], $userId);

        return ['key' => $module->key, 'msg' => '插件已停用'];
    }

    /**
     * 删除只做“回收站”：先把目录移动到 storage/plugin/trash/，再删 system_app 行；
     * 数据行删除失败时把目录移回，避免出现“目录没了但记录还在”的半状态。
     */
    public static function remove(string $key, int $userId = 0): array
    {
        $module = self::requirePlugin($key);
        if ($module->enabled) {
            error(['error' => '请先停用插件，再移入回收站', 'code' => 400]);
        }

        $dependents = self::dependentRows($module->key);
        $enabledDependents = array_values(array_filter(
            $dependents,
            static fn(array $row): bool => $row['enabled']
        ));
        if ($enabledDependents !== []) {
            $names = implode('、', array_map(
                static fn(array $row): string => $row['name'] . '（' . $row['key'] . '）',
                $enabledDependents
            ));
            error(['error' => '仍有启用中的模块依赖该插件：' . $names, 'code' => 400]);
        }

        $path = self::safePluginPath($module);
        $trashRoot = PEPATH . '/storage/plugin/trash';
        if (!is_dir($trashRoot) && !mkdir($trashRoot, 0755, true) && !is_dir($trashRoot)) {
            error(['error' => '无法创建插件回收站目录', 'code' => 500]);
        }

        $target = $trashRoot . '/' . basename($path);
        if (file_exists($target)) {
            $target .= '-' . date('YmdHis');
        }
        if (!@rename($path, $target)) {
            error(['error' => '插件目录移入回收站失败，请检查目录权限', 'code' => 500]);
        }

        $db = App::getDB();
        try {
            $db->beginTransaction();
            $app = App::getAppByCode($module->key);
            if ($app->appid) {
                $app->delete();
            }
            $db->commit();
        } catch (Throwable $e) {
            try {
                $db->rollBack();
            } catch (Throwable) {
                // 事务可能已结束。
            }
            @rename($target, $path);
            self::log('remove.failed', ['key' => $module->key, 'error' => $e->getMessage()], $userId);
            error(['error' => '删除插件记录失败，目录已回滚：' . $e->getMessage(), 'code' => 500]);
        }

        self::clearPluginCache();
        self::log('remove', ['key' => $module->key, 'trash' => $target], $userId);

        return [
            'key' => $module->key,
            'msg' => '插件已移入回收站',
            'trash' => str_replace('\\', '/', str_replace(PEPATH . '/', '', $target)),
        ];
    }

    private static function setStatus(ModuleDescriptor $module, int $status, int $userId): void
    {
        $status = $status === 1 ? 1 : 0;
        $db = App::getDB();

        try {
            $db->beginTransaction();
            $app = App::getAppByCode($module->key);
            if ($app->appid) {
                $app->appstatus = $status;
                if (!$app->appsetting) {
                    $app->appsetting = '{}';
                }
                $app->save();
            } else {
                $app = App::fillWithInit([
                    'appcode' => $module->key,
                    'appname' => $module->name,
                    'appthumb' => '',
                    'appstatus' => $status,
                    'appsetting' => '{}',
                ]);
                $app->save();
            }
            $db->commit();
        } catch (Throwable $e) {
            try {
                $db->rollBack();
            } catch (Throwable) {
                // 事务可能已结束。
            }
            self::log('status.failed', ['key' => $module->key, 'error' => $e->getMessage()], $userId);
            error(['error' => '更新插件状态失败：' . $e->getMessage(), 'code' => 500]);
        }

        self::clearPluginCache();
    }

    /**
     * 清理插件发现和 Hook 扫描的派生缓存。
     */
    private static function clearPluginCache(): void
    {
        Cache::flushGroup('plugin');
        ModuleStatus::reset();
        ModuleRegistry::reset();
    }

    private static function requireModule(string $key): ModuleDescriptor
    {
        $key = strtolower(trim($key));
        if ($key === '' || !preg_match('/^[a-z][a-z0-9_]*$/', $key)) {
            error(['error' => '插件标识不合法', 'code' => 400]);
        }
        $module = ModuleRegistry::find($key);
        if ($module === null) {
            error(['error' => '插件不存在', 'code' => 404]);
        }
        return $module;
    }

    private static function requirePlugin(string $key): ModuleDescriptor
    {
        $module = self::requireModule($key);
        if (!$module->isPlugin()) {
            error(['error' => '系统模块不参与插件启停', 'code' => 400]);
        }
        return $module;
    }

    private static function safePluginPath(ModuleDescriptor $module): string
    {
        $appRoot = realpath(PEPATH . '/app');
        $path = realpath($module->path);
        if ($appRoot === false || $path === false || !is_dir($path) || is_link($module->path)) {
            error(['error' => '插件目录不可用', 'code' => 500]);
        }
        $appRoot = rtrim(str_replace('\\', '/', $appRoot), '/');
        $normalized = str_replace('\\', '/', $path);
        if (!str_starts_with($normalized, $appRoot . '/')) {
            error(['error' => '插件目录越界', 'code' => 400]);
        }
        if (strtolower(basename($normalized)) !== $module->key) {
            error(['error' => '插件目录名与插件标识不一致', 'code' => 400]);
        }
        return $path;
    }

    /**
     * 插件数据库安装状态：迁移文件是否全部执行、声明的表是否都存在。
     *
     * @return array<string, mixed>
     */
    public static function installInfo(ModuleDescriptor $module): array
    {
        $scope = 'plugin:' . $module->key;
        $files = [];
        if ($module->isPlugin()) {
            $dir = rtrim($module->path, '/\\') . '/Database/Migrations';
            foreach (glob($dir . '/*.sql') ?: [] as $path) {
                $file = MigrationFile::fromPath($path, $scope);
                if ($file !== null) {
                    $files[] = $file;
                }
            }
        }
        sort($files);

        $rows = self::migrationRows();
        $migrations = [];
        $pending = 0;
        $failed = 0;
        $running = 0;

        foreach ($files as $file) {
            $row = $rows[$scope . '/' . $file->name] ?? null;
            $status = $row === null ? 0 : (int)$row['migrationstatus'];
            $drift = $status === 2 && (string)$row['migrationchecksum'] !== $file->checksum;
            if ($status !== 2) {
                $pending++;
            }
            if ($status === 3) {
                $failed++;
            }
            if ($status === 1) {
                $running++;
            }
            $migrations[] = [
                'name' => $file->name,
                'status' => $status,
                'statusText' => self::migrationStatusText($status),
                'appliedAt' => $row === null ? 0 : (int)$row['migrationendtime'],
                'drift' => $drift,
            ];
        }

        $missing = [];
        foreach ($module->schemaTables as $table) {
            $table = trim((string)$table);
            if ($table === '' || !preg_match('/^[A-Za-z0-9_]+$/', $table)) {
                continue;
            }
            if (!self::tableExists(self::tablePrefix() . $table)) {
                $missing[] = $table;
            }
        }

        if ($failed > 0) {
            $state = 'failed';
            $stateText = '安装失败';
        } elseif ($running > 0) {
            $state = 'running';
            $stateText = '安装中';
        } elseif ($pending > 0) {
            $state = 'pending';
            $stateText = '待安装';
        } elseif ($missing !== []) {
            $state = 'missing';
            $stateText = '缺表';
        } elseif ($files === [] && $module->schemaTables === []) {
            $state = 'none';
            $stateText = '无数据库';
        } else {
            $state = 'ready';
            $stateText = '已就绪';
        }

        return [
            'state' => $state,
            'stateText' => $stateText,
            'total' => count($files),
            'pending' => $pending,
            'failed' => $failed,
            'running' => $running,
            'missing' => $missing,
            'migrations' => $migrations,
        ];
    }

    private static function migrationStatusText(int $status): string
    {
        return match ($status) {
            0 => '待执行',
            1 => '执行中',
            2 => '已完成',
            3 => '失败',
            default => '未知',
        };
    }

    /**
     * 迁移记录按 scope/name 建索引；记录表不存在时返回空，不影响插件列表。
     *
     * @return array<string, array<string, mixed>>
     */
    private static function migrationRows(): array
    {
        if (self::$migrationRows !== null) {
            return self::$migrationRows;
        }

        try {
            $repository = new MigrationRepository(DBProvider::Create());
            if (!$repository->tableExists()) {
                return self::$migrationRows = [];
            }
            $rows = $repository->all();
        } catch (Throwable $e) {
            self::log('migration.read', ['error' => $e->getMessage()], 0);
            return self::$migrationRows = [];
        }

        $map = [];
        foreach ($rows as $row) {
            $map[(string)$row['migrationscope'] . '/' . $row['migrationname']] = $row;
        }

        return self::$migrationRows = $map;
    }

    private static function tablePrefix(): string
    {
        $prefix = (string)DBProvider::Create()->getConfig('tablePrefix');

        return preg_replace('/[^A-Za-z0-9_]/', '', $prefix) ?: '';
    }

    private static function tableExists(string $table): bool
    {
        if (isset(self::$tableExists[$table])) {
            return self::$tableExists[$table];
        }

        try {
            $row = DBProvider::Create()->fetch(
                'SELECT 1 AS ok FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ? LIMIT 1',
                [$table]
            );
            $exists = $row !== false && $row !== null;
        } catch (Throwable $e) {
            self::log('migration.table', ['table' => $table, 'error' => $e->getMessage()], 0);
            $exists = false;
        }

        return self::$tableExists[$table] = $exists;
    }

    /**
     * @return array<string, array<string, mixed>>
     */
    private static function statusRows(): array
    {
        try {
            $rows = App::getQuery()->get();
        } catch (Throwable $e) {
            self::log('status.read', ['error' => $e->getMessage()], 0);
            return [];
        }

        $map = [];
        foreach ($rows as $row) {
            $code = strtolower(trim((string)($row['appcode'] ?? '')));
            if ($code === '') {
                continue;
            }
            $map[$code] = $row;
        }
        return $map;
    }

    private static function toRow(ModuleDescriptor $module, array $statusRows, array $listenerCounts): array
    {
        $isSystem = $module->isSystem();
        $statusRow = $statusRows[$module->key] ?? null;
        $registered = $statusRow !== null;
        $enabled = $module->enabled;
        $status = $isSystem
            ? 'system'
            : (!$registered ? 'unregistered' : ($enabled ? 'enabled' : 'disabled'));
        $statusText = $isSystem
            ? '系统功能'
            : (!$registered ? '未登记' : ($enabled ? '已启用' : '已停用'));
        $dependencies = self::dependencyRows($module);
        $dependents = self::dependentRows($module->key);
        $adminEntry = $isSystem ? '' : self::adminEntry($module);
        $adminUrl = $adminEntry === '' ? '' : 'index.php/' . $adminEntry;
        $install = $isSystem
            ? ['state' => 'system', 'stateText' => '', 'total' => 0, 'pending' => 0, 'failed' => 0, 'missing' => []]
            : self::installInfo($module);

        return [
            'key' => $module->key,
            'name' => $module->name,
            'type' => $module->type,
            'typeText' => $isSystem ? '系统功能' : '插件',
            'isSystem' => $isSystem,
            'isPlugin' => $module->isPlugin(),
            'enabled' => $enabled,
            'registered' => $registered,
            'status' => $status,
            'statusText' => $statusText,
            'vendor' => $module->vendor,
            'version' => $module->version,
            'priority' => $module->priority,
            'path' => str_replace('\\', '/', str_replace(rtrim(PEPATH, '/\\') . '/', '', $module->path)),
            'requires' => $module->requires,
            'hookRegistrar' => $module->hookRegistrar,
            'adminEntry' => $adminEntry,
            'adminUrl' => $adminUrl,
            'dependencies' => $dependencies,
            'dependents' => $dependents,
            'dependencyCount' => count($dependencies),
            'dependentCount' => count($dependents),
            'hookCount' => (int)($listenerCounts[$module->key] ?? 0),
            'canToggle' => !$isSystem,
            'canDelete' => !$isSystem && !$enabled,
            'canManage' => !$isSystem && $adminUrl !== '' && ModuleRegistry::isRunnable($module->key),
            'installState' => $install['state'],
            'installStateText' => $install['stateText'],
            'migrationTotal' => $install['total'],
            'migrationPending' => $install['pending'],
            'migrationFailed' => $install['failed'],
            'missingTables' => $install['missing'],
            'statusRow' => $statusRow,
        ];
    }

    /**
     * 解析插件的后台入口路由；只接受当前插件下的站内相对路由。
     */
    private static function adminEntry(ModuleDescriptor $module): string
    {
        $key = strtolower(trim($module->key));
        if ($key === '') {
            return '';
        }

        $entry = strtolower(trim($module->adminEntry));
        if ($entry !== '') {
            $pattern = '/^' . preg_quote($key, '/') . '(?:\/[a-z0-9_]+){1,2}$/';
            return preg_match($pattern, $entry) === 1 && self::hasAdminController($module, $entry)
                ? $entry
                : '';
        }

        return is_file($module->path . '/Controller/Master/Index.php')
            ? $key . '/master'
            : '';
    }

    /**
     * 按路由段检查对应控制器文件是否存在，避免自定义入口产生死链。
     */
    private static function hasAdminController(ModuleDescriptor $module, string $entry): bool
    {
        $parts = explode('/', $entry);
        $controller = ucfirst((string)($parts[1] ?? ''));
        $class = ucfirst((string)($parts[2] ?? 'index'));
        if ($controller === '' || $class === '') {
            return false;
        }

        return is_file($module->path . '/Controller/' . $controller . '/' . $class . '.php');
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private static function dependencyRows(ModuleDescriptor $module): array
    {
        $rows = [];
        foreach ($module->requires as $required) {
            $dependency = ModuleRegistry::find((string)$required);
            $rows[] = [
                'key' => (string)$required,
                'name' => $dependency?->name ?? '缺失',
                'enabled' => $dependency?->enabled ?? false,
                'isSystem' => $dependency?->isSystem() ?? false,
                'missing' => $dependency === null,
            ];
        }
        return $rows;
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private static function dependentRows(string $key): array
    {
        $rows = [];
        foreach (ModuleRegistry::all() as $module) {
            if (!in_array($key, $module->requires, true)) {
                continue;
            }
            $rows[] = [
                'key' => $module->key,
                'name' => $module->name,
                'enabled' => $module->enabled,
                'isSystem' => $module->isSystem(),
            ];
        }
        return $rows;
    }

    /**
     * @return array<string, int>
     */
    private static function listenerCounts(): array
    {
        $counts = [];
        $listeners = Hook::manager()->listeners();
        foreach (['action', 'filter'] as $type) {
            foreach ($listeners[$type] ?? [] as $listener) {
                $source = strtolower(trim((string)($listener['source'] ?? '')));
                if ($source === '') {
                    continue;
                }
                $counts[$source] = ($counts[$source] ?? 0) + 1;
            }
        }
        return $counts;
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private static function listenersFor(string $key): array
    {
        $out = [];
        $listeners = Hook::manager()->listeners();
        foreach (['action', 'filter'] as $type) {
            foreach ($listeners[$type] ?? [] as $listener) {
                if (strtolower((string)($listener['source'] ?? '')) !== $key) {
                    continue;
                }
                $out[] = $listener;
            }
        }
        return $out;
    }

    private static function log(string $action, array $context = [], int $userId = 0): void
    {
        $path = PEPATH . '/storage/logs/plugin.log';
        $payload = [
            'time' => date('Y-m-d H:i:s'),
            'action' => $action,
            'user' => $userId,
            'ip' => $_SERVER['REMOTE_ADDR'] ?? '',
            'context' => $context,
        ];
        @file_put_contents(
            $path,
            json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . "\n",
            FILE_APPEND
        );
    }
}
