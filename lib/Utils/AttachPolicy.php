<?php

namespace PHPEMS\Lib\Utils;

use PHPEMS\Lib\Config\Site\Attach;

/**
 * 附件作用域策略
 *
 * 单一数据源：lib/Config/Site/Attach.php 的 scopes / extensions / aliases / inlineMimes
 * 上传（FileProvider）与下载输出（FileResponse 调用方）共用本类，避免白名单多处漂移。
 */
class AttachPolicy
{
    public const SCOPES = ['public', 'private'];

    private string $scope;

    private int $maxSize;

    private array $mimes;

    private array $extensions;

    private array $aliases;

    private static ?array $inlineMimes = null;

    public function __construct(string $scope = 'public')
    {
        $config = DI(Attach::class, 'default');
        $scopes = (array)($config->scopes ?? []);
        if (!isset($scopes[$scope])) {
            $scope = 'public';
        }
        $profile = $scopes[$scope] ?? ['maxSize' => 524288000, 'mimes' => []];
        $this->scope = $scope;
        $this->maxSize = (int)($profile['maxSize'] ?? 0);
        $this->mimes = (array)($profile['mimes'] ?? []);
        $this->extensions = (array)($config->extensions ?? []);
        $this->aliases = (array)($config->aliases ?? []);
    }

    public static function isScope(string $scope): bool
    {
        return in_array($scope, self::SCOPES, true);
    }

    public function getScope(): string
    {
        return $this->scope;
    }

    public function maxSize(): int
    {
        return $this->maxSize;
    }

    public function allows(string $mime): bool
    {
        return in_array($mime, $this->mimes, true);
    }

    /**
     * MIME 对应的安全落盘扩展名，不在映射表内返回 null
     */
    public function extensionFor(string $mime): ?string
    {
        return $this->extensions[$mime] ?? null;
    }

    public function normalizeExtension(string $ext): string
    {
        $ext = strtolower($ext);
        return $this->aliases[$ext] ?? $ext;
    }

    /**
     * 下载时可直接内联输出的 MIME 列表
     */
    public static function inlineMimes(): array
    {
        if (self::$inlineMimes === null) {
            $config = DI(Attach::class, 'default');
            self::$inlineMimes = (array)($config->inlineMimes ?? []);
        }
        return self::$inlineMimes;
    }

    /**
     * 输出 MIME 白名单映射：命中则原样输出，否则降级为二进制流
     */
    public static function outputMime(string $mime): string
    {
        return in_array($mime, self::inlineMimes(), true) ? $mime : 'application/octet-stream';
    }

    public static function chunkSize(): int
    {
        $config = DI(Attach::class, 'default');
        return (int)($config->chunkSize ?: 8192);
    }

    /**
     * 覆盖当前作用域白名单（保持旧 setAllowedMimes 语义）
     */
    public function setMimes(array $mimes): void
    {
        $this->mimes = $mimes;
    }

    public function setMaxSize(int $bytes): void
    {
        $this->maxSize = $bytes;
    }
}
