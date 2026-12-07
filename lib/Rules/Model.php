<?php

namespace PHPEMS\Lib\Rules;

use Exception;
use PHPEMS\Lib\DataBase\DB;
use PHPEMS\Lib\DataBase\QueryBuilder;
use PHPEMS\Lib\Plugin\Hook\Hook;
use PHPEMS\Lib\Utils\Validator;

abstract class Model
{
    protected static $dbName = 'mysql.default';
    protected static $dbTable = '';
    protected static $primaryKeys = [];

    protected $properties = [];

    protected ?string $instanceDbName = null;

    protected static $defaultValues = [];

    protected static $rules = [];

    protected static $ruleMessages = [];
    protected $exists = false;

    public static function fill(array $attributes): array
    {
        if(empty(static::$defaultValues))return $attributes;
        foreach(static::$defaultValues as $key => $value)
        {
            if (!array_key_exists($key, $attributes)) {
                $attributes[$key] = $value;
            }
        }
        return $attributes;
    }

    public static function fillWithInit(array $attributes): static
    {
        return new static(static::fill($attributes));
    }

    /**
     * @throws Exception
     */
    public static function validate(array $data): bool
    {
        $validator = new Validator( $data, static::$rules, static::$ruleMessages);
        if($validator->fails())
        {
            throw new Exception($validator->firstError());
        }
        else return true;
    }

    public function __construct(array $properties = [])
    {
        $this->properties = $properties;
        if($properties[$this->getKeyName()]??false)$this->exists = true;
    }

    public function withDataBase(?string $dbName = null): static
    {
        $this->instanceDbName = $dbName??static::$dbName;
        return $this;
    }

    public function getInstanceQuery(): QueryBuilder
    {
        return static::getQuery($this->instanceDbName??static::$dbName);
    }

    public function __get($key)
    {
        $key = strtolower($key);
        return $this->properties[$key]??null;
    }

    public function __set($key, $value)
    {
        $key = strtolower($key);
        $this->properties[$key] = $value;
    }

    public function getRaw()
    {
        return $this->properties;
    }

    public function getKeyName(): string
    {
        return static::$primaryKeys[0] ?? 'id';
    }

    public function toValidate(): bool
    {
        return self::validate($this->properties);
    }

    // ===== 持久化 =====
    public function save(): bool
    {
        $isUpdate = $this->exists;
        $data = Hook::applyFilters('model.save.before', $this->properties, $this, $isUpdate);
        if (is_array($data)) {
            $this->properties = $data;
        }

        $query = $this->getInstanceQuery();
        $pk = $this->getKeyName();
        if ($this->exists) {
            // 更新：使用主键
            $query->where($pk, $this->properties[$pk]);
            $result = $query->update($this->properties);
        } else {
            // 插入
            $id = $query->insert($this->properties);
            if ($id) {
                $this->properties[$pk] = $id;
            }
            $this->exists = true;
            $result = true;
        }
        Hook::doAction('model.save.after', $this, (bool)$result, $isUpdate);
        return (bool)$result;
    }

    public function delete(): bool
    {
        if (!$this->exists) return false;
        Hook::doAction('model.delete.before', $this);
        $pk = $this->getKeyName();
        $result = (bool)$this->getInstanceQuery()->where($pk, $this->properties[$pk])->delete();
        Hook::doAction('model.delete.after', $this, $result);
        return $result;
    }

    public static function getPrimaryKey()
    {
        return static::$primaryKeys[0];
    }

    public static function getTableName(): string
    {
        return static::$dbTable;
    }

    public function __call($method, $params)
    {
        $query = $this->getInstanceQuery();
        if(method_exists($query, $method))
        return $query->$method(...$params);
        else return null;
    }

    public static function find(mixed $id, ?string $dbName = null): static
    {
        $query = static::getQuery($dbName);
        $result = $query->where(static::getPrimaryKey(), $id)->first();
        $model = (new static($result ?? []))->withDataBase($dbName);
        Hook::doAction('model.found', $model, $id, $dbName);
        return $model;
    }


    public static function getQuery(?string $dbName = null): QueryBuilder
    {
        return new QueryBuilder(DI($dbName??static::$dbName), static::$dbTable);
    }

    public static function getDB(?string $dbName = null):DB
    {
        return DI($dbName??static::$dbName);
    }
}