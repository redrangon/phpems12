<?php

namespace PHPEMS\App\Core\Controller\App;

use PHPEMS\App\Core\Service\HomeService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@handle','Tpl'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index'
        ];
    }

    /**
     * 首页：资讯 / 考场 / 课程全部服务端直出，模板不依赖异步接口，
     * 便于搜索引擎抓取标题、摘要和详情链接。
     */
    public function Index(): array
    {
        return [
            'tpl' => 'Index',
            'data' => HomeService::getHomeData(),
        ];
    }
}
