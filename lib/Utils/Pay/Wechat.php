<?php

namespace PHPEMS\Lib\Utils\Pay;

use Exception;
use Throwable;
use PHPEMS\App\Trade\Service\Model\TradeOrder;
use PHPEMS\Lib\Config\Pay\Pay;
use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Core\Request\RequestInterface;
use WeChatPay\Builder;
use WeChatPay\BuilderChainable;
use WeChatPay\Crypto\AesGcm;
use WeChatPay\Crypto\Rsa;
use WeChatPay\Formatter;
use WeChatPay\Exception\WeChatPayException;

class Wechat implements PayInterface
{
    private array $account = [];
    private bool $enabled = false;
    private string $appId = '';
    private string $mchId = '';
    private string $mchSerialNo = '';
    private string $platformCertSerial = '';
    private string $apiV3Key = '';
    private string $notifyUrl = '';
    private ?BuilderChainable $client = null;
    private ?\OpenSSLAsymmetricKey $merchantPrivateKey = null;
    private ?\OpenSSLAsymmetricKey $platformPublicKey = null;

    public function __construct(string $configName = 'wechat')
    {
        $setting = new Pay($configName);
        $this->account = is_array($setting->account) ? $setting->account : [];
        $this->enabled = (bool)($setting->enable ?? false) && $this->configured();

        $this->appId = (string)($this->account['appId'] ?? '');
        $this->mchId = (string)($this->account['mchId'] ?? '');
        $this->mchSerialNo = (string)($this->account['mchSerialNo'] ?? '');
        $this->platformCertSerial = (string)($this->account['platformCertSerial'] ?? '');
        $this->apiV3Key = (string)($this->account['apiV3Key'] ?? '');
        $this->notifyUrl = Site::getConfig('baseUri') . '/index.php/trade/app/wechat/notify';
    }

    public function enabled(): bool
    {
        return $this->enabled;
    }

    public function app(TradeOrder $order): array
    {
        try {
            $this->validateOrder($order);
            $resp = $this->client()->chain('v3/pay/transactions/app')->post([
                'json' => $this->buildOrderParams($order),
            ]);

            $result = json_decode($resp->getBody()->getContents(), true);
            $prepayId = (string)($result['prepay_id'] ?? '');
            if ($prepayId === '') {
                throw new Exception('微信支付下单失败：未获取到 prepay_id');
            }

            $timestamp = (string)time();
            $nonceStr = bin2hex(random_bytes(16));
            $message = Formatter::joinedByLineFeed($this->appId, $timestamp, $nonceStr, $prepayId);

            return [
                'appid' => $this->appId,
                'partnerid' => $this->mchId,
                'prepayid' => $prepayId,
                'timestamp' => $timestamp,
                'noncestr' => $nonceStr,
                'package' => 'Sign=WXPay',
                'sign' => Rsa::sign($message, $this->merchantPrivateKey),
            ];
        } catch (Throwable $e) {
            throw new Exception('微信支付下单失败：' . $e->getMessage(), (int)$e->getCode(), $e);
        }
    }

    /**
     * JSAPI 保留给公众号/小程序，本轮不开放。
     */
    public function jsApi(TradeOrder $order, string $openId): array
    {
        throw new Exception('微信 JSAPI 支付本轮未启用');
    }

    public function mobile(TradeOrder $order): string
    {
        try {
            $this->validateOrder($order);
            $resp = $this->client()->chain('v3/pay/transactions/h5')->post([
                'json' => array_merge($this->buildOrderParams($order), [
                    'scene_info' => [
                        'h5_info' => ['type' => 'Wap'],
                    ],
                ]),
            ]);

            $result = json_decode($resp->getBody()->getContents(), true);
            $h5Url = (string)($result['h5_url'] ?? '');
            if ($h5Url === '') {
                throw new Exception('微信支付下单失败：未获取到 h5_url');
            }
            return $h5Url;
        } catch (Throwable $e) {
            throw new Exception('微信支付下单失败：' . $e->getMessage(), (int)$e->getCode(), $e);
        }
    }

    public function web(TradeOrder $order): string
    {
        try {
            $this->validateOrder($order);
            $resp = $this->client()->chain('v3/pay/transactions/native')->post([
                'json' => $this->buildOrderParams($order),
            ]);

            $result = json_decode($resp->getBody()->getContents(), true);
            $codeUrl = (string)($result['code_url'] ?? '');
            if ($codeUrl === '') {
                throw new Exception('微信支付下单失败：未获取到 code_url');
            }
            return $codeUrl;
        } catch (Throwable $e) {
            throw new Exception('微信支付下单失败：' . $e->getMessage(), (int)$e->getCode(), $e);
        }
    }

    public function query(string $outTradeNo): array
    {
        try {
            $resp = $this->client()
                ->chain('v3/pay/transactions/out-trade-no/' . rawurlencode($outTradeNo))
                ->get(['query' => ['mchid' => $this->mchId]]);
            return json_decode($resp->getBody()->getContents(), true) ?: [];
        } catch (WeChatPayException $e) {
            throw new Exception('查询订单失败：' . $e->getMessage(), (int)$e->getCode(), $e);
        }
    }

    public function close(string $outTradeNo): void
    {
        try {
            $this->client()
                ->chain('v3/pay/transactions/out-trade-no/' . rawurlencode($outTradeNo) . '/close')
                ->post(['json' => ['mchid' => $this->mchId]]);
        } catch (WeChatPayException $e) {
            throw new Exception('关闭订单失败：' . $e->getMessage(), (int)$e->getCode(), $e);
        }
    }

