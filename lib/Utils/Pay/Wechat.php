<?php

namespace PHPEMS\Lib\Utils\Pay;

use Exception;
use PHPEMS\App\Trade\Service\Model\TradeOrder;
use PHPEMS\Lib\Config\Pay\Pay;
use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Core\Request\RequestInterface;
use WeChatPay\Builder;
use WeChatPay\BuilderChainable;
use WeChatPay\Crypto\Rsa;
use WeChatPay\Crypto\AesGcm;
use WeChatPay\Formatter;
use WeChatPay\Exception\WeChatPayException;

class Wechat implements PayInterface
{
    private BuilderChainable $client;
    private string $appId;
    private string $mchId;
    private string $notifyUrl;
    private string $apiV3Key;
    private \OpenSSLAsymmetricKey $merchantPrivateKey;
    private \OpenSSLAsymmetricKey $platformPublicKey;
    /**
     * @param string $appId                公众号/小程序/APP 的 AppID
     * @param string $mchId                商户号
     * @param string $notifyUrl            异步通知地址
     * @param string $mchPrivateKeyPath    商户 API 私钥文件路径（apiclient_key.pem）
     * @param string $mchSerialNo          商户 API 证书序列号
     * @param string $platformCertPath     微信支付平台证书路径（wechatpay.pem）
     * @param string $platformCertSerial   平台证书序列号
     * @param string $apiV3Key             APIv3 密钥（32位字符串，用于解密回调通知）
     */
    public function __construct() {
        $setting = new Pay('wechat');
        $this->appId              = $setting->account['appId'];
        $this->mchId              = $setting->account['mchId'];
        $this->notifyUrl          = Site::getConfig('baseUri') . '/index.php/trade/app/wechat/notify';;
        $this->apiV3Key           = $setting->account['apiV3Key'];

        // 加载商户私钥
        $this->merchantPrivateKey = Rsa::from(
            'file://' . $setting->account['mchPrivateKeyPath'],
            Rsa::KEY_TYPE_PRIVATE
        );

        // 加载平台证书公钥（用于验证微信回调签名）
        $this->platformPublicKey = Rsa::from(
            'file://' . $setting->account['platformCertPath'],
            Rsa::KEY_TYPE_PUBLIC
        );

        // 构建 SDK 客户端
        $this->client = Builder::factory([
            'mchid'      => $this->mchId,
            'serial'     => $setting->account['mchSerialNo'],
            'privateKey' => $this->merchantPrivateKey,
            'certs'      => [
                $setting->account['platformCertSerial'] => $this->platformPublicKey,
            ],
        ]);
    }

