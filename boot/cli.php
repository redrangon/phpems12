<?php

// 仅允许命令行执行：防止 task/、cli/、sandbox/ 下的脚本被 Web 直接请求触发
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

use PHPEMS\Lib\DataBase\DBProvider;
use PHPEMS\Lib\DI\DI;
define("TIME",time());
require_once(PEPATH."/vendor/autoload.php");
require_once (PEPATH."/boot/helpers.php");
DI::bind('mysql.default',function(){
    return DBProvider::Create();
});
DI::bind('mysql.phpems',function(){
    return DBProvider::Create('phpems');
});
DI::bind('redis.default',function(){
    return DBProvider::CreateRedis();
});
DI::bind(\PHPEMS\Lib\Plugin\Hook\HookManager::class, function(){
    return \PHPEMS\Lib\Plugin\Hook\HookManager::getInstance();
});
\PHPEMS\Lib\Plugin\Hook\HookProvider::boot();
