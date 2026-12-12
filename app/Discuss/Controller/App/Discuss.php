<?php

namespace PHPEMS\App\Discuss\Controller\App;

use PHPEMS\App\Discuss\Service\DiscussService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Discuss extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth', 'Json'];

    public static function getRoutes(): array
    {
        return [
            'list' => 'List',
            'create' => 'Create',
            'delete' => 'Delete',
        ];
    }

    public static function withFlows($action = 'index'): array
    {
        return static::$publicFlows;
    }

    public static function withOutFlows($action = 'index'): array
    {
        return [];
    }

    public function Index(): array
    {
        return [];
    }

    public function List(): array
    {
        $user = $this->request->getUser();
        return DiscussService::list(
            intval($user?->userid),
            intval($this->request->basicId ?? 0),
            intval($this->request->pointId ?? 0),
            intval($this->request->questionId ?? 0),
            intval($this->request->page ?? 1),
            intval($this->request->limit ?? 20)
        );
    }

    public function Create(): array
    {
        $user = $this->request->getUser();
        return DiscussService::create(
            intval($user?->userid),
            intval($this->request->basicId ?? 0),
            intval($this->request->pointId ?? 0),
            intval($this->request->questionId ?? 0),
            (string)($this->request->content ?? ''),
            intval($this->request->parentId ?? 0)
        );
    }

    public function Delete(): array
    {
        $user = $this->request->getUser();
        return DiscussService::deleteOwn(
            intval($user?->userid),
            intval($this->request->basicId ?? 0),
            intval($this->request->questionId ?? 0),
            intval($this->request->postId ?? 0)
        );
    }
}
