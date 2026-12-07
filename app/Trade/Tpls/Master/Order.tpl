{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="订单管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordInput" placeholder="订单号 / 订单标题" clearable style="width:220px;"></pe-input>
            <pe-select id="statusSearch" placeholder="全部状态" clearable style="width:150px;"></pe-select>
            <pe-select id="payTypeSearch" placeholder="全部支付方式" clearable style="width:160px;"></pe-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="payBtn" type="primary">批量支付</pe-button>
            <pe-button id="cancelBtn">批量取消</pe-button>
            <pe-button id="delBtn" type="danger">批量删除</pe-button>
        </div>
        <pe-table id="orderTable" selectable row-key="ordersn"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="orderPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="detailDrawer" title="订单详情" placement="right" width="600px">
        <div id="detailBody" style="font-size:14px;line-height:1.8;color:var(--pe-text-color,#1f2937);"></div>
        <div slot="footer"></div>
    </pe-drawer>
{/block}

<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('order');
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '交易', href: 'index.php/trade/master'},
        {label: '订单管理'}
    ];
    const keywordInput = document.getElementById('keywordInput');
    const statusSearch = document.getElementById('statusSearch');
    const payTypeSearch = document.getElementById('payTypeSearch');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const payBtn = document.getElementById('payBtn');
    const cancelBtn = document.getElementById('cancelBtn');
    const delBtn = document.getElementById('delBtn');
    const orderTable = document.getElementById('orderTable');
    const orderPager = document.getElementById('orderPager');
    const detailDrawer = document.getElementById('detailDrawer');
    const detailBody = document.getElementById('detailBody');

    statusSearch.options = [
        {label: '待处理', value: '0'},
        {label: '待支付', value: '1'},
        {label: '已支付', value: '2'},
        {label: '已取消', value: '99'},
    ];
    payTypeSearch.options = [
        {label: '线下支付', value: 'offLine'},
        {label: '微信支付', value: 'wechat'},
        {label: '支付宝', value: 'alipay'},
        {label: '余额支付', value: 'balance'},
    ];

    const statusMap = {
        0: {text: '待处理', bg: '#f4f4f5', color: '#909399'},
        1: {text: '待支付', bg: '#fdf6ec', color: '#e6a23c'},
        2: {text: '已支付', bg: '#f0f9eb', color: '#67c23a'},
        99: {text: '已取消', bg: '#fef0f0', color: '#f56c6c'},
    };
    const statusText = (v) => (statusMap[Number(v)] || {text: '未知'}).text;
    const statusTag = (v) => {
        const s = statusMap[Number(v)] || {text: '未知', bg: '#f4f4f5', color: '#909399'};
        return html`<span style="display:inline-block;padding:2px 8px;border-radius:10px;font-size:12px;background:${s.bg};color:${s.color};">${s.text}</span>`;
    };
    const payTypeText = (v) => {
        const map = {offLine: '线下支付', wechat: '微信支付', alipay: '支付宝', balance: '余额支付'};
        return map[v] || (v || '—');
    };
    const money = (v) => '¥' + Number(v || 0).toFixed(2);
    const fmt = (v) => (v && v !== '0000-00-00 00:00:00') ? v : '—';
    const esc = (v) => Pe.utils.escape(v ?? '');

    const detailRow = (label, value) => `<div style="display:flex;gap:12px;padding:7px 0;border-bottom:1px dashed #ebeef5;"><div style="width:86px;flex:none;color:#909399;">${label}</div><div style="flex:1;word-break:break-all;">${value}</div></div>`;
    const openDetail = (row) => {
        detailBody.innerHTML = [
            detailRow('订单号', esc(row.ordersn)),
            detailRow('订单标题', esc(row.ordertitle)),
            detailRow('用户', esc(row.orderpassport)),
            detailRow('订单金额', esc(money(row.orderprice))),
            detailRow('原始金额', esc(money(row.orderrawprice))),
            detailRow('订单状态', esc(statusText(row.orderstatus))),
            detailRow('支付方式', esc(payTypeText(row.orderpaytype))),
            detailRow('下单时间', esc(fmt(row.ordercreatetime))),
            detailRow('支付时间', esc(fmt(row.orderpaytime))),
            detailRow('完成时间', esc(fmt(row.orderfinishtime))),
            detailRow('订单备注', esc(row.orderfaq || '—')),
            detailRow('订单描述', esc(row.orderdescribe || '—')),
            detailRow('订单明细', esc(row.orderitems || '—')),
        ].join('');
        detailDrawer.open = true;
    };

    const columns = [
        {title: '订单号', key: 'ordersn', width: '170px'},
        {title: '订单标题', key: 'ordertitle'},
        {title: '用户', key: 'orderpassport', width: '130px'},
        {
            title: '金额', key: 'orderprice', width: '110px',
            render: (value, row) => html`<span style="color:#f56c6c;font-weight:600;">${money(row.orderprice)}</span>`,
        },
        {
            title: '状态', key: 'orderstatus', width: '100px',
            render: (value, row) => statusTag(row.orderstatus),
        },
        {
            title: '支付方式', key: 'orderpaytype', width: '110px',
            render: (value, row) => html`${payTypeText(row.orderpaytype)}`,
        },
        {
            title: '下单时间', key: 'ordercreatetime', width: '170px',
            render: (value, row) => html`${fmt(row.ordercreatetime)}`,
        },
        {
            title: '操作', key: 'op', width: '230px',
            render: (value, row) => {
                const showDetail = () => openDetail(row);
                const doPay = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要将订单【${row.ordersn}】标记为已支付吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.fetch('index.php/trade/master/order/pay',{ids: [row.ordersn]});
                        await getDataList();
                    });
                };
                const doCancel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要取消订单【${row.ordersn}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.fetch('index.php/trade/master/order/cancel',{ids: [row.ordersn]});
                        await getDataList();
                    });
                };
                const doDelete = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除订单【${row.ordersn}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.ordersn]);
                        await getDataList();
                    });
                };
                return html`
                    <pe-button size="sm" @click=${showDetail}>详情</pe-button>
                    ${Number(row.orderstatus) === 1
                        ? html`<pe-button type="primary" size="sm" @click=${doPay}>支付</pe-button>`
                        : html``}
                    ${Number(row.orderstatus) !== 2
                        ? html`<pe-button size="sm" @click=${doCancel}>取消</pe-button>`
                        : html``}
                    ${Number(row.orderstatus) !== 2
                        ? html`<pe-button type="danger" size="sm" @click=${doDelete}>删除</pe-button>`
                        : html``}
                `;
            },
        },
    ];

    const $tablePager = new TablePager(orderTable,orderPager,{
        dataList: 'index.php/trade/master/order/data',
        add: 'index.php/trade/master/order/add',
        modify: 'index.php/trade/master/order/modify',
        delete: 'index.php/trade/master/order/delete',
    },columns);

    const getDataList = async () => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };

    $tablePager.resetSearch({page: 1, limit: 20, search: {}});
    await getDataList();

    orderPager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });

    const buildSearch = () => {
        const search = {};
        const keyword = String(keywordInput.value ?? '').trim();
        if(keyword)search.keyword = keyword;
        if(statusSearch.value !== null && statusSearch.value !== '')search.orderstatus = statusSearch.value;
        if(payTypeSearch.value)search.orderpaytype = payTypeSearch.value;
        return {
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            search: search
        };
    };
    const doSearch = async () => {
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    };
    searchBtn.addEventListener('click',doSearch);
    keywordInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')doSearch();
    });
    resetBtn.addEventListener('click',async () => {
        keywordInput.value = '';
        statusSearch.value = null;
        payTypeSearch.value = null;
        $tablePager.resetSearch({page: 1, limit: $tablePager.getSearch().limit ?? 20, search: {}});
        await getDataList();
    });

    const selectedIds = () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return null;
        }
        return ids;
    };

    payBtn.addEventListener('click',async () => {
        const ids = selectedIds();
        if(!ids)return;
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要将选中的 ${ids.length} 个订单标记为已支付吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/trade/master/order/pay',{ids});
            await getDataList();
            $tablePager.clearSelectedKeys();
        });
    });

    cancelBtn.addEventListener('click',async () => {
        const ids = selectedIds();
        if(!ids)return;
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要取消选中的 ${ids.length} 个订单吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/trade/master/order/cancel',{ids});
            await getDataList();
            $tablePager.clearSelectedKeys();
        });
    });

    delBtn.addEventListener('click',async () => {
        const ids = selectedIds();
        if(!ids)return;
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 个订单吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await getDataList();
            $tablePager.clearSelectedKeys();
        });
    });
});
{/block}
</script>
