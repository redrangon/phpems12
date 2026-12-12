<?php

namespace PHPEMS\App\Discuss\Service\Model;

use PHPEMS\Lib\Rules\Model;

/**
 * 讨论留言
 * 表名: x2_discuss_post
 */
class Post extends Model
{
    protected static $dbTable = 'discuss_post';
    protected static $primaryKeys = ['discussid'];

    protected static $defaultValues = [
        'discussbasicid' => 0,
        'discussquestionid' => 0,
        'discusspointid' => 0,
        'discussuserid' => 0,
        'discussparentid' => 0,
        'discusscontent' => '',
        'discussstatus' => 0,
        'discussaudituserid' => 0,
        'discussaudittime' => 0,
        'discussauditnote' => '',
        'discussip' => '',
        'discussua' => '',
        'discusscreatetime' => 0,
        'discussupdatetime' => 0,
        'discussdeletetime' => 0,
    ];

    protected static $rules = [
        'discussbasicid' => 'required|integer',
        'discussquestionid' => 'required|integer',
        'discusspointid' => 'required|integer',
        'discussuserid' => 'required|integer',
        'discussparentid' => 'integer',
        'discusscontent' => 'required|string',
        'discussstatus' => 'integer',
        'discussaudituserid' => 'integer',
        'discussaudittime' => 'integer',
        'discussauditnote' => 'string',
        'discussip' => 'string',
        'discussua' => 'string',
        'discusscreatetime' => 'integer',
        'discussupdatetime' => 'integer',
        'discussdeletetime' => 'integer',
    ];
}
