<?php

/**
 * 只读插件与 Hook 巡检。
 *
 * 运行：php cli/plugin_check.php
 */

use PHPEMS\App\Plugin\Service\HookInspector;
use PHPEMS\Lib\Cache\Cache;
use PHPEMS\Lib\Plugin\Hook\HookProvider;
use PHPEMS\Lib\Plugin\Module\ModuleRegistry;
use PHPEMS\Lib\Plugin\Module\ModuleStatus;

define('PEPATH', dirname(__DIR__));

require_once __DIR__ . '/../boot/cli.php';

$cacheCleared = Cache::flushGroup('plugin');
ModuleRegistry::reset();

$modules = ModuleRegistry::all();
$plugins = ModuleRegistry::plugins();

echo "PHPEMS plugin check\n";
echo "PEPATH: " . PEPATH . "\n";
echo "system_app: " . (ModuleStatus::dbAvailable() ? 'OK' : 'UNAVAILABLE (' . ModuleStatus::lastError() . ')') . "\n";
echo "Cache: " . (Cache::lastError() === null ? 'bypass (cleared ' . $cacheCleared . ' plugin rows)' : 'UNAVAILABLE (' . Cache::lastError() . ')') . "\n";
echo "HookProvider booted: " . (HookProvider::booted() ? 'yes' : 'no') . "\n\n";

echo "Modules (" . count($modules) . ")\n";
foreach ($modules as $module) {
    printf(
        "  %-10s type=%-8s enabled=%s path=%s\n",
        $module->key,
        $module->type,
        $module->enabled ? 'yes' : 'no',
        $module->path
    );
}

echo "\nPlugins (" . count($plugins) . ")\n";
if ($plugins === []) {
    echo "  (none)\n";
}
foreach ($plugins as $plugin) {
    $status = ModuleStatus::status($plugin->key);
    printf(
        "  %-10s appstatus=%s runnable=%s hooks=%s\n",
        $plugin->key,
        $status === null ? 'no-row' : (string)$status,
        ModuleRegistry::isRunnable($plugin->key) ? 'yes' : 'no',
        $plugin->hookRegistrar ?: '-'
    );
}

HookInspector::reset();
$check = HookInspector::check();
echo "\nHook catalog: " . count($check['catalog']) . " tags\n";
echo "Undocumented: " . count($check['undocumented']) . "\n";
echo "Stale: " . count($check['stale']) . "\n";
echo "Mismatch: " . count($check['mismatch']) . "\n";

foreach ($check['undocumented'] as $row) {
    echo "  [undocumented] {$row['type']} {$row['tag']} at {$row['source']}\n";
}
foreach ($check['stale'] as $row) {
    echo "  [stale] {$row['type']} {$row['tag']} ({$row['source']})\n";
}
foreach ($check['mismatch'] as $row) {
    echo "  [mismatch] {$row['tag']} expected={$row['expected']} actual={$row['actual']} at {$row['file']}:{$row['line']}\n";
}

echo "\nResult: " . ($check['healthy'] ? 'healthy' : 'needs review') . "\n";