    /**
     * APP 支付
     *
     * @param TradeOrder $order 订单对象
     * @return array APP 支付参数
     * @throws Exception 支付下单失败
     */
    public function app(TradeOrder $order): array
    {
        try {
            // 参数验证
            $this->validateOrder($order);

            $resp = $this->client
                ->chain('v3/pay/transactions/app')
                ->post([
                    'json' => $this->buildOrderParams($order),
                ]);

            $result   = json_decode($resp->getBody()->getContents(), true);
            $prepayId = $result['prepay_id'] ?? '';

            if (empty($prepayId)) {
                throw new Exception('微信支付下单失败：未获取到 prepay_id');
            }

            $timestamp = (string) time();
            $nonceStr  = bin2hex(random_bytes(16));

            $message = Formatter::joinedByLineFeed($this->appId,$timestamp, $nonceStr, $prepayId);
            $paySign = Rsa::sign($message, $this->merchantPrivateKey);

            return [
                'appid'     => $this->appId,
                'partnerid' => $this->mchId,
                'prepayid'  => $prepayId,
                'timestamp' => $timestamp,
                'noncestr'  => $nonceStr,
                'package'   => 'Sign=WXPay',
                'sign'      => $paySign,
            ];
        } catch (WeChatPayException $e) {
            throw new Exception('微信支付下单失败：' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    /**
     * JSAPI 支付（微信公众号/小程序支付）
     *
     * @param TradeOrder $order 订单对象
     * @param string $openId 用户 OpenID（公众号）或用户标识（小程序）
     * @return array JSAPI 支付参数
     * @throws Exception 支付下单失败
     */
    public function jsApi(TradeOrder $order, string $openId): array
    {
        try {
            $this->validateOrder($order);

            if (empty($openId)) {
                throw new \InvalidArgumentException('用户 OpenID 不能为空');
            }

            $resp = $this->client
                ->chain('v3/pay/transactions/jsapi')
                ->post([
                    'json' => array_merge($this->buildOrderParams($order), [
                        'payer' => [
                            'openid' => $openId,
                        ],
                    ]),
                ]);

            $result = json_decode($resp->getBody()->getContents(), true);
            $prepayId = $result['prepay_id'] ?? '';

            if (empty($prepayId)) {
                throw new Exception('微信支付下单失败：未获取到 prepay_id');
            }

            // 生成 JSAPI 调起支付的参数
            $timestamp = (string)time();
            $nonceStr = bin2hex(random_bytes(16));
            $package = 'prepay_id=' . $prepayId;

            // 构造签名串
            $signMessage = "{$this->appId}\n{$timestamp}\n{$nonceStr}\n{$package}\n";
            $paySign = Rsa::sign($signMessage, $this->merchantPrivateKey);

            return [
                'appId' => $this->appId,
                'timeStamp' => $timestamp,
                'nonceStr' => $nonceStr,
                'package' => $package,
                'signType' => 'RSA',
                'paySign' => $paySign,
            ];
        } catch (WeChatPayException $e) {
            throw new Exception('微信支付下单失败：' . $e->getMessage(), $e->getCode(), $e);
        }
    }

        /**
     * H5 支付（手机浏览器）
     *
     * @param TradeOrder $order 订单对象
     * @return array H5 支付跳转链接
     * @throws Exception 支付下单失败
     */
    public function mobile(TradeOrder $order): string
    {
        try {
            $this->validateOrder($order);
            $resp = $this->client
                ->chain('v3/pay/transactions/h5')
                ->post([
                    'json' => array_merge($this->buildOrderParams($order), [
                        'scene_info' => [
                            'h5_info' => [
                                'type' => 'Wap',
                            ],
                        ],
                    ]),
                ]);

            $result = json_decode($resp->getBody()->getContents(), true);
            $h5Url  = $result['h5_url'] ?? '';

            if (empty($h5Url)) {
                throw new Exception('微信支付下单失败：未获取到 h5_url');
            }

            return $h5Url;
        } catch (WeChatPayException $e) {
            throw new Exception('微信支付下单失败：' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    /**
     * Native 支付（PC 网站扫码支付）
     *
     * @param TradeOrder $order 订单对象
     * @return array Native 支付二维码链接
     * @throws Exception 支付下单失败
     */
    public function web(TradeOrder $order): string
    {
        try {
            $this->validateOrder($order);

            $resp = $this->client
                ->chain('v3/pay/transactions/native')
                ->post([
                    'json' => $this->buildOrderParams($order),
                ]);

            $result  = json_decode($resp->getBody()->getContents(), true);
            $codeUrl = $result['code_url'] ?? '';

            if (empty($codeUrl)) {
                throw new Exception('微信支付下单失败：未获取到 code_url');
            }

            return $codeUrl;
        } catch (WeChatPayException $e) {
            throw new Exception('微信支付下单失败：' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    /**
     * 查询订单状态
     *
     * @param string $outTradeNo 商户订单号
     * @return array 订单信息
     * @throws Exception 查询失败
     */
    public function query(string $outTradeNo): array
    {
        try {
            if (empty($outTradeNo)) {
                throw new \InvalidArgumentException('商户订单号不能为空');
            }

            $resp = $this->client
                ->chain('v3/pay/transactions/out-trade-no/' . $outTradeNo)
                ->get([
                    'query' => ['mchid' => $this->mchId],
                ]);

            return json_decode($resp->getBody()->getContents(), true);
        } catch (WeChatPayException $e) {
            throw new Exception('查询订单失败：' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    /**
     * 关闭订单
     *
     * @param string $outTradeNo 商户订单号
     * @return void
     * @throws Exception 关闭失败
     */
    public function close(string $outTradeNo): void
    {
        try {
            if (empty($outTradeNo)) {
                throw new \InvalidArgumentException('商户订单号不能为空');
            }

            $this->client
                ->chain('v3/pay/transactions/out-trade-no/' . $outTradeNo . '/close')
                ->post([
                    'json' => ['mchid' => $this->mchId],
                ]);
        } catch (WeChatPayException $e) {
            throw new Exception('关闭订单失败：' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    /**
     * 异步通知回调处理
     * 流程：验签 → 解密 → 执行业务回调
     *
     * @param callable $callback function(array $notifyData): void
     *                           $notifyData 包含：
     *                           - out_trade_no: 商户订单号
     *                           - transaction_id: 微信支付订单号
     *                           - trade_state: 交易状态
     *                           - total_amount: 订单总金额（分）
     *                           - payer_total: 用户支付金额（分）
     *                           - success_time: 支付完成时间
     * @return void
     */
    public function notifyCallback(callable $callback): void
    {
        // 获取请求头和原始 body
        $signature = $_SERVER['HTTP_WECHATPAY_SIGNATURE'] ?? '';
        $timestamp = $_SERVER['HTTP_WECHATPAY_TIMESTAMP'] ?? '';
        $nonce     = $_SERVER['HTTP_WECHATPAY_NONCE'] ?? '';
        $serial    = $_SERVER['HTTP_WECHATPAY_SERIAL'] ?? '';
        $body      = DI(RequestInterface::class)->inputCache;

        try {
            // 参数完整性校验
            if (empty($signature) || empty($timestamp) || empty($nonce) || empty($serial)) {
                throw new Exception('回调请求头缺失：签名信息不完整');
            }

            // 1. 检查时间戳偏移量（防止重放攻击）
            // 允许时间差在 300 秒（5分钟）之内
            $timeDiff = abs(Formatter::timestamp() - (int)$timestamp);
            if ($timeDiff > 300) {
                throw new Exception('回调通知时间戳偏移过大，可能为重放攻击，时间差：' . $timeDiff . '秒');
            }

            // 2. 验签：加载平台证书公钥，验证回调签名

            $message = Formatter::joinedByLineFeed($timestamp, $nonce, $body);
            $verified = Rsa::verify($message, $signature, $this->platformPublicKey);

            if (!$verified) {
                throw new Exception('回调验签失败：签名不匹配');
            }

            // 3. 解密：用 APIv3 密钥解密 body 中的 resource
            $bodyArray = json_decode($body, true);
            $resource = $bodyArray['resource'] ?? [];

            if (empty($resource['ciphertext']) || empty($resource['nonce'])) {
                throw new Exception('回调数据格式错误：缺少加密资源');
            }

            // 使用 AesGcm 解密
            $plaintext = AesGcm::decrypt(
                $resource['ciphertext'],      // Base64 编码的密文
                $this->apiV3Key,               // APIv3 密钥
                $resource['nonce'],            // 随机串
                $resource['associated_data'] ?? '' // 附加数据
            );

            $result = json_decode($plaintext, true);

            // 验证必要字段是否存在
            if (!isset($result['out_trade_no']) || !isset($result['transaction_id'])) {
                throw new Exception('回调数据不完整：缺少必要字段');
            }

            // 4. 提取关键信息，传给业务回调
            $notifyData = [
                'out_trade_no'   => $result['out_trade_no'],
                'transaction_id' => $result['transaction_id'],
                'trade_state'    => $result['trade_state'] ?? '',
                'total_amount'   => $result['amount']['total'] ?? 0,
                'payer_total'    => $result['amount']['payer_total'] ?? 0,
                'success_time'   => $result['success_time'] ?? '',
            ];

            // 执行业务回调
            $callback($notifyData);

            // 5. 返回成功应答
            http_response_code(200);
            echo json_encode([
                'code'    => 'SUCCESS',
                'message' => '成功',
            ]);
        } catch (Exception $e) {
            // 记录错误日志（可根据实际情况使用日志组件）
            // error_log('微信支付回调处理失败：' . $e->getMessage());

            http_response_code(500);
            echo json_encode([
                'code'    => 'FAIL',
                'message' => $e->getMessage(),
            ]);
        }
    }

    /**
     * 验证订单参数
     *
     * @param TradeOrder $order 订单对象
     * @throws \InvalidArgumentException 参数验证失败
     */
    private function validateOrder(TradeOrder $order): void
    {
        // 验证金额（微信支付要求金额大于 0，单位：分）
        if (!isset($order->orderPrice) || $order->orderPrice <= 0) {
            throw new \InvalidArgumentException('订单金额必须大于 0（单位：分）');
        }

        // 验证商户订单号
        if (empty($order->orderSn)) {
            throw new \InvalidArgumentException('商户订单号不能为空');
        }

        // 验证商品描述（微信限制 1-127 字符）
        if (!empty($order->orderTitle) && mb_strlen($order->orderTitle, 'UTF-8') > 127) {
            throw new \InvalidArgumentException('商品描述不能超过 127 个字符');
        }
    }

    /**
     * 构建统一下单请求参数（公共部分）
     *
     * @param TradeOrder $order 订单对象
     * @return array 下单参数
     */
    private function buildOrderParams(TradeOrder $order): array
    {
        // 确保商品描述不为空
        $description = !empty($order->subject) ? $order->subject : '商品';

        return [
            'appid'        => $this->appId,
            'mchid'        => $this->mchId,
            'description'  => $description,
            'out_trade_no' => $order->orderSn,
            'notify_url'   => $this->notifyUrl,
            'amount'       => [
                'total'    => (int) $order->orderPrice * 100, // 单位：分
                'currency' => 'CNY',
            ],
        ];
    }
}