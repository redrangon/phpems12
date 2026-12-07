<?php

namespace PHPEMS\App\Content\Service\Model;

use PHPEMS\Lib\Rules\Model;

/**
 * Content 模型
 * 表名: content
 */
class Content extends Model
{
    protected static $dbName = 'mysql.default';
    protected static $dbTable = 'content';
    protected static $primaryKeys = ['contentid'];

    /**
     * 默认值（不含主键字段）
     */
    protected static $defaultValues = [
        'contentcatid' => 0,
        'contentmoduleid' => 0,
        'contentuserid' => 0,
        'contentusername' => '',
        'contentmodifier' => '',
        'contenttitle' => '',
        'contenttags' => '',
        'contentkeywords' => '',
        'contentthumb' => '',
        'contentlink' => '',
        'contentinputtime' => 0,
        'contentmodifytime' => 0,
        'contentsequence' => 0,
        'contentdescribe' => '',
        'contentinfo' => '',
        'contentstatus' => 0,
        'contenttemplate' => '',
        'contenttext' => '',
        'contentview' => null
    ];

    /**
     * 字段校验规则（不含主键字段）
     */
    protected static $rules = [
        'contentcatid' => 'integer',
        'contentmoduleid' => 'integer',
        'contentuserid' => 'integer',
        'contentusername' => 'string',
        'contentmodifier' => 'string',
        'contenttitle' => 'required|string',
        'contenttags' => 'string',
        'contentkeywords' => 'string',
        'contentthumb' => 'string',
        'contentlink' => 'string',
        'contentinputtime' => 'integer',
        'contentmodifytime' => 'integer',
        'contentsequence' => 'integer',
        'contentdescribe' => 'string',
        'contentinfo' => 'string',
        'contentstatus' => 'integer',
        'contenttemplate' => 'string',
        'contenttext' => 'string',
        'contentview' => 'integer'
    ];

    /**
     * 字段校验规则失败后的提示信息
     */
    protected static $ruleMessages = [
        'contenttitle' => '请填写内容标题'
    ];

    /**
     * 根据主键列表查找
     * @param array $ids
     * @return array
     */
    public static function findByIds(array $ids): array
    {
        return self::getQuery()->whereIn('contentid', $ids)->get();
    }
}
