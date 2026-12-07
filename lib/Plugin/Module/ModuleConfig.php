<?php

namespace PHPEMS\Lib\Plugin\Module;

/**
 * 模块配置基类。
 *
 * 各模块在 app/<Module>/Service/ModuleConfig.php 中继承本类，
 * 只声明静态元数据，不查数据库、不依赖请求对象、不写业务逻辑。
 */
abstract class ModuleConfig
{
    protected static string $key = '';
    protected static string $name = '';
    protected static string $type = 'system';
    protected static bool $enabled = true;
    protected static string $vendor = 'phpems';
    protected static int $priority = 10;
    protected static array $requires = [];
    protected static ?string $hookRegistrar = null;
    protected static string $version = '';

    public static function getMeta(string $path = ''): ModuleDescriptor
    {
        $key = strtolower(static::$key);
        $name = static::$name !== '' ? static::$name : $key;
        $type = in_array(static::$type, ['system', 'plugin'], true) ? static::$type : 'system';

        return new ModuleDescriptor(
            $key,
            $name,
            $type,
            static::$enabled,
            static::$vendor,
            static::$priority,
            array_values((array)static::$requires),
            static::$hookRegistrar,
            static::$version,
            $path
        );
    }

    public static function getStyle(string $UA):array
    {
        return [
            'css' => [],
            'js' => []
        ];
    }
}
