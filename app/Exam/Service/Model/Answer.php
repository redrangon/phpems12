<?php

namespace PHPEMS\App\Exam\Service\Model;

use PHPEMS\Lib\Rules\Model;

/**
 * Answer 模型
 * 表名: x2_exam_answer
 */
class Answer extends Model
{
    protected static $dbTable = 'exam_answer';
    protected static $primaryKeys = ['eanswerid'];

    protected static $defaultValues = [
        'eansweruserid' => 0,
        'eanswerbasicid' => 0,
        'eanswerpointid' => 0,
        'eanswerquestionid' => 0,
        'eanswermaterialid' => 0,
        'eanswerlasttext' => '',
        'eanswerlastcorrect' => null,
        'eanswerfirstcorrect' => null,
        'eanswertimes' => 0,
        'eanswerrightcount' => 0,
        'eanswerwrongcount' => 0,
        'eanswerfirsttime' => 0,
        'eanswerlasttime' => 0,
    ];

    protected static $rules = [
        'eansweruserid' => 'required|integer',
        'eanswerbasicid' => 'required|integer',
        'eanswerpointid' => 'required|integer',
        'eanswerquestionid' => 'required|integer',
        'eanswermaterialid' => 'integer',
        'eanswerlasttext' => 'required|string',
        'eanswerlastcorrect' => 'integer',
        'eanswerfirstcorrect' => 'integer',
        'eanswertimes' => 'integer',
        'eanswerrightcount' => 'integer',
        'eanswerwrongcount' => 'integer',
        'eanswerfirsttime' => 'integer',
        'eanswerlasttime' => 'integer',
    ];

    /**
     * 当前用户某道题的答题记录
     */
    public static function getByUserQuestion(int $userId, int $basicId, int $pointId, int $questionId): ?array
    {
        return self::getQuery()
            ->where('eansweruserid', $userId)
            ->where('eanswerbasicid', $basicId)
            ->where('eanswerpointid', $pointId)
            ->where('eanswerquestionid', $questionId)
            ->first();
    }
}
