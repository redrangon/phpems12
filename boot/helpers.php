<?php

use PHPEMS\Lib\DI\DI;

if(!function_exists('MCC'))
{
    function MCC(string $endPoint): string
    {
        $className = 'PHPEMS\\App\\' . ucfirst($endPoint) . '\\Service\\ModuleConfig';

        if (!class_exists($className)) {
            throw new \RuntimeException(sprintf(
                'ModuleConfig class not found: %s (app: %s)',
                $className,
                $endPoint
            ));
        }

        return $className;
    }
}

if(!function_exists('DI'))
{
    function DI($class,$args = null)
    {
        return DI::get($class,$args);
    }
}

if (!function_exists('e')) {
    function e($str): string
    {
        return htmlspecialchars($str ??'', ENT_QUOTES, 'UTF-8');
    }
}

if(!function_exists('error'))
{
    /**
     * @throws Exception
     */
    function error(string | array $msg): void
    {
        $payload = match (true) {
            is_array($msg) => [
                'code' => $msg['code']??400,
                'msg' => $msg['error'] ?? 'Error'
            ],
            default => [
                'code' => 400,
                'msg' => $msg
            ]
        };
        throw new Exception($payload['msg'],$payload['code']);
    }
}

if (!function_exists('vite')) {
    function vite(string $baseDir = ''): ?string {
        // 如果未传入 baseDir，默认认为当前文件在项目根目录或子目录
        if ($baseDir === '') {
            $baseDir = PEPATH; // 假设此函数在 helpers/ 等子目录中
        }
        $assetsDir = $baseDir . '/public/assets';
        // 检查目录是否存在
        if (!is_dir($assetsDir)) {
            return null;
        }
        // 扫描目录中的所有 .js 文件
        $files = glob($assetsDir . '/main*.js');
        if (empty($files)) {
            return null;
        }
        // 取第一个匹配的文件（通常只有一个）
        $filePath = $files[0];
        // 返回文件名（不含路径）
        return basename($filePath);
    }
}
