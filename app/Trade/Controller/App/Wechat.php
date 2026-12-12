<?php

namespace PHPEMS\App\Trade\Controller\App;

use Exception;
use Throwable;
use PHPEMS\App\Trade\Service\TradeService;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;
use PHPEMS\Lib\Utils\PayProvider;

class Wechat extends Controller implements ControllerInterface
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
     * 微信支付异步通知。
     * 微信要求返回 200 + {"code":"SUCCESS"}。
     */
    public function Notify(): void
    {
        header('Content-Type: application/json; charset=utf-8');
        try {
            $pay = new PayProvider('wechatpay');
            $pay->notifyCallback(function (string $orderSn, string $payType, array $notify): void {
                if (!TradeService::finishOrder($orderSn, $payType, $notify)) {
                    throw new Exception('订单履约失败');
                }
            });

            http_response_code(200);
            echo json_encode(['code' => 'SUCCESS', 'message' => '成功'], JSON_UNESCAPED_UNICODE);
        } catch (Throwable $e) {
            http_response_code(500);
            echo json_encode(['code' => 'FAIL', 'message' => '处理失败'], JSON_UNESCAPED_UNICODE);
        }
        exit;
    }

    public function Index(): array
    {
        return [
            'enabled' => PayProvider::isEnabled('wechatpay'),
            'message' => PayProvider::isEnabled('wechatpay') ? '微信支付已启用' : '微信支付未配置或未启用',
        ];
    }
}
