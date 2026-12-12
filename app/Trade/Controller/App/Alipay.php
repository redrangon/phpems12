<?php

namespace PHPEMS\App\Trade\Controller\App;

use Exception;
use Throwable;
use PHPEMS\App\Trade\Service\TradeService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;
use PHPEMS\Lib\Utils\PayProvider;

class Alipay extends Controller implements ControllerInterface
{
    static protected array $publicFlows = [];

    static public function getRoutes(): array
    {
        return [
            'index' => 'Index',
            'notify' => 'Notify',
        ];
    }

    /**
     * 支付宝异步通知。
     * 支付宝要求返回纯文本 success；只有验签和履约都成功才返回 success。
     */
    public function Notify(): void
    {
        try {
            $pay = new PayProvider('alipay');
            $pay->notifyCallback(function (string $orderSn, string $payType, array $notify): void {
                if (!TradeService::finishOrder($orderSn, $payType, $notify)) {
                    throw new Exception('订单履约失败');
                }
            });
            echo 'success';
        } catch (Throwable $e) {
            echo 'fail';
        }
        exit;
    }

    /**
     * 支付宝同步返回页，仅负责把用户送回订单中心。
     */
    public function Index(): void
    {
        (new PayProvider('alipay'))->Index();
    }
}
