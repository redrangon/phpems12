<?php

namespace PHPEMS\Lib\Utils;

use PHPEMS\Lib\Config\Pay\Pay;
use PHPEMS\Lib\Utils\Pay\Alipay;
use PHPEMS\Lib\Utils\Pay\PayInterface;
use PHPEMS\Lib\Utils\Pay\Wechat;

class PayProvider
{
    public PayInterface $pay;

    public function __construct(string $payType, string $configName = 'default')
    {
        $this->pay = match (strtolower($payType)) {
            'wechatpay', 'wechat' => new Wechat($configName === 'default' ? 'wechat' : $configName),
            'alipay' => new Alipay($configName),
            default => (function () use ($payType) {
                error(['error' => '不支持的支付方式：' . $payType]);
            })(),
        };
    }

    public function __call(string $name, array $arguments)
    {
        if (method_exists($this->pay, $name)) {
            return $this->pay->$name(...$arguments);
        }
        error(['error' => '错误的支付方法：' . $name]);
    }

    /**
     * 只读取配置，不实例化 SDK，用于前端展示和入口前置校验。
     */
    public static function isEnabled(string $payType): bool
    {
        $payType = strtolower($payType);
        if ($payType === 'wechat' || $payType === 'wechatpay') {
            return (bool)(new Pay('wechat'))->enable && self::wechatConfigured();
        }
        if ($payType === 'alipay') {
            return (bool)(new Pay('default'))->enable;
        }
        return false;
    }

    private static function wechatConfigured(): bool
    {
        $account = (new Pay('wechat'))->account;
        if (!is_array($account)) return false;
        foreach (['appId', 'mchId', 'mchSerialNo', 'apiV3Key', 'platformCertSerial'] as $key) {
            if (empty($account[$key])) return false;
        }
        foreach (['mchPrivateKeyPath', 'platformCertPath'] as $key) {
            if (empty($account[$key]) || !is_file($account[$key])) return false;
        }
        return true;
    }
}
