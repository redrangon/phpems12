<?php

namespace PHPEMS\App\Attach\Service\Model;

use PHPEMS\Lib\Rules\Model;

class Attach extends Model
{
    protected static $dbName = 'mysql.default'; // 连接名
    protected static $dbTable = 'attach'; // 表名（自动加前缀）
    protected static $primaryKeys = ['attachid']; // 主键名

    /**
     * 默认值（不含主键字段）
     */
    protected static $defaultValues = [
        'attachkey' => '',
        'attachscope' => 'public',
        'attachpath' => '',
        'attachname' => '',
        'attachext' => '',
        'attachmime' => '',
        'attachsize' => 0,
        'attachhash' => '',
        'attachowner' => '',
        'attachreftype' => '',
        'attachrefid' => '',
        'attachstatus' => 1,
        'attachtime' => 0,
        'attachupdatetime' => 0,
    ];

    /**
     * 字段校验规则（不含主键字段）
     */
    protected static $rules = [
        'attachkey' => 'required|string',
        'attachscope' => 'required|string',
        'attachpath' => 'required|string',
        'attachname' => 'string',
        'attachext' => 'string',
        'attachmime' => 'string',
        'attachsize' => 'integer',
        'attachhash' => 'string',
        'attachowner' => 'string',
        'attachreftype' => 'string',
        'attachrefid' => 'string',
        'attachstatus' => 'integer',
        'attachtime' => 'integer',
        'attachupdatetime' => 'integer',
    ];

    /**
     * 字段校验规则失败后的提示信息
     */
    protected static $ruleMessages = [
        'attachkey' => '请填写附件标识',
        'attachscope' => '请填写附件级别',
        'attachpath' => '请填写附件路径',
    ];

    /**
     * 按对外 key 查询有效附件
     */
    public static function findByKey(string $key): static
    {
        $row = static::getQuery()
            ->where('attachkey', $key)
            ->where('attachstatus', 1)
            ->first();
        return new static($row ?? []);
    }
}
