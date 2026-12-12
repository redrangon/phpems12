<?php

namespace PHPEMS\Lib\Utils\Pay;

use Alipay\EasySDK\Kernel\Config;
use Alipay\EasySDK\Kernel\Factory;
use Exception;
use PHPEMS\App\Trade\Service\Model\TradeOrder;
use PHPEMS\Lib\Config\Pay\Pay;
use PHPEMS\Lib\Config\Site\Site;
use Throwable;

class Alipay implements PayInterface
{
    protected array $account = [];
    protected bool $enabled = false;

    public function __construct(string $configName = 'default')
    {
        $setting = new Pay($configName);
        $this->account = is_array($setting->account) ? $setting->account : [];
        $this->enabled = (bool)($setting->enable ?? false)
            && !empty($this->account['appId'])
            && !empty($this->account['merchantPrivateKey'])
            && !empty($this->account['alipayPublicKey']);

        $config = new Config();
        $config->protocol = 'https';
        $config->gatewayHost = ($this->account['mode'] ?? 'NORMAL') === 'SANDBOX'
            ? 'openapi-sandbox.dl.alipaydev.com'
            : 'openapi.alipay.com';
        $config->signType = 'RSA2';
        $config->appId = $this->account['appId'] ?? '';
        $config->merchantPrivateKey = $this->account['merchantPrivateKey'] ?? '';
        $config->alipayPublicKey = $this->account['alipayPublicKey'] ?? '';
        $config->notifyUrl = $this->notifyUrl();

        Factory::setOptions($config);
    }

    public function enabled(): bool
    {
        return $this->enabled;
    }

    public function app(TradeOrder $order): string
    {
        $this->ensureReady();
        return Factory::payment()->app()
            ->pay($order->orderTitle, $order->orderSn, $order->orderPrice)
            ->body;
    }

    public function mobile(TradeOrder $order): string
    {
        $this->ensureReady();
        return Factory::payment()->wap()
            ->pay(
                $order->orderTitle,
                $order->orderSn,
                $order->orderPrice,
                $this->returnUrl(),
                $this->returnUrl()
            )
            ->body;
    }

    public function web(TradeOrder $order): string
    {
        $this->ensureReady();
        return Factory::payment()->page()
            ->pay($order->orderTitle, $order->orderSn, $order->orderPrice, $this->returnUrl())
            ->body;
    }

    public function callBack(): bool
    {
        $notifyData = $_POST;
        if (empty($notifyData)) return false;
        return (bool)Factory::payment()->common()->verifyNotify($notifyData);
    }

    /**
     * @throws Exception
     */
    public function notifyCallback(callable $callback): bool
    {
        try {
            if (!$this->enabled) {
                throw new Exception('支付宝支付未配置或未启用');
            }

            if (!$this->callBack()) {
                throw new Exception('支付宝验签失败');
            }

            $data = $_POST;
            if ((string)($data['app_id'] ?? '') !== (string)($this->account['appId'] ?? '')) {
                throw new Exception('支付宝回调应用 ID 不匹配');
            }
            $tradeStatus = (string)($data['trade_status'] ?? '');
            if (!in_array($tradeStatus, ['TRADE_FINISHED', 'TRADE_SUCCESS'], true)) {
                throw new Exception('支付宝交易未成功');
            }

            $orderSn = (string)($data['out_trade_no'] ?? '');
            if ($orderSn === '') {
                throw new Exception('支付宝回调缺少订单号');
            }

            $notify = [
                'trade_no' => (string)($data['trade_no'] ?? ''),
                'trade_status' => $tradeStatus,
            ];
            if (isset($data['total_amount']) && $data['total_amount'] !== '') {
                $notify['paid_amount'] = (int)round((float)$data['total_amount'] * 100);
            }

            $callback($orderSn, 'alipay', $notify);
            return true;
        } catch (Throwable $e) {
            throw new Exception($e->getMessage(), (int)$e->getCode(), $e);
        }
    }

    /**
     * 支付宝同步返回页。支付结果以异步通知为准，这里只负责把用户送回订单中心。
     */
    public function Index(): void
    {
        $orderSn = (string)($_GET['out_trade_no'] ?? '');
        $target = Site::getConfig('baseUri') . '/index.php/user/app/index';
        if ($orderSn !== '') {
            $target .= '?orderSn=' . urlencode($orderSn);
        }
        header('Location: ' . $target);
        exit;
    }

    private function ensureReady(): void
    {
        if (!$this->enabled) {
            throw new Exception('支付宝支付未配置或未启用');
        }
    }

    private function notifyUrl(): string
    {
        return Site::getConfig('baseUri') . '/index.php/trade/app/alipay/notify';
    }

    private function returnUrl(): string
    {
        return Site::getConfig('baseUri') . '/index.php/trade/app/alipay/index';
    }
}
