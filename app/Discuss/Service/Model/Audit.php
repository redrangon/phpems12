<?php

namespace PHPEMS\App\Discuss\Service\Model;

use PHPEMS\Lib\Rules\Model;

/**
 * 讨论审核记录
 * 表名: x2_discuss_audit
 */
class Audit extends Model
{
    protected static $dbTable = 'discuss_audit';
    protected static $primaryKeys = ['auditid'];

    protected static $defaultValues = [
        'auditpostid' => 0,
        'auditadminid' => 0,
        'auditaction' => 0,
        'auditnote' => '',
        'audittime' => 0,
    ];

    protected static $rules = [
        'auditpostid' => 'required|integer',
        'auditadminid' => 'required|integer',
        'auditaction' => 'required|integer',
        'auditnote' => 'string',
        'audittime' => 'integer',
    ];
}
