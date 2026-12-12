<?php

namespace PHPEMS\App\Discuss\Service;

use PHPEMS\App\Exam\Service\AnswerService;
use PHPEMS\App\Exam\Service\Model\Basic;
use PHPEMS\App\Exam\Service\Model\Question;
use PHPEMS\App\Exam\Service\Model\Relation;
use PHPEMS\App\Discuss\Service\Model\Audit;
use PHPEMS\App\Discuss\Service\Model\Post;
use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\Utils\Env;

/**
 * 课后练习讨论服务。
 *
 * 讨论按「考场 + 知识点 + 题目」隔离，只有已提交答案的用户才能查看/发布；
 * 所有留言先进入待审核，公开列表只返回已通过的留言。
 */
class DiscussService
{
    public const STATUS_PENDING = 0;
    public const STATUS_APPROVED = 1;
    public const STATUS_REJECTED = 2;
    public const STATUS_DELETED = 3;

    private const MAX_CONTENT_LENGTH = 500;
    private const PAGE_SIZE = 20;
    private const RATE_WINDOW = 600;
    private const RATE_LIMIT = 5;

    /**
     * 校验当前用户是否具备某道题的讨论资格。
     *
     * 这里不信任前端传入的 basicId/pointId/questionId：
     * - 知识点必须属于当前考场；
     * - 题目必须在知识点关系里；
     * - 用户必须已经提交过这道题的答案。
     */
    public static function context(int $userId, int $basicId, int $pointId, int $questionId): array
    {
        if ($userId <= 0) {
            error(['error' => '请先登录后再参与讨论', 'code' => 401]);
        }

        $basic = Basic::find($basicId);
        if (!$basic || intval($basic->basicid ?? 0) <= 0) {
            error(['error' => '考场不存在', 'code' => 404]);
        }

        $allowedPoints = self::basicPointIds($basic);
        if ($pointId <= 0 || !in_array($pointId, $allowedPoints, true)) {
            error(['error' => '知识点不属于当前考场', 'code' => 400]);
        }

        $question = Question::find($questionId);
        if (!$question || intval($question->questionid ?? 0) <= 0) {
            error(['error' => '题目不存在', 'code' => 404]);
        }

        // 材料题的子题在关系表里挂的是父题，校验时回到父题。
        $rootQuestionId = intval($question->questionparent ?? 0) > 0
            ? intval($question->questionparent)
            : $questionId;
        $relation = Relation::getQuery()
            ->where('qkpointid', $pointId)
            ->where('qkquestionid', $rootQuestionId)
            ->first();
        if (!$relation) {
            error(['error' => '题目不属于当前知识点', 'code' => 400]);
        }

        $states = AnswerService::pointStates($userId, $basicId, $pointId);
        if (intval($states[$questionId]['attempts'] ?? 0) <= 0) {
            error(['error' => '请先提交本题答案后再参与讨论', 'code' => 403]);
        }

        return [
            'basic' => $basic,
            'question' => $question,
            'pointId' => $pointId,
            'questionId' => $questionId,
        ];
    }

