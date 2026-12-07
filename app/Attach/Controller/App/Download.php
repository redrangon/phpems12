<?php

namespace PHPEMS\App\Attach\Controller\App;

use PHPEMS\App\Attach\Service\AttachService;
use PHPEMS\App\Attach\Service\Model\Attach;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;
use PHPEMS\Lib\Utils\AttachPolicy;
use PHPEMS\Lib\Utils\FileResponse;

class Download extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user'];
    static public function getRoutes():array
    {
        return [
            'index' => 'Index'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [];
        return $flows[$action]??self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    public function Index():void
    {
        $key = (string)($this->request->get('key') ?? '');
        // key 固定为 32 位小写 hex，格式先拦截
        if (!preg_match('/^[a-f0-9]{32}$/', $key)) {
            error(['error' => '附件不存在', 'code' => 404]);
        }

        $attach = Attach::findByKey($key);
        if (!$attach->attachid) {
            error(['error' => '附件不存在', 'code' => 404]);
        }

        if (!AttachService::canRead($attach, $this->request->getUser())) {
            error(['error' => '无权访问该附件', 'code' => 403]);
        }

        $root = rtrim((string)realpath(PEPATH), DIRECTORY_SEPARATOR);
        $filePath = $root . DIRECTORY_SEPARATOR
            . str_replace(['/', '\\'], DIRECTORY_SEPARATOR, (string)$attach->attachpath);
        $realPath = realpath($filePath);

        // 路径必须落在 storage/attach 下且文件真实存在
        $attachRoot = $root . DIRECTORY_SEPARATOR . 'storage' . DIRECTORY_SEPARATOR . 'attach' . DIRECTORY_SEPARATOR;
        if ($realPath === false
            || !str_starts_with($realPath, $attachRoot)
            || !is_file($realPath)) {
            error(['error' => '附件文件已丢失', 'code' => 404]);
        }

        FileResponse::send(
            $realPath,
            AttachPolicy::outputMime((string)$attach->attachmime),
            (string)$attach->attachname,
            (string)$attach->attachext,
            $_SERVER['HTTP_RANGE'] ?? null
        );
    }
}
