<?php

namespace PHPEMS\App\Exam\Service\Model;

use PHPEMS\Lib\Rules\Model;

class ReviewLog extends Model
{
    protected static $dbName = 'mysql.default';
    protected static $dbTable = 'exam_review_log';
    protected static $primaryKeys = ['reviewlogid'];

    protected static $defaultValues = [
        'reviewloguserid' => 0,
        'reviewlogbasicid' => 0,
        'reviewlogpointid' => 0,
        'reviewlogquestionid' => 0,
        'reviewlogresult' => 0,
        'reviewlogstagebefore' => 0,
        'reviewlogstageafter' => 0,
        'reviewlognexttime' => 0,
        'reviewlogtime' => 0
    ];

    protected static $rules = [
        'reviewloguserid' => 'required|integer',
        'reviewlogbasicid' => 'required|integer',
        'reviewlogpointid' => 'required|integer',
        'reviewlogquestionid' => 'required|integer',
        'reviewlogresult' => 'integer',
        'reviewlogstagebefore' => 'integer',
        'reviewlogstageafter' => 'integer',
        'reviewlognexttime' => 'integer',
        'reviewlogtime' => 'integer'
    ];
}
