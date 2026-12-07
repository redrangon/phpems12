<?php

namespace PHPEMS\Lib\Utils;

use Exception;
use finfo;
use PHPEMS\Lib\Config\Site\Attach;
use PHPEMS\Lib\Utils\FileService\FileStream;
use PHPEMS\Lib\Utils\FileService\FileUploader;
use RuntimeException;

class FileProvider
{
    /**
     * 当前作用域策略（白名单、体积上限、扩展名映射的唯一来源）
     */
    private AttachPolicy $policy;

    private string $storagePath;

    /**
     * @param bool|string $scope public|private，兼容旧的 bool 传参（true = private）
     */
    public function __construct(bool|string $scope = 'public')
    {
        $scope = $scope === true ? 'private' : (string)$scope;
        if (!AttachPolicy::isScope($scope)) {
            $scope = 'public';
        }
        $this->policy = new AttachPolicy($scope);

        $config = DI(Attach::class, 'default');
        $storagePath = $scope === 'private' ? $config->privateSavePath : $config->publicSavePath;
        if (!is_dir($storagePath)) {
            mkdir($storagePath, 0755, true);
        }
        $this->storagePath = rtrim((string)realpath($storagePath), DIRECTORY_SEPARATOR);
    }

    public function getScope(): string
    {
        return $this->policy->getScope();
    }

    /**
     * 覆盖当前作用域允许的 MIME（保留旧接口，实际生效在 Policy）
     */
    public function setAllowedMimes(array $mimes): self
    {
        $this->policy->setMimes($mimes);
        return $this;
    }

    /**
     * 覆盖当前作用域体积上限（保留旧接口，实际生效在 Policy）
     */
    public function setMaxSize(int $bytes): self
    {
        $this->policy->setMaxSize($bytes);
        return $this;
    }

    /**
     * 上传文件
     *
     * 检查顺序（性能优先）：
     * 1. 上传错误检查 - 零成本
     * 2. 文件大小检查 - 零成本（PHP 已在内存中）
     * 3. MIME 类型检测 - 只读文件头部 16KB
     * 4. 白名单与扩展名一致性校验
     * 5. 移动文件 - I/O 操作
     *
     * @param FileUploader $file 上传的文件
     * @param string|null $subDir 子目录
     * @return array 上传结果
     */
    public function upload(FileUploader $file, string $subDir = null): array
    {
        if ($file->getError() !== UPLOAD_ERR_OK) {
            return $this->handleUploadError($file->getError());
        }

        if ($file->getSize() > $this->policy->maxSize()) {
            return ['success' => false, 'error' => 'File too large'];
        }

        $originalName = (string)$file->getClientFilename();
        $mime = $this->detectMimeType(DI(FileStream::class, $file->getTempFilePath()), $originalName);

        $check = $this->validateMime($mime, $originalName);
        if (!$check['ok']) {
            return ['success' => false, 'error' => $check['error']];
        }
        $extension = $check['ext'];

        $targetDir = $this->resolveTargetDir($subDir);
        $targetPath = $targetDir . DIRECTORY_SEPARATOR . $this->generateSafeFilename($extension);

        $file->moveTo($targetPath);

        return [
            'success'    => true,
            'path'       => $this->relativePath($targetPath),
            'targetPath' => $targetPath,
            'scope'      => $this->getScope(),
            'name'       => $originalName,
            'ext'        => $extension,
            'mime'       => $mime,
            'size'       => (int)$file->getSize(),
            'hash'       => (string)hash_file('sha256', $targetPath),
        ];
    }

    /**
     * 搬运服务器上已存在的文件到当前作用域目录
     *
     * @throws Exception
     */
    public function transfer(string $originalName): string
    {
        return $this->transferWithMeta($originalName)['path'];
    }

    /**
     * 搬运服务器上已存在的文件，并返回完整元数据（供附件登记使用）
     *
     * @throws Exception
     */
    public function transferWithMeta(string $originalName): array
    {
        $mime = $this->detectMimeType(DI(FileStream::class, $originalName));

        $check = $this->validateMime($mime, $originalName);
        if (!$check['ok']) {
            throw new Exception('文件格式错误');
        }

        $targetDir = $this->resolveTargetDir();
        $targetPath = $targetDir . DIRECTORY_SEPARATOR . $this->generateSafeFilename($check['ext']);

        rename($originalName, $targetPath);

        return [
            'path' => $this->relativePath($targetPath),
            'targetPath' => $targetPath,
            'scope' => $this->getScope(),
            'name' => basename($originalName),
            'ext' => $check['ext'],
            'mime' => $mime,
            'size' => (int)filesize($targetPath),
            'hash' => (string)hash_file('sha256', $targetPath),
        ];
    }

