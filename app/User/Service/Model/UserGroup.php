<?php

namespace PHPEMS\App\User\Service\Model;

use PHPEMS\Lib\Rules\Model;

/**
 * UserGroup 模型
 * 表名: x2_user_group
 */
class UserGroup extends Model
{
    protected static $dbName = 'mysql.default';
    protected static $dbTable = 'user_group';
    protected static $primaryKeys = ["groupid"];
	
	
	/**
     * 默认值（不含主键字段）
     * 字符串类型默认值为空字符串 ""
     * 整数类型默认值为 0
     * 可空字段默认值为 null
     */
    protected static $defaultValues = [
        'groupname' => "",
        'groupmoduleid' => 0,
        'groupdescribe' => "",
        'groupright' => "",
        'groupmoduledefault' => 0,
        'groupdefault' => 0
    ];

    /**
     * 字段校验规则（不含主键字段）
     * required: 必填（NOT NULL 且无默认值的字段）
     * int: 整数类型
     * float: 浮点数类型
     * string: 字符串类型
     * date: 日期类型
     */
    protected static $rules = [
        'groupname' => 'string',
        'groupmoduleid' => 'integer',
        'groupdescribe' => 'string',
        'groupright' => 'string',
        'groupmoduledefault' => 'integer',
        'groupdefault' => 'integer'
    ];

    /**
     * 字段校验规则失败后的提示信息
     */
    protected static $ruleMessages = [
        'groupname' => '请填写用户组名',
    ];

    // ========== 常用查询方法 ==========

    /**
     * 根据ID查找记录
     * @param mixed $id
     * @return self|null
     */
    public static function findById($id): ?self
    {
        return self::find($id);
    }

    /**
     * 获取所有记录
     * @return array
     */
    public static function getAll(): array
    {
        return self::getQuery()->get();
    }

    /**
     * 根据主键列表查找
     * @param array $ids
     * @return array
     */
    public static function findByIds(array $ids): array
    {
        return self::getQuery()->whereIn('groupid', $ids)->get();
    }

    public static function findDefaultGroup(): ?static
    {
        $result = static::getQuery()->where('groupdefault',1)->first();
        return new static($result);
    }

}
