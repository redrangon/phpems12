<?php

namespace PHPEMS\App\Trade\Service;

use Throwable;
use PHPEMS\App\Trade\Service\Model\TradeOrder;
use PHPEMS\App\User\Service\Model\UserMoney;

class TradeService
{
    /**
     * 订单履约。
     *
     * 目前只有充值积分业务：只给 itemtype=recharge 的订单加积分；
     * 其他订单类型保留履约分支占位，暂不发货、不加积分。
     *
     * @param string $orderSn 商户订单号
     * @param string $payType alipay/wechat/offLine
     * @param array $notify 渠道回调数据，paid_amount 统一为分
     */
    static public function finishOrder(string $orderSn, string $payType = 'offLine', array $notify = []): bool
    {
        $orderSn = trim($orderSn);
        if ($orderSn === '') return false;

        $payType = match ($payType) {
            'alipay' => 'alipay',
            'wechat', 'wechatpay' => 'wechat',
            default => 'offLine',
        };

        $db = TradeOrder::getDB();
        try {
            $db->beginTransaction();
        } catch (Throwable $e) {
            return false;
        }

        try {
            $row = TradeOrder::getQuery()
                ->where('ordersn', $orderSn)
                ->lockForUpdate()
                ->first();
            if (!$row) {
                $db->rollBack();
                return false;
            }

            $order = new TradeOrder($row);

            // 已支付订单的重复回调按成功处理，防止渠道重复通知导致反复重试。
            if ((int)$order->orderStatus === 2) {
                $db->commit();
                return true;
            }

            // 只有待支付订单可以履约；已取消/待处理订单拒绝。
            if ((int)$order->orderStatus !== 1) {
                $db->rollBack();
                return false;
            }

            // 校验渠道实付金额，防止回调金额与订单金额不一致。
            if (isset($notify['paid_amount'])) {
                $expected = (int)round((float)$order->orderPrice * 100);
                if ((int)$notify['paid_amount'] !== $expected) {
                    $db->rollBack();
                    return false;
                }
            }

            $items = json_decode((string)$order->orderItems, true);
            if (is_array($items) && ($items['itemtype'] ?? '') === 'recharge') {
                $passport = (string)$order->orderPassport;
                if ($passport === '') {
                    $db->rollBack();
                    return false;
                }

                $rate = max(1, (int)($items['items']['rate'] ?? 10));
                $points = (int)round((float)$order->orderPrice * $rate);
                if ($points > 0) {
                    $money = UserMoney::getQuery()
                        ->where('umpassport', $passport)
                        ->lockForUpdate()
                        ->first();
                    if ($money) {
                        UserMoney::getQuery()
                            ->where('umpassport', $passport)
                            ->update([
                                'umamount' => function () use ($points) {
                                    return 'umamount + ' . $points;
                                },
                            ]);
                    } else {
                        UserMoney::getQuery()->insert([
                            'umpassport' => $passport,
                            'umamount' => $points,
                        ]);
                    }
                }
            }
            // 其他订单类型：本轮暂不处理，留出履约分支占位。

            $order->orderStatus = 2;
            $order->orderPayType = $payType;
            $order->orderPayTime = TIME;
            $order->orderFinishTime = TIME;
            if (!$order->save()) {
                $db->rollBack();
                return false;
            }

            $db->commit();
            return true;
        } catch (Throwable $e) {
            try {
                $db->rollBack();
            } catch (Throwable $rollbackError) {
            }
            return false;
        }
    }
}
