<?php

namespace PHPEMS\App\Plugin\Controller\Master;

use PHPEMS\App\Plugin\Service\HookCatalog;
use PHPEMS\App\Plugin\Service\HookInspector;
use PHPEMS\Lib\Plugin\Hook\Hook as HookFacade;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Hook extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@admin', 'Json'];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'detail' => 'Detail',
            'check' => 'Check',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Tpl']);
        }
        return static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'): array
    {
        $outFlows = [
            'index' => ['Json'],
        ];
        return $outFlows[$action] ?? [];
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Hook',
        ];
    }

    public function Data(): array
    {
        $catalog = HookCatalog::all();
        $listeners = HookFacade::manager()->listeners();
        $listenerMap = [];
        foreach (['action', 'filter'] as $type) {
            foreach ($listeners[$type] ?? [] as $listener) {
                $listenerMap[$listener['tag']][] = $listener;
            }
        }

        $check = HookInspector::check();
        $staleTags = [];
        foreach ($check['stale'] as $entry) {
            $staleTags[$entry['tag']] = true;
        }
        $mismatchTags = [];
        foreach ($check['mismatch'] as $entry) {
            $mismatchTags[$entry['tag']] = true;
        }

        $rows = [];
        foreach ($catalog as $entry) {
            $entry['id'] = $entry['tag'] . ':' . $entry['type'];
            $entry['listeners'] = $listenerMap[$entry['tag']] ?? [];
            $entry['listenerCount'] = count($entry['listeners']);
            $entry['health'] = isset($mismatchTags[$entry['tag']])
                ? 'mismatch'
                : (isset($staleTags[$entry['tag']]) ? 'stale' : 'ok');
            $rows[] = $entry;
        }

        foreach ($check['undocumented'] as $entry) {
            $entry['id'] = $entry['tag'] . ':' . $entry['type'] . ':' . $entry['source'];
            $entry['listeners'] = $listenerMap[$entry['tag']] ?? [];
            $entry['listenerCount'] = count($entry['listeners']);
            $entry['health'] = 'undocumented';
            $rows[] = $entry;
        }

        $search = $this->request->search;
        $search = is_array($search) ? $search : [];
        $keyword = strtolower(trim((string)($search['keyword'] ?? '')));
        $type = strtolower(trim((string)($search['type'] ?? '')));
        if ($keyword !== '') {
            $rows = array_values(array_filter($rows, static function (array $row) use ($keyword): bool {
                return str_contains(strtolower(implode(' ', [
                    (string)($row['tag'] ?? ''),
                    (string)($row['type'] ?? ''),
                    (string)($row['summary'] ?? ''),
                ])), $keyword);
            }));
        }
        if ($type !== '') {
            $rows = array_values(array_filter(
                $rows,
                static fn(array $row): bool => ($row['type'] ?? '') === $type
            ));
        }

        $total = count($rows);
        $page = max(1, (int)($this->request->page ?? 1));
        $limit = max(1, min(500, (int)($this->request->limit ?? 100)));
        $data = array_slice($rows, ($page - 1) * $limit, $limit);

        return [
            'data' => $data,
            'page' => $page,
            'total' => $total,
            'limit' => $limit,
            'summary' => [
                'catalog' => count($catalog),
                'undocumented' => count($check['undocumented']),
                'stale' => count($check['stale']),
                'mismatch' => count($check['mismatch']),
                'healthy' => $check['healthy'],
                'scannedAt' => $check['scannedAt'],
            ],
        ];
    }

    public function Detail(): array
    {
        $tag = trim((string)($this->request->tag ?? ''));
        if ($tag === '') {
            error(['error' => '缺少 Hook 标签', 'code' => 400]);
        }

        $catalog = HookCatalog::map();
        $entry = $catalog[$tag] ?? null;
        if ($entry === null) {
            $check = HookInspector::check();
            foreach ($check['undocumented'] as $row) {
                if (($row['tag'] ?? '') === $tag) {
                    $entry = $row;
                    break;
                }
            }
        }
        if ($entry === null) {
            error(['error' => 'Hook 标签不存在', 'code' => 404]);
        }

        $listeners = [];
        $all = HookFacade::manager()->listeners();
        foreach (['action', 'filter'] as $type) {
            foreach ($all[$type] ?? [] as $listener) {
                if ($listener['tag'] === $tag) {
                    $listeners[] = $listener;
                }
            }
        }

        $entry['listeners'] = $listeners;
        $entry['listenerCount'] = count($listeners);
        return $entry;
    }

    public function Check(): array
    {
        HookInspector::clearCache();
        return HookInspector::check();
    }
}