    /**
     * 讨论列表：公开只返回已通过的一级留言及已通过的回复；
     * 额外返回当前用户自己的待审核/已拒绝留言，便于本人查看审核状态。
     */
    public static function list(int $userId, int $basicId, int $pointId, int $questionId, int $page = 1, int $limit = self::PAGE_SIZE): array
    {
        self::context($userId, $basicId, $pointId, $questionId);

        $page = max(1, $page);
        $limit = max(1, min(50, $limit));
        $offset = ($page - 1) * $limit;

        $total = Post::getQuery()
            ->where('discussbasicid', $basicId)
            ->where('discussquestionid', $questionId)
            ->where('discussparentid', 0)
            ->where('discussstatus', self::STATUS_APPROVED)
            ->count('discussid');

        $rows = Post::getQuery()
            ->select([
                'discussid', 'discussbasicid', 'discussquestionid', 'discusspointid',
                'discussuserid', 'discussparentid', 'discusscontent', 'discussstatus',
                'discusscreatetime',
            ])
            ->where('discussbasicid', $basicId)
            ->where('discussquestionid', $questionId)
            ->where('discussparentid', 0)
            ->where('discussstatus', self::STATUS_APPROVED)
            ->orderBy('discusscreatetime', 'DESC')
            ->orderBy('discussid', 'DESC')
            ->limit($limit)
            ->offset($offset)
            ->get();

        $items = self::formatPosts($rows);
        $postIds = array_column($rows, 'discussid');
        if ($postIds) {
            $replyRows = Post::getQuery()
                ->select([
                    'discussid', 'discussbasicid', 'discussquestionid', 'discusspointid',
                    'discussuserid', 'discussparentid', 'discusscontent', 'discussstatus',
                    'discusscreatetime',
                ])
                ->where('discussbasicid', $basicId)
                ->where('discussquestionid', $questionId)
                ->whereIn('discussparentid', $postIds)
                ->where('discussstatus', self::STATUS_APPROVED)
                ->orderBy('discusscreatetime', 'ASC')
                ->orderBy('discussid', 'ASC')
                ->get();
            $replies = self::formatPosts($replyRows);
            $replyMap = [];
            foreach ($replies as $reply) {
                $replyMap[intval($reply['parentId'])][] = $reply;
            }
            foreach ($items as &$item) {
                $item['replies'] = $replyMap[intval($item['id'])] ?? [];
            }
            unset($item);
        }

        $mine = self::mine($userId, $basicId, $questionId);

        return [
            'total' => intval($total),
            'items' => $items,
            'mine' => $mine,
            'page' => $page,
            'limit' => $limit,
            'hasMore' => $offset + count($rows) < intval($total),
            'maxLength' => self::MAX_CONTENT_LENGTH,
        ];
    }

