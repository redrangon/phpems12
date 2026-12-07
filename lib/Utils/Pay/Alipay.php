<?php

namespace PHPEMS\Lib\Utils\Pay;


use Alipay\EasySDK\Kernel\Config;
use Alipay\EasySDK\Kernel\Factory;
use Exception;
use GuzzleHttp\Psr7\Response;
use PHPEMS\App\Trade\Service\Model\TradeOrder;
use PHPEMS\Lib\Config\Pay\Pay;
use PHPEMS\Lib\Config\Site\Site;
use Throwable;

class Alipay implements PayInterface
{
    protected array $config = [];

    public function __construct()
    {
        $setting = new Pay();
        $config = new Config();
        $config->protocol = 'https';
        $config->gatewayHost = $setting->account['mode'] === 'SANDBOX'?'openapi-sandbox.dl.alipaydev.com':'openapi.alipay.com';
        $config->signType = 'RSA2';
        $config->appId = $setting->account['appId'];
        $config->merchantPrivateKey = $setting->account['merchantPrivateKey'];
        // 公钥模式（二选一）
        $config->alipayPublicKey = $setting->account['alipayPublicKey'];
        // 证书模式（二选一，推荐）
        // $config->merchantCertPath = $setting->account['merchantCertPath'];
        // $config->alipayCertPath = $setting->account['alipayCertPath'];
        // $config->alipayRootCertPath = $setting->account['alipayRootCertPath'];
        $config->notifyUrl = Site::getConfig('baseUri') . '/index.php/trade/app/alipay/notify';

        Factory::setOptions($config);
    }

    public function app(TradeOrder $order): string
    {
        return Factory::payment()->app()
            ->pay($order->orderTitle,$order->orderSn,$order->orderPrice)
            ->body;
    }

    public function mobile(TradeOrder $order) : string
    {
        return Factory::payment()->wap()
            ->pay($order->orderTitle,$order->orderSn,$order->orderPrice,Site::getConfig('baseUri') . '/index.php/trade/app/alipay',Site::getConfig('baseUri') . '/index.php/trade/app/alipay')
            ->body;
    }

    public function web(TradeOrder $order) : string
    {
        return Factory::payment()->page()
            ->pay($order->orderTitle,$order->orderSn,$order->orderPrice,Site::getConfig('baseUri') . '/index.php/trade/app/alipay')
            ->body;
    }

    public function callBack():bool
    {
        $notifyData  = $_POST;
        $verified = Factory::payment()->common()->verifyNotify($notifyData);
        return (bool) $verified;
    }

    /**
     * @throws Exception
     */
    public function notifyCallback(callable $callback):bool
    {
        try{
            $result = $this->callBack();
            if($result)
            {
                $data = $_POST;
                if($data['trade_status'] == 'TRADE_FINISHED' || $data['trade_status'] == 'TRADE_SUCCESS'){
                    $callback($data['out_trade_no'],'alipay');
                }
                return true;
            }
            else throw new Exception('验签失败');

        } catch (Throwable $e) {
            throw new Exception($e->getMessage());
        }
    }
}