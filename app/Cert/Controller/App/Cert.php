<?php

namespace PHPEMS\App\Cert\Controller\App;

use PHPEMS\App\Cert\Service\CertService;
use PHPEMS\App\Cert\Service\Model\CertMember;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;
use PHPEMS\Lib\Utils\FileResponse;

class Cert extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user', 'Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'image' => 'CertImage',
        ];
    }

    static public function withOutFlows($action = 'index'):array
    {
        // 图片接口直接输出二进制，必须登录，不经过 Json 包装。
        $outFlows = [
            'image' => ['Json'],
        ];
        return $outFlows[$action]??[];
    }

    /**
     * 输出本人证书图片。
     *
     * 参数：cemId 证书记录 ID；download=1 时以附件下载，否则内联预览。
     */
    public function CertImage(): void
    {
        $cemId = (int)($this->request->cemId ?? 0);
        if ($cemId <= 0) {
            error(['error' => '证书不存在', 'code' => 404]);
        }

        $certMember = CertMember::find($cemId);
        if (!$certMember->cemid || !(int)$certMember->cemstatus) {
            error(['error' => '证书不存在', 'code' => 404]);
        }

        $user = $this->request->getUser();
        if (!$user || (string)$certMember->cempassport === '' || strcasecmp(
            (string)$user->userpassport,
            (string)$certMember->cempassport
        ) !== 0) {
            error(['error' => '无权查看该证书', 'code' => 403]);
        }

        if ((int)$certMember->cemexpirytime > 0 && (int)$certMember->cemexpirytime < TIME) {
            error(['error' => '证书已过期', 'code' => 404]);
        }

        $path = CertService::buildCertificate($certMember);
        $download = (bool)($this->request->download ?? false);

        FileResponse::send(
            $path,
            'image/png',
            CertService::downloadName($certMember),
            'png',
            $_SERVER['HTTP_RANGE'] ?? null,
            $download ? 'attachment' : 'inline'
        );
    }

    /**
     * 获取数据列表
     */
    public function Data(): array
    {
        $query = CertService::getCertQueryWithMember()->orderBy('cemid', 'DESC');
        $user = $this->request->getUser();
        $query->where('cempassport', $user->userpassport)->where('cemstatus', 1);
        $page = $this->request->page ?? 1;
        $limit = $this->request->limit ?? 20;
        $search = $this->request->search;
        if($search) {
            if($search['cemceid']??false) {
                $query->where('cemceid', $search['cemceid']);
            }
            if($search['cemsn']??false) {
                $query->where('cemsn', 'like', '%'.$search['cemsn'].'%');
            }
        }
        $data = $query->paginate($page, $limit);
        if($data['total'] > 0) {
            array_walk($data['data'], function (&$item) {
                $item['cemtime'] = $item['cemtime'] > 0 ? date('Y-m-d H:i:s', $item['cemtime']) : '';
                $item['cemexpirytime'] = $item['cemexpirytime'] > 0 ? date('Y-m-d', $item['cemexpirytime']) : '';
            });
        }

        return $data;
    }

    public function Index(): array
    {
        $cemId = $this->request->cemId??null;
        if($cemId) {
            $data = CertMember::find($cemId)->getRaw();
            if($data) {
                $user = $this->request->getUser();
                if((string)($data['cempassport'] ?? '') !== (string)($user?->userpassport ?? '')) {
                    error(['error' => '无权查看该证书', 'code' => 403]);
                }
                $data['cemtime'] = $data['cemtime'] > 0 ? date('Y-m-d H:i:s', $data['cemtime']) : '';
                $data['cemexpirytime'] = $data['cemexpirytime'] > 0 ? date('Y-m-d H:i:s', $data['cemexpirytime']) : '';
            }
            return $data ?? [];
        }
        return [];
    }
}
