<?php

/**
 * system_cache 维护命令。
 *
 * 运行：
 *   php cli/cache.php status
 *   php cli/cache.php warm plugin
 *   php cli/cache.php clear plugin
 *   php cli/cache.php gc
 */

use PHPEMS\App\Plugin\Service\HookInspector;
use PHPEMS\Lib\Cache\Cache;
use PHPEMS\Lib\DataBase\DBProvider;
use PHPEMS\Lib\Plugin\Module\ModuleRegistry;

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

define('PEPATH', dirname(__DIR__));
require_once __DIR__ . '/../boot/cli.php';

$command = strtolower(trim((string)($argv[1] ?? 'status')));
$group = trim((string)($argv[2] ?? 'plugin')) ?: 'plugin';

function cacheTable(): string
{
    $db = DBProvider::Create();
    $prefix = preg_replace('/[^A-Za-z0-9_]/', '', (string)$db->getConfig('tablePrefix'));
    return ($prefix ?: '') . 'system_cache';
}

switch ($command) {
    case 'status':
        $db = DBProvider::Create();
        $table = cacheTable();
        try {
            $rows = $db->fetchAll(
                "SELECT `cachekey`, `cachegroup`, `cacheexpiretime`, `cacheupdatetime`, CHAR_LENGTH(`cachevalue`) AS `bytes`
                 FROM `{$table}` ORDER BY `cachegroup`, `cachekey`"
            );
            echo "system_cache rows: " . count($rows) . "\n";
            foreach ($rows as $row) {
                printf(
                    "  %-32s group=%-10s expire=%s bytes=%s updated=%s\n",
                    $row['cachekey'],
                    $row['cachegroup'],
                    (int)$row['cacheexpiretime'] === 0 ? 'never' : date('Y-m-d H:i:s', (int)$row['cacheexpiretime']),
                    $row['bytes'],
                    $row['cacheupdatetime'] ? date('Y-m-d H:i:s', (int)$row['cacheupdatetime']) : '-'
                );
            }
        } catch (Throwable $e) {
            echo "system_cache unavailable: " . $e->getMessage() . "\n";
        }
        if (Cache::lastError() !== null) {
            echo "cache error: " . Cache::lastError() . "\n";
        }
        break;

    case 'warm':
        Cache::flushGroup($group);
        ModuleRegistry::reset();
        HookInspector::clearCache();
        $modules = ModuleRegistry::all();
        $check = HookInspector::check();
        printf(
            "warmed group=%s modules=%d hooks=%d healthy=%s\n",
            $group,
            count($modules),
            count($check['calls']),
            $check['healthy'] ? 'yes' : 'no'
        );
        break;

    case 'clear':
        $deleted = Cache::flushGroup($group);
        ModuleRegistry::reset();
        HookInspector::reset();
        echo "cleared group={$group} rows={$deleted}\n";
        break;

    case 'gc':
        $deleted = Cache::gc(1000);
        echo "gc deleted={$deleted}\n";
        break;

    default:
        echo "Usage: php cli/cache.php status|warm|clear|gc [group]\n";
        exit(1);
}
