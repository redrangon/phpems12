<?php

namespace PHPEMS\App\Trade\Controller\Master;

use PHPEMS\App\Trade\Service\TradeService;
use PHPEMS\App\Trade\Service\Model\TradeOrder;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

use PHPEMS\Lib\Utils\PayProvider;

class Order extends Controller implements ControllerInterface
{
    
    static protected array $publicFlows = ['Auth@admin','Json'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'cancel' => 'Cancel',
            'delete' => 'Delete',
            'pay' => 'Pay',
            'item' => 'Item'
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        if ($action === 'index') {
            return array_merge(static::$publicFlows, ['Tpl']);
        }
        return static::$publicFlows;
    }

    static public function withOutFlows($action = 'index'):array
    {
        $outFlows = [
            'index' => ['Json']
        ];
        return $outFlows[$action]??[];
    }


    public function Pay(): array
    {
        $ids = $this->request->ids ?? null;
        if (empty($ids)) {
            error(['error' => '未选择要支付的记录']);
        }
        $done = 0;
        foreach ($ids as $id) {
            $order = TradeOrder::findByOrderSn((string)$id);
            if (!$order->orderSn || (int)$order->orderStatus !== 1) {
                continue;
            }
            if (!TradeService::finishOrder((string)$order->orderSn, 'offLine')) {
                error(['error' => '订单 ' . $order->orderSn . ' 履约失败']);
            }
            $done++;
        }
        return ['msg' => '设置成功，共处理 ' . $done . ' 笔订单'];
    }

    public function Cancel():array
    {
        $ids = $this->request->ids??null;
        if (empty($ids)) {
            error(['error' => '未选择要取消的记录']);
        }
        foreach ($ids as $id) {
            $order = TradeOrder::findByOrderSn($id);
            if ($order->orderSn && $order->orderStatus != 2) {
                $order->orderStatus = 99;
                $order->save();
            }
        }
        return ['msg' => '取消成功'];
    }

    /**
     * 删除订单
     */
    public function Delete():array
    {
        $ids = $this->request->ids??null;
        if (empty($ids)) {
            error(['error' => '未选择要删除的记录']);
        }
        foreach ($ids as $id) {
            $order = TradeOrder::findByOrderSn($id);
            if ($order->orderSn && $order->orderStatus != 2) {
                $order->delete();
            }
        }
        return ['msg' => '删除成功'];
    }

    /**
     * 获取订单列表
     */
    public function Data(): array
    {
        $query = TradeOrder::getQuery()->orderBy('ordercreatetime', 'DESC');
        $page = $this->request->page ?? 1;
        $limit = $this->request->limit ?? 20;
        $search = $this->request->search;
        if ($search) {
            // 关键词搜索（订单号、订单标题）
            if ($search['keyword'] ?? false) {
                $query->where(function($q) use ($search) {
                    $q->where('ordersn', 'like', '%' . $search['keyword'] . '%')
                        ->orWhere('ordertitle', 'like', '%' . $search['keyword'] . '%');
                });
            }

            // 订单状态筛选
            if (isset($search['orderstatus']) && $search['orderstatus'] !== '') {
                $query->where('orderstatus', $search['orderstatus']);
            }

            // 支付方式筛选
            if ($search['orderpaytype'] ?? false) {
                $query->where('orderpaytype', $search['orderpaytype']);
            }

            if ($search['ordersn'] ?? false) {
                $query->where("ordersn",$search['ordersn']);
            }

            if ($search['orderpassport'] ?? false) {
                $query->where("orderpassport",$search['orderpassport']);
            }

            if ($search['range'] ?? false)
            {
                // 时间范围筛选
                if ($search['range'][0] ?? false) {
                    $query->where('ordercreatetime', '>=', strtotime($search['range'][0]));
                }
                if ($search['range'][1] ?? false) {
                    $query->where('ordercreatetime', '<=', strtotime($search['range'][1]));
                }
            }

        }

        $data = $query->paginate($page, $limit);

        // 格式化时间字段
        array_walk($data['data'], function (&$item) {
            $item['ordercreatetime'] = $item['ordercreatetime'] ? date('Y-m-d H:i:s', $item['ordercreatetime']) : '';
            $item['orderpaytime'] = $item['orderpaytime'] ? date('Y-m-d H:i:s', $item['orderpaytime']) : '';
            $item['orderfinishtime'] = $item['orderfinishtime'] ? date('Y-m-d H:i:s', $item['orderfinishtime']) : '';
        });

        return $data;
    }

    /**
     * 获取单个订单详情
     */
    public function Item(): array
    {
        $ordersn = (string)($this->request->ordersn ?? '');
        if ($ordersn !== '') {
            $order = TradeOrder::findByOrderSn($ordersn);
            if (!$order->orderSn) {
                error(['error' => '记录不存在']);
            }
            return $order->getRaw();
        }
        return [];
    }

    public function Index(): array
    {
        return [
            'tpl' => 'Order'
        ];
    }
}
