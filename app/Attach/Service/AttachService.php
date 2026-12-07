<?php

namespace PHPEMS\App\Attach\Service;

use PHPEMS\App\Attach\Service\Model\Attach;
use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\Utils\FileProvider;
use PHPEMS\Lib\Utils\FileService\FileUploader;

class AttachService
{
    /**
     * 通用上传接口允许的级别（face 由人脸通道内部写入，不对外开放）
     */
    public const SCOPES = ['public', 'private'];

    /**
     * 上传文件并登记附件
     *
     * @param FileUploader $file 上传的文件
     * @param string $scope public|private
     * @param string $owner 归属用户 passport
     * @param string $refType 业务引用类型
     * @param string $refId 业务引用主键
     * @return array{key:string,scope:string,name:string,size:int,mime:string,path:string,url:string}
     */
    public static function upload(
        FileUploader $file,
        string $scope = 'public',
        string $owner = '',
        string $refType = '',
        string $refId = ''
    ): array {
        if (!in_array($scope, self::SCOPES, true)) {
            error(['error' => '不支持的附件级别', 'code' => 400]);
        }
        if ($scope === 'private' && $owner === '') {
            error(['error' => '缺少附件归属人', 'code' => 400]);
        }

        $provider = new FileProvider($scope);
        $result = $provider->upload($file);
        if (!($result['success'] ?? false)) {
            error(['error' => $result['error'] ?? '上传失败', 'code' => 400]);
        }

        // key 为 128 位随机数，碰撞概率可忽略，这里仍做一次兜底重试
        $key = bin2hex(random_bytes(16));
        if (Attach::getQuery()->where('attachkey', $key)->first()) {
            $key = bin2hex(random_bytes(16));
        }

        $attach = Attach::fillWithInit([
            'attachkey' => $key,
            'attachscope' => $scope,
            'attachpath' => $result['path'],
            'attachname' => $result['name'],
            'attachext' => $result['ext'],
            'attachmime' => $result['mime'],
            'attachsize' => $result['size'],
            'attachhash' => $result['hash'],
            'attachowner' => $owner,
            'attachreftype' => $refType,
            'attachrefid' => $refId,
            'attachstatus' => 1,
            'attachtime' => TIME,
            'attachupdatetime' => TIME,
        ]);
        if (!$attach->save()) {
            error(['error' => '附件登记失败', 'code' => 500]);
        }

        return [
            'key' => $key,
            'scope' => $scope,
            'name' => $result['name'],
            'size' => $result['size'],
            'mime' => $result['mime'],
            'path' => $result['path'], // 兼容旧前端：public 可直接使用
            'url' => self::url($key, $scope),
        ];
    }

    /**
     * 生成私有附件下载地址（相对路径，与现有前端调用习惯一致）
     */
    public static function url(string $key, string $scope = 'private'): string
    {
        return 'index.php/attach/app/download/index?key=' . rawurlencode($key);
    }

    /**
     * 批量把附件 key 映射为下载地址
     *
     * @return array<string,string> key => url
     */
    public static function urlsForKeys(array $keys): array
    {
        $keys = array_values(array_unique(array_filter($keys, fn($k) => is_string($k) && $k !== '')));
        if (!$keys) {
            return [];
        }
        $rows = Attach::getQuery()
            ->select(['attachkey', 'attachscope', 'attachstatus'])
            ->whereIn('attachkey', $keys)
            ->where('attachstatus', 1)
            ->get();
        $map = [];
        foreach ($rows as $row) {
            $map[$row['attachkey']] = self::url($row['attachkey'], (string)$row['attachscope']);
        }
        return $map;
    }

    /**
     * 收纳服务器上的既有文件：搬到指定级别目录 + 登记附件
     *
     * @return array{key:string,path:string,url:string}
     */
    public static function adopt(
        string $sourcePath,
        string $scope = 'private',
        string $owner = '',
        string $refType = '',
        string $refId = ''
    ): array {
        if (!in_array($scope, self::SCOPES, true)) {
            error(['error' => '不支持的附件级别', 'code' => 400]);
        }
        $provider = new FileProvider($scope);
        $result = $provider->transferWithMeta($sourcePath);

        $key = bin2hex(random_bytes(16));
        $attach = Attach::fillWithInit([
            'attachkey' => $key,
            'attachscope' => $scope,
            'attachpath' => $result['path'],
            'attachname' => $result['name'],
            'attachext' => $result['ext'],
            'attachmime' => $result['mime'],
            'attachsize' => $result['size'],
            'attachhash' => $result['hash'],
            'attachowner' => $owner,
            'attachreftype' => $refType,
            'attachrefid' => $refId,
            'attachstatus' => 1,
            'attachtime' => TIME,
            'attachupdatetime' => TIME,
        ]);
        if (!$attach->save()) {
            error(['error' => '附件登记失败', 'code' => 500]);
        }

        return ['key' => $key, 'path' => $result['path'], 'url' => self::url($key, $scope)];
    }

    /**
     * 判断当前用户是否有权读取该附件
     */
    public static function canRead(Attach $attach, ?User $user): bool
    {
        if ($attach->attachscope === 'public') {
            return true;
        }
        if (!$user || !$user->userid) {
            return false;
        }
        if ($user->isAdmin()) {
            return true;
        }
        return $attach->attachowner !== ''
            && $attach->attachowner === (string)$user->userpassport;
    }
}