    /**
     * 微信支付异步通知：验签 -> 校验平台证书序列号 -> 解密 -> 业务回调。
     */
    public function notifyCallback(callable $callback): bool
    {
        try {
            $this->ensureReady();

            $signature = (string)($_SERVER['HTTP_WECHATPAY_SIGNATURE'] ?? '');
            $timestamp = (string)($_SERVER['HTTP_WECHATPAY_TIMESTAMP'] ?? '');
            $nonce = (string)($_SERVER['HTTP_WECHATPAY_NONCE'] ?? '');
            $serial = (string)($_SERVER['HTTP_WECHATPAY_SERIAL'] ?? '');
            $body = DI(RequestInterface::class)->getRawInput();

            if ($signature === '' || $timestamp === '' || $nonce === '' || $serial === '') {
                throw new Exception('微信回调缺少签名请求头');
            }
            if (abs(time() - (int)$timestamp) > 300) {
                throw new Exception('微信回调时间戳超出允许范围');
            }
            if (!hash_equals($this->platformCertSerial, $serial)) {
                throw new Exception('微信回调平台证书序列号不匹配');
            }

            $message = Formatter::joinedByLineFeed($timestamp, $nonce, $body);
            if (!Rsa::verify($message, $signature, $this->platformPublicKey)) {
                throw new Exception('微信回调验签失败');
            }

            $bodyArray = json_decode($body, true);
            if (!is_array($bodyArray)) {
                throw new Exception('微信回调报文格式错误');
            }
            if (($bodyArray['event_type'] ?? '') !== 'TRANSACTION.SUCCESS') {
                throw new Exception('微信回调事件不是支付成功');
            }

            $resource = $bodyArray['resource'] ?? [];
            if (empty($resource['ciphertext']) || empty($resource['nonce'])) {
                throw new Exception('微信回调缺少加密资源');
            }

            $plaintext = AesGcm::decrypt(
                (string)$resource['ciphertext'],
                $this->apiV3Key,
                (string)$resource['nonce'],
                (string)($resource['associated_data'] ?? '')
            );
            $result = json_decode($plaintext, true);
            if (!is_array($result) || empty($result['out_trade_no']) || empty($result['transaction_id'])) {
                throw new Exception('微信回调数据不完整');
            }
            if (($result['trade_state'] ?? '') !== 'SUCCESS') {
                throw new Exception('微信交易状态不是 SUCCESS');
            }

            $callback((string)$result['out_trade_no'], 'wechat', [
                'trade_no' => (string)$result['transaction_id'],
                'trade_state' => (string)$result['trade_state'],
                'paid_amount' => (int)($result['amount']['total'] ?? 0),
                'success_time' => (string)($result['success_time'] ?? ''),
            ]);
            return true;
        } catch (Throwable $e) {
            throw new Exception($e->getMessage(), (int)$e->getCode(), $e);
        }
    }

    private function client(): BuilderChainable
    {
        if ($this->client !== null) return $this->client;
        $this->ensureReady();

        $this->merchantPrivateKey = Rsa::from(
            'file://' . $this->account['mchPrivateKeyPath'],
            Rsa::KEY_TYPE_PRIVATE
        );
        $this->platformPublicKey = Rsa::from(
            'file://' . $this->account['platformCertPath'],
            Rsa::KEY_TYPE_PUBLIC
        );

        $this->client = Builder::factory([
            'mchid' => $this->mchId,
            'serial' => $this->mchSerialNo,
            'privateKey' => $this->merchantPrivateKey,
            'certs' => [
                $this->platformCertSerial => $this->platformPublicKey,
            ],
        ]);
        return $this->client;
    }

    private function ensureReady(): void
    {
        if (!$this->enabled) {
            throw new Exception('微信支付未配置或未启用');
        }
    }

    private function configured(): bool
    {
        foreach (['appId', 'mchId', 'mchSerialNo', 'apiV3Key', 'platformCertSerial'] as $key) {
            if (empty($this->account[$key])) return false;
        }
        foreach (['mchPrivateKeyPath', 'platformCertPath'] as $key) {
            if (empty($this->account[$key]) || !is_file($this->account[$key])) return false;
        }
        return true;
    }

    private function validateOrder(TradeOrder $order): void
    {
        if ((string)$order->orderSn === '') {
            throw new \InvalidArgumentException('商户订单号不能为空');
        }
        if (!is_numeric($order->orderPrice) || (float)$order->orderPrice <= 0) {
            throw new \InvalidArgumentException('订单金额必须大于 0');
        }
        if (mb_strlen((string)$order->orderTitle, 'UTF-8') > 127) {
            throw new \InvalidArgumentException('商品描述不能超过 127 个字符');
        }
    }

    private function buildOrderParams(TradeOrder $order): array
    {
        $description = mb_substr((string)($order->orderTitle ?: '商品'), 0, 127, 'UTF-8');
        return [
            'appid' => $this->appId,
            'mchid' => $this->mchId,
            'description' => $description,
            'out_trade_no' => (string)$order->orderSn,
            'notify_url' => $this->notifyUrl,
            'amount' => [
                'total' => (int)round((float)$order->orderPrice * 100),
                'currency' => 'CNY',
            ],
        ];
    }
}
