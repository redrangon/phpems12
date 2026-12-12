<?php

namespace PHPEMS\App\Discuss\Controller\Master;

use PHPEMS\App\Discuss\Service\DiscussService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@admin', 'Json'];

    public static function getRoutes(): array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'audit' => 'Audit',
            'batchaudit' => 'BatchAudit',
        ];
    }

    public static function withFlows($action = 'index'): array
    {
        return $action === 'index'
            ? array_merge(static::$publicFlows, ['Tpl'])
            : static::$publicFlows;
    }

    public static function withOutFlows($action = 'index'): array
    {
        return $action === 'index' ? ['Json'] : [];
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Index',
        ];
    }

    public function Data(): array
    {
        $admin = $this->request->getUser();
        return DiscussService::adminList(
            intval($admin?->userid),
            [
                'status' => $this->request->status ?? null,
                'keyword' => (string)($this->request->keyword ?? ''),
            ],
            intval($this->request->page ?? 1),
            intval($this->request->limit ?? 30)
        );
    }

    public function Audit(): array
    {
        $admin = $this->request->getUser();
        return DiscussService::audit(
            intval($admin?->userid),
            intval($this->request->postId ?? 0),
            intval($this->request->action ?? 0),
            (string)($this->request->note ?? '')
        );
    }

    public function BatchAudit(): array
    {
        $admin = $this->request->getUser();
        $postIds = $this->request->postIds ?? [];
        if (is_string($postIds)) {
            $decoded = json_decode($postIds, true);
            $postIds = is_array($decoded) ? $decoded : [];
        }
        if (!is_array($postIds)) {
            $postIds = [];
        }

        return DiscussService::batchAudit(
            intval($admin?->userid),
            $postIds,
            intval($this->request->action ?? 0)
        );
    }
}
