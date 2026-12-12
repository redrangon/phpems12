<?php

namespace PHPEMS\App\Exam\Service\Model;

use PHPEMS\Lib\Rules\Model;

class Review extends Model
{
    protected static $dbName = 'mysql.default';
    protected static $dbTable = 'exam_review';
    protected static $primaryKeys = ['reviewid'];

    protected static $defaultValues = [
        'reviewuserid' => 0,
        'reviewbasicid' => 0,
        'reviewpointid' => 0,
        'reviewquestionid' => 0,
        'reviewstage' => 0,
        'reviewnexttime' => 0,
        'reviewstreak' => 0,
        'reviewwrongcount' => 0,
        'reviewlastresult' => 0,
        'reviewfirsttime' => 0,
        'reviewlasttime' => 0,
        'reviewcreatetime' => 0,
        'reviewupdatetime' => 0
    ];

    protected static $rules = [
        'reviewuserid' => 'required|integer',
        'reviewbasicid' => 'required|integer',
        'reviewpointid' => 'required|integer',
        'reviewquestionid' => 'required|integer',
        'reviewstage' => 'integer',
        'reviewnexttime' => 'integer',
        'reviewstreak' => 'integer',
        'reviewwrongcount' => 'integer',
        'reviewlastresult' => 'integer',
        'reviewfirsttime' => 'integer',
        'reviewlasttime' => 'integer',
        'reviewcreatetime' => 'integer',
        'reviewupdatetime' => 'integer'
    ];
}
