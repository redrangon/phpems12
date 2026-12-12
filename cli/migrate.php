<?php

/**
 * 数据库迁移命令。
 *
 * 运行：
 *   php cli/migrate.php status [--scope=core|plugin:demo]
 *   php cli/migrate.php migrate [--scope=...] [--pretend] [--retry] [--force]
 *   php cli/migrate.php baseline
 *   php cli/migrate.php verify [--scope=...]
 */

use PHPEMS\Lib\DataBase\DBProvider;
use PHPEMS\Lib\Migration\MigrationException;
use PHPEMS\Lib\Migration\Migrator;

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

define('PEPATH', dirname(__DIR__));
require_once __DIR__ . '/../boot/cli.php';

$command = strtolower(trim((string)($argv[1] ?? 'help')));

$options = [];
foreach (array_slice($argv, 2) as $arg) {
    if (preg_match('/^--(?<name>[a-z][a-z-]*)(?:=(?<value>.*))?$/', $arg, $m)) {
        $options[str_replace('-', '_', $m['name'])] = $m['value'] ?? true;
    }
}

$scope = is_string($options['scope'] ?? null) ? strtolower(trim($options['scope'])) : null;
if ($scope === '') {
    $scope = null;
}

$statusText = [0 => 'pending', 1 => 'running', 2 => 'done', 3 => 'failed'];

$migrator = new Migrator(DBProvider::Create(), PEPATH);

$printHelp = static function (): void {
    echo "用法:\n";
    echo "  php cli/migrate.php status [--scope=core|plugin:demo]\n";
    echo "  php cli/migrate.php migrate [--scope=...] [--pretend] [--retry] [--force]\n";
    echo "  php cli/migrate.php baseline\n";
    echo "  php cli/migrate.php verify [--scope=...]\n";
};

if ($command === 'help') {
    $printHelp();
    exit(0);
}

try {
    switch ($command) {
        case 'status':
            $items = $migrator->status($scope);
            if ($items === []) {
                echo "no migrations\n";
                exit(0);
            }

            printf("%-14s %-46s %-9s %-19s %s\n", 'SCOPE', 'MIGRATION', 'STATE', 'APPLIED', 'NOTE');
            foreach ($items as $item) {
                $note = '';
                if ($item['drift']) {
                    $note = 'checksum drifted';
                } elseif ($item['orphan']) {
                    $note = 'record without file';
                } elseif ((int)$item['status'] === 3) {
                    $note = 'failed, use --retry';
                } elseif ((int)$item['status'] === 1) {
                    $note = 'running';
                }
                $applied = $item['appliedat'] > 0 ? date('Y-m-d H:i:s', (int)$item['appliedat']) : '-';
                printf(
                    "%-14s %-46s %-9s %-19s %s\n",
                    $item['scope'],
                    $item['name'],
                    $statusText[(int)$item['status']] ?? 'unknown',
                    $applied,
                    $note
                );
            }
            exit(0);

        case 'migrate':
            $result = $migrator->migrate(
                $scope,
                !empty($options['pretend']),
                !empty($options['retry']),
                !empty($options['force'])
            );

            if (!empty($options['pretend'])) {
                echo "pretend, batch=" . $result['batch'] . " files=" . count($result['preview']) . "\n";
                foreach ($result['preview'] as $item) {
                    echo "\n-- [" . $item['action'] . '] ' . $item['scope'] . '/' . $item['name'];
                    if ($item['reason'] !== '') {
                        echo ' (' . $item['reason'] . ')';
                    }
                    echo "\n" . $item['statement'] . "\n";
                }
                exit(0);
            }

            echo 'batch=' . $result['batch']
                . ' executed=' . count($result['executed'])
                . ' skipped=' . count($result['skipped']) . "\n";
            foreach ($result['executed'] as $item) {
                echo '  ok   ' . $item['scope'] . '/' . $item['name'] . ' (' . $item['ms'] . "ms)\n";
            }
            foreach ($result['skipped'] as $item) {
                echo '  skip ' . $item['scope'] . '/' . $item['name'] . ' (' . $item['reason'] . ")\n";
            }
            exit(0);

        case 'baseline':
            $result = $migrator->baseline();
            if ($result['created']) {
                echo 'baseline recorded, tables=' . $result['tables'] . ' batch=' . $result['batch'] . "\n";
            } else {
                echo 'baseline already exists, tables=' . $result['tables']
                    . ' at=' . date('Y-m-d H:i:s', (int)$result['time']) . "\n";
            }
            exit(0);

        case 'verify':
            $issues = $migrator->verify($scope);
            if ($issues === []) {
                echo "verify: clean\n";
                exit(0);
            }
            foreach ($issues as $issue) {
                echo '[' . $issue['type'] . '] ' . $issue['key'] . ' - ' . $issue['message'] . "\n";
            }
            echo 'verify: ' . count($issues) . " issue(s)\n";
            exit(1);

        default:
            $printHelp();
            exit(1);
    }
} catch (MigrationException $e) {
    echo 'Error: ' . $e->getMessage() . "\n";
    exit(1);
} catch (Throwable $e) {
    echo 'Fatal: ' . $e->getMessage() . "\n";
    exit(1);
}
