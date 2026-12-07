<?php

namespace PHPEMS\App\Core\Controller\App;

use PHPEMS\App\Core\Service\HomeService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Index extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Tpl'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        $flows = [
            'index' => ['Auth@handle','Tpl'],
        ];
        return $flows[$action]??self::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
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
