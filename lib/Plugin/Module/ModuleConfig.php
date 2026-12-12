<?php

namespace PHPEMS\Lib\Plugin\Module;

/**
 * 模块配置基类。
 *
 * 各模块在 app/<Module>/Service/ModuleConfig.php 中继承本类，
 * 只声明静态元数据，不查数据库、不依赖请求对象、不写业务逻辑。
 * adminEntry 可选，用于声明插件自己的后台入口路由段。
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
    protected static string $adminEntry = '';
    /** 插件声明的数据库表（不带表前缀），用于启用前校验表是否已建好。 */
    protected static array $schemaTables = [];

    public static function getMeta(string $path = ''): ModuleDescriptor
    {
        $key = strtolower(static::$key);
        $name = static::$name !== '' ? static::$name : $key;
        // 只有 system 是系统模块；其他非空类型都视为插件，方便后续扩展 demo/content 等插件类型。
        $type = strtolower(trim(static::$type));
        if ($type === '') {
            $type = 'system';
        }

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
            $path,
            trim(static::$adminEntry),
            array_values((array)static::$schemaTables)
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