    /**
     * 发布一级留言或回复。
     *
     * @return array{id:int,message:string}
     */
    public static function create(int $userId, int $basicId, int $pointId, int $questionId, string $content, int $parentId = 0): array
    {
        self::context($userId, $basicId, $pointId, $questionId);

        $content = trim(strip_tags($content));
        $length = function_exists('mb_strlen') ? mb_strlen($content, 'UTF-8') : strlen($content);
        if ($length <= 0) {
            error(['error' => '留言内容不能为空', 'code' => 400]);
        }
        if ($length > self::MAX_CONTENT_LENGTH) {
            error(['error' => '留言不能超过 ' . self::MAX_CONTENT_LENGTH . ' 字', 'code' => 400]);
        }

        $now = time();
        $recent = Post::getQuery()
            ->where('discussuserid', $userId)
            ->where('discussbasicid', $basicId)
            ->where('discusscreatetime', '>=', $now - self::RATE_WINDOW)
            ->count('discussid');
        if ($recent >= self::RATE_LIMIT) {
            error(['error' => '操作太频繁，请稍后再试', 'code' => 429]);
        }

        $parentId = max(0, $parentId);
        if ($parentId > 0) {
            $parent = Post::getQuery()
                ->where('discussid', $parentId)
                ->where('discussbasicid', $basicId)
                ->where('discussquestionid', $questionId)
                ->where('discussparentid', 0)
                ->where('discussstatus', self::STATUS_APPROVED)
                ->first();
            if (!$parent) {
                error(['error' => '只能回复已通过审核的一级留言', 'code' => 400]);
            }
        }

        $id = Post::getQuery()->insert([
            'discussbasicid' => $basicId,
            'discussquestionid' => $questionId,
            'discusspointid' => $pointId,
            'discussuserid' => $userId,
            'discussparentid' => $parentId,
            'discusscontent' => $content,
            'discussstatus' => self::STATUS_PENDING,
            'discussaudituserid' => 0,
            'discussaudittime' => 0,
            'discussauditnote' => '',
            'discussip' => Env::getClientIp(),
            'discussua' => substr((string)($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 255),
            'discusscreatetime' => $now,
            'discussupdatetime' => $now,
            'discussdeletetime' => 0,
        ]);

        return [
            'id' => $id,
            'message' => '留言已提交，审核通过后展示',
        ];
    }

    /**
     * 作者删除自己的留言；只做软删除，保留审核追溯。
     */
    public static function deleteOwn(int $userId, int $basicId, int $questionId, int $postId): array
    {
        if ($userId <= 0 || $postId <= 0) {
            error(['error' => '留言不存在', 'code' => 404]);
        }
        $post = Post::getQuery()
            ->where('discussid', $postId)
            ->where('discussuserid', $userId)
            ->where('discussbasicid', $basicId)
            ->where('discussquestionid', $questionId)
            ->first();
        if (!$post || intval($post['discussstatus'] ?? 0) === self::STATUS_DELETED) {
            error(['error' => '留言不存在或已删除', 'code' => 404]);
        }

        Post::getQuery()->where('discussid', $postId)->update([
            'discussstatus' => self::STATUS_DELETED,
            'discussupdatetime' => time(),
            'discussdeletetime' => time(),
        ]);
        return ['message' => '留言已删除'];
    }

    /**
     * 后台审核队列。
     */
    public static function adminList(int $adminId, array $filter = [], int $page = 1, int $limit = 30): array
    {
        $page = max(1, $page);
        $limit = max(1, min(200, $limit));
        $offset = ($page - 1) * $limit;

        $query = Post::getQuery();
        $status = $filter['status'] ?? null;
        if ($status !== null && $status !== '' && intval($status) >= 0) {
            $query->where('discussstatus', intval($status));
        }
        $keyword = trim((string)($filter['keyword'] ?? ''));
        if ($keyword !== '') {
            $query->where('discusscontent', 'like', '%' . $keyword . '%');
        }

        $total = (clone $query)->count('discussid');
        $rows = $query
            ->select([
                'discussid', 'discussbasicid', 'discussquestionid', 'discusspointid',
                'discussuserid', 'discussparentid', 'discusscontent', 'discussstatus',
                'discussaudituserid', 'discussaudittime', 'discussauditnote',
                'discusscreatetime',
            ])
            ->orderBy('discusscreatetime', 'DESC')
            ->orderBy('discussid', 'DESC')
            ->limit($limit)
            ->offset($offset)
            ->get();

        $userMap = self::userMap(array_column($rows, 'discussuserid'));
        $questionMap = self::questionMap(array_column($rows, 'discussquestionid'));
        $items = [];
        foreach ($rows as $row) {
            $items[] = [
                'id' => intval($row['discussid']),
                'basicId' => intval($row['discussbasicid']),
                'pointId' => intval($row['discusspointid']),
                'questionId' => intval($row['discussquestionid']),
                'parentId' => intval($row['discussparentid']),
                'content' => (string)($row['discusscontent'] ?? ''),
                'username' => $userMap[intval($row['discussuserid'])]['username'] ?? '同学',
                'question' => self::excerpt($questionMap[intval($row['discussquestionid'])] ?? ''),
                'status' => intval($row['discussstatus']),
                'statusText' => self::statusText(intval($row['discussstatus'])),
                'auditNote' => (string)($row['discussauditnote'] ?? ''),
                'auditTime' => intval($row['discussaudittime'] ?? 0) > 0
                    ? date('Y-m-d H:i', intval($row['discussaudittime']))
                    : '',
                'time' => intval($row['discusscreatetime'] ?? 0) > 0
                    ? date('Y-m-d H:i', intval($row['discusscreatetime']))
                    : '',
            ];
        }

        $pending = Post::getQuery()
            ->where('discussstatus', self::STATUS_PENDING)
            ->count('discussid');

        return [
            'total' => intval($total),
            'pending' => intval($pending),
            'items' => $items,
            'page' => $page,
            'limit' => $limit,
            'hasMore' => $offset + count($rows) < intval($total),
        ];
    }

    /**
     * 审核一条留言：action=1 通过，action=2 拒绝，action=3 撤销审核。
     */
    public static function audit(int $adminId, int $postId, int $action, string $note = ''): array
    {
        if ($adminId <= 0 || $postId <= 0 || !in_array($action, [1, 2, 3], true)) {
            error(['error' => '审核参数不正确', 'code' => 400]);
        }
        $post = Post::getQuery()->where('discussid', $postId)->first();
        if (!$post) {
            error(['error' => '留言不存在', 'code' => 404]);
        }

        return self::applyAudit($adminId, $post, $action, $note, true);
    }

    /**
     * 批量审核：只处理当前页选中的留言，状态不符的记录跳过。
     */
    public static function batchAudit(int $adminId, array $postIds, int $action): array
    {
        if ($adminId <= 0 || !in_array($action, [1, 3], true)) {
            error(['error' => '批量审核参数不正确', 'code' => 400]);
        }

        $ids = [];
        foreach ($postIds as $postId) {
            $postId = intval($postId);
            if ($postId > 0) {
                $ids[$postId] = $postId;
            }
        }
        $ids = array_values($ids);
        if (!$ids) {
            error(['error' => '请先选择留言', 'code' => 400]);
        }
        if (count($ids) > 200) {
            error(['error' => '单次最多处理 200 条留言', 'code' => 400]);
        }

        $rows = Post::getQuery()->whereIn('discussid', $ids)->get();
        $rowMap = [];
        foreach ($rows as $row) {
            $rowMap[intval($row['discussid'])] = $row;
        }

        $success = 0;
        $skipped = 0;
        foreach ($ids as $postId) {
            if (!isset($rowMap[$postId])) {
                $skipped++;
                continue;
            }
            $status = intval($rowMap[$postId]['discussstatus'] ?? 0);
            $eligible = $action === 1
                ? $status === self::STATUS_PENDING
                : in_array($status, [self::STATUS_APPROVED, self::STATUS_REJECTED], true);
            if (!$eligible) {
                $skipped++;
                continue;
            }
            $result = self::applyAudit($adminId, $rowMap[$postId], $action, '', false);
            if (!empty($result['ok'])) {
                $success++;
            } else {
                $skipped++;
            }
        }

        $message = ($action === 1 ? '批量通过完成' : '批量撤销完成')
            . '，成功 ' . $success . ' 条';
        if ($skipped > 0) {
            $message .= '，跳过 ' . $skipped . ' 条';
        }

        return [
            'message' => $message,
            'successCount' => $success,
            'skippedCount' => $skipped,
        ];
    }

    /**
     * 单条/批量共用的审核落库逻辑。
     */
    private static function applyAudit(
        int $adminId,
        array $post,
        int $action,
        string $note = '',
        bool $strict = true
    ): array
    {
        $postId = intval($post['discussid'] ?? 0);
        $current = intval($post['discussstatus'] ?? 0);
        $note = trim($note);
        if (strlen($note) > 200) {
            $note = substr($note, 0, 200);
        }

        if ($action === 3) {
            if (!in_array($current, [self::STATUS_APPROVED, self::STATUS_REJECTED], true)) {
                if ($strict) {
                    error(['error' => '只能撤销已通过或未通过的留言', 'code' => 400]);
                }
                return ['ok' => false, 'message' => '状态不允许撤销'];
            }
            $status = self::STATUS_PENDING;
            $logAction = 4;
            $logNote = '撤销审核（原状态：' . self::statusText($current) . '）';
            $message = '已撤销审核，留言回到待审核';
        } else {
            if ($current !== self::STATUS_PENDING) {
                if ($strict) {
                    error(['error' => '只能审核待审核留言', 'code' => 400]);
                }
                return ['ok' => false, 'message' => '状态不允许审核'];
            }
            $status = $action === 1 ? self::STATUS_APPROVED : self::STATUS_REJECTED;
            $logAction = $action;
            $logNote = $note;
            $message = $action === 1 ? '已通过审核' : '已拒绝并记录原因';
        }

        $now = time();
        if ($action === 3) {
            Post::getQuery()->where('discussid', $postId)->update([
                'discussstatus' => $status,
                'discussaudituserid' => 0,
                'discussaudittime' => 0,
                'discussauditnote' => '',
                'discussupdatetime' => $now,
            ]);
        } else {
            Post::getQuery()->where('discussid', $postId)->update([
                'discussstatus' => $status,
                'discussaudituserid' => $adminId,
                'discussaudittime' => $now,
                'discussauditnote' => $note,
                'discussupdatetime' => $now,
            ]);
        }

        Audit::getQuery()->insert([
            'auditpostid' => $postId,
            'auditadminid' => $adminId,
            'auditaction' => $logAction,
            'auditnote' => $logNote,
            'audittime' => $now,
        ]);

        return [
            'ok' => true,
            'message' => $message,
            'status' => $status,
        ];
    }

    public static function statusText(int $status): string
    {
        return match ($status) {
            self::STATUS_APPROVED => '已通过',
            self::STATUS_REJECTED => '未通过',
            self::STATUS_DELETED => '已删除',
            default => '审核中',
        };
    }

    private static function mine(int $userId, int $basicId, int $questionId): array
    {
        $rows = Post::getQuery()
            ->select([
                'discussid', 'discussparentid', 'discusscontent', 'discussstatus',
                'discussauditnote', 'discusscreatetime',
            ])
            ->where('discussuserid', $userId)
            ->where('discussbasicid', $basicId)
            ->where('discussquestionid', $questionId)
            ->whereIn('discussstatus', [self::STATUS_PENDING, self::STATUS_REJECTED])
            ->orderBy('discusscreatetime', 'DESC')
            ->orderBy('discussid', 'DESC')
            ->get();
        $items = [];
        foreach ($rows as $row) {
            $items[] = [
                'id' => intval($row['discussid']),
                'parentId' => intval($row['discussparentid']),
                'content' => (string)($row['discusscontent'] ?? ''),
                'status' => intval($row['discussstatus']),
                'statusText' => self::statusText(intval($row['discussstatus'])),
                'auditNote' => (string)($row['discussauditnote'] ?? ''),
                'time' => intval($row['discusscreatetime'] ?? 0) > 0
                    ? date('Y-m-d H:i', intval($row['discusscreatetime']))
                    : '',
            ];
        }
        return $items;
    }

    private static function formatPosts(array $rows): array
    {
        $userMap = self::userMap(array_column($rows, 'discussuserid'));
        $items = [];
        foreach ($rows as $row) {
            $userId = intval($row['discussuserid']);
            $items[] = [
                'id' => intval($row['discussid']),
                'parentId' => intval($row['discussparentid']),
                'content' => (string)($row['discusscontent'] ?? ''),
                'username' => $userMap[$userId]['username'] ?? '同学',
                'userphoto' => $userMap[$userId]['userphoto'] ?? '',
                'time' => intval($row['discusscreatetime'] ?? 0) > 0
                    ? date('Y-m-d H:i', intval($row['discusscreatetime']))
                    : '',
                'status' => intval($row['discussstatus']),
            ];
        }
        return $items;
    }

    private static function userMap(array $ids): array
    {
        $ids = array_values(array_unique(array_filter(array_map('intval', $ids))));
        if (!$ids) return [];
        $rows = User::getQuery()
            ->select(['userid', 'username', 'userphoto'])
            ->whereIn('userid', $ids)
            ->get();
        return array_column($rows, null, 'userid');
    }

    private static function questionMap(array $ids): array
    {
        $ids = array_values(array_unique(array_filter(array_map('intval', $ids))));
        if (!$ids) return [];
        $rows = Question::getQuery()
            ->select(['questionid', 'question'])
            ->whereIn('questionid', $ids)
            ->get();
        return array_column($rows, 'question', 'questionid');
    }

    private static function basicPointIds(Basic $basic): array
    {
        $raw = $basic->basicpoint ?? [];
        if (is_string($raw)) {
            $raw = json_decode($raw, true) ?: [];
        }
        $ids = [];
        foreach ((array)$raw as $group) {
            foreach ((array)$group as $pointId) {
                $ids[] = intval($pointId);
            }
        }
        return array_values(array_unique($ids));
    }

    private static function excerpt(string $text): string
    {
        $text = trim(preg_replace('/\s+/u', ' ', strip_tags($text)));
        return function_exists('mb_substr') ? mb_substr($text, 0, 80, 'UTF-8') : substr($text, 0, 80);
    }
}