    /**
     * 白名单 + MIME/扩展名一致性校验（上传与搬运共用）
     *
     * @return array{ok:bool,ext:string,error:string}
     */
    private function validateMime(string $mime, ?string $clientFilename = null): array
    {
        if (!$this->policy->allows($mime)) {
            return ['ok' => false, 'ext' => '', 'error' => 'Invalid file type' . $mime];
        }

        $extension = $this->policy->extensionFor($mime);
        if ($extension === null) {
            return ['ok' => false, 'ext' => '', 'error' => 'Unsupported MIME type' . $mime];
        }

        if ($clientFilename !== null && $clientFilename !== '') {
            $originalExt = strtolower(pathinfo($clientFilename, PATHINFO_EXTENSION));
            if ($originalExt !== '' && $this->policy->normalizeExtension($originalExt) !== $extension) {
                return ['ok' => false, 'ext' => '', 'error' => 'File extension does not match content type' . $mime];
            }
        }

        return ['ok' => true, 'ext' => $extension, 'error' => ''];
    }

    /**
     * 计算并创建目标目录，返回其真实路径（含归属校验）
     */
    private function resolveTargetDir(?string $subDir = null): string
    {
        $subDir = $subDir ?: date('Ymd');
        $subDir = preg_replace('/[^a-zA-Z0-9_-]/', '', $subDir);
        if ($subDir === '') {
            $subDir = 'default';
        }

        $targetDir = $this->storagePath . DIRECTORY_SEPARATOR . $subDir;
        if (!is_dir($targetDir)) {
            if (!mkdir($targetDir, 0755, true) && !is_dir($targetDir)) {
                throw new RuntimeException("Failed to create directory: {$targetDir}");
            }
        }

        $realTargetDir = realpath($targetDir);
        if ($realTargetDir === false
            || !str_starts_with($realTargetDir, $this->storagePath . DIRECTORY_SEPARATOR)) {
            throw new RuntimeException("Invalid upload directory: {$targetDir}");
        }
        return $realTargetDir;
    }

    private function relativePath(string $targetPath): string
    {
        // Windows 下 realpath 可能与 PEPATH 分隔符不一致，统一成 / 再比对
        $normalized = str_replace('\\', '/', $targetPath);
        $prefix = rtrim(str_replace('\\', '/', PEPATH), '/') . '/';
        if (str_starts_with($normalized, $prefix)) {
            return substr($normalized, strlen($prefix));
        }
        return ltrim(str_replace('\\', '/', str_replace(PEPATH, '', $targetPath)), '/');
    }

    private function handleUploadError(int $errorCode): array
    {
        $messages = [
            UPLOAD_ERR_INI_SIZE => 'File exceeds upload_max_filesize',
            UPLOAD_ERR_FORM_SIZE => 'File exceeds MAX_FILE_SIZE',
            UPLOAD_ERR_PARTIAL => 'File partially uploaded',
            UPLOAD_ERR_NO_FILE => 'No file uploaded',
            UPLOAD_ERR_NO_TMP_DIR => 'Missing temporary folder',
            UPLOAD_ERR_CANT_WRITE => 'Failed to write file',
            UPLOAD_ERR_EXTENSION => 'File upload stopped by extension',
        ];
        $msg = $messages[$errorCode] ?? 'Unknown upload error';
        return ['success' => false, 'error' => $msg];
    }

    /**
     * 检测文件的 MIME 类型（只读头部，避免大文件占用内存）
     */
    private function detectMimeType(FileStream $stream, ?string $originalName = null, int $sampleSize = 16384): string
    {
        $stream->rewind();
        $header = $stream->read($sampleSize);
        $fInfo = new finfo(FILEINFO_MIME_TYPE);
        $mime = $fInfo->buffer($header);

        // 对 JSON 进行特殊处理
        if ($originalName !== null && strtolower(pathinfo($originalName, PATHINFO_EXTENSION)) === 'json') {
            if (in_array($mime, ['text/plain', 'text/x-json', 'application/json', 'application/octet-stream'], true)) {
                $trimmed = ltrim($header);
                if (str_starts_with($trimmed, '{') || str_starts_with($trimmed, '[')) {
                    return 'application/json';
                }
            }
        }
        return $mime ?: 'application/octet-stream';
    }

    /**
     * 生成安全文件名（随机 32hex，避免冲突和特殊字符）
     */
    private function generateSafeFilename(string $extension): string
    {
        return bin2hex(random_bytes(16)) . '.' . $extension;
    }
}
