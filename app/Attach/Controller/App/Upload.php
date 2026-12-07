<?php

namespace PHPEMS\App\Attach\Controller\App;

use Exception;
use PHPEMS\App\Attach\Service\AttachService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Upload extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user','Json'];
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

    /**
     * 附件上传
     * 参数：file（必填）、scope（public|private，默认 public）、refType、refId（可选，业务关联）
     */
    public function Index():array
    {
        $file = $this->request->getFile('file');
        if (!$file) {
            // 超过 post_max_size 时 PHP 会清空 $_FILES，此时应提示真实原因
            if ((int)($_SERVER['CONTENT_LENGTH'] ?? 0) > 0) {
                error([
                    'error' => '文件超出服务器上传上限（upload_max_filesize='
                        . ini_get('upload_max_filesize') . '，post_max_size='
                        . ini_get('post_max_size') . '）',
                    'code' => 400,
                ]);
            }
            error(['error' => '请选择要上传的文件', 'code' => 400]);
        }

        $scope = (string)($this->request->get('scope') ?? 'public');
        $refType = (string)($this->request->get('refType') ?? '');
        $refId = (string)($this->request->get('refId') ?? '');
        $user = $this->request->getUser();

        try {
            $result = AttachService::upload($file, $scope, (string)$user->userpassport, $refType, $refId);
            return [
                // 兼容旧前端：public 场景依旧直接拿 path 拼地址
                'path' => $result['path'],
                'key' => $result['key'],
                'scope' => $result['scope'],
                'url' => $result['url'],
                'name' => $result['name'],
                'size' => $result['size'],
                'mime' => $result['mime'],
            ];
        } catch (Exception $e) {
            $code = (int)$e->getCode();
            error(['error' => $e->getMessage(), 'code' => $code >= 400 ? $code : 400]);
        }
    }
}
