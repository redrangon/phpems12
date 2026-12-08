{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="Hook / Filter 清单" hoverable>
        <div id="hookSummary" style="margin:0 0 10px 0;padding:9px 12px;border-radius:8px;background:var(--pe-fill-color-light,#f7f8fa);font-size:13px;line-height:1.6;color:var(--pe-text-color-secondary,#606266);"></div>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordSearch" placeholder="标签 / 说明" clearable style="width:220px;"></pe-input>
            <pe-select id="typeFilter" placeholder="全部类型" clearable style="width:140px;"></pe-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="refreshBtn">刷新</pe-button>
            <pe-button id="checkBtn" type="warning">重新巡检</pe-button>
        </div>
        <pe-table id="hookTable" row-key="id"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="hookPager"
                    current="1"
                    page-size="100"
                    total="0"
                    show-total
                    show-size-changer
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="hookDrawer" title="Hook 详情" placement="right" width="760px">
        <div id="detailBody" style="padding:4px 0;"></div>
        <div slot="footer"></div>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
Pe.dom.ready(async function(){
    layOutInit('hook');
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '插件', href: 'index.php/plugin/master'},
        {label: 'Hook/Filter 清单'}
    ];

    const hookSummary = document.getElementById('hookSummary');
    const keywordSearch = document.getElementById('keywordSearch');
    const typeFilter = document.getElementById('typeFilter');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const refreshBtn = document.getElementById('refreshBtn');
    const checkBtn = document.getElementById('checkBtn');
    const hookTable = document.getElementById('hookTable');
    const hookPager = document.getElementById('hookPager');
    const hookDrawer = document.getElementById('hookDrawer');
    const detailBody = document.getElementById('detailBody');

    typeFilter.options = [
        {label: 'Action', value: 'action'},
        {label: 'Filter', value: 'filter'},
    ];

    const tag = (text,bg,color) => html`<span style="display:inline-block;padding:2px 8px;border-radius:10px;font-size:12px;background:${bg};color:${color};">${text}</span>`;
    const typeTag = (value) => value === 'filter'
        ? tag('Filter','#e8f3ff','#2080f0')
        : tag('Action','#eef2f7','#5b6b7f');
    const healthTag = (value) => {
        const map = {
            ok: {text: '正常', bg: '#e8f7ee', color: '#18a058'},
            stale: {text: '清单失效', bg: '#fff8e6', color: '#b88230'},
            mismatch: {text: '类型不一致', bg: '#fdecec', color: '#d03050'},
            undocumented: {text: '未登记', bg: '#fdecec', color: '#d03050'},
        };
        const s = map[value] ?? {text: value || '—', bg: '#f2f3f5', color: '#909399'};
        return tag(s.text,s.bg,s.color);
    };

    const columns = [
        { key: 'tag', title: '标签', width: '220px'},
        { key: 'type', title: '类型', width: '80px', render: (value) => typeTag(value)},
        { key: 'summary', title: '说明', width: '330px'},
        { key: 'listenerCount', title: '监听器', width: '80px', render: (value) => Number(value || 0)},
        { key: 'health', title: '巡检', width: '100px', render: (value) => healthTag(value)},
        { key: 'source', title: '来源', width: '220px'},
        {
            title: '操作',
            width: '80px',
            render: (value,row) => html`<pe-button size="sm" type="primary" @click=${() => showDetail(row)}>详情</pe-button>`,
        },
    ];

    const renderRow = (label,value) => `<div style="display:flex;gap:12px;padding:9px 0;border-bottom:1px solid var(--pe-border-color,#ebeef5);"><div style="width:110px;flex:none;color:var(--pe-text-color-secondary,#909399);">${label}</div><div style="flex:1;word-break:break-all;">${Pe.utils.escape(value ?? '')}</div></div>`;
    const renderBlock = (label,value) => {
        const text = String(value ?? '').trim();
        return `<div style="padding:9px 0;border-bottom:1px solid var(--pe-border-color,#ebeef5);"><div style="color:var(--pe-text-color-secondary,#909399);margin-bottom:6px;">${label}</div><pre style="margin:0;padding:10px;border-radius:8px;background:var(--pe-fill-color-light,#f7f8fa);font-size:12px;line-height:1.6;white-space:pre-wrap;word-break:break-all;">${text ? Pe.utils.escape(text) : '—'}</pre></div>`;
    };
    const renderParams = (rows) => {
        if(!Array.isArray(rows) || rows.length === 0)return renderRow('参数','—');
        return renderBlock('参数',rows.map((row) => `${row.name}: ${row.type}  ${row.desc}`).join('\n'));
    };
    const renderListeners = (rows) => {
        if(!Array.isArray(rows) || rows.length === 0)return renderRow('当前监听器','—');
        return renderBlock('当前监听器',rows.map((row) => `${row.type}  ${row.callback}  priority=${row.priority}  args=${row.acceptedArgs}  source=${row.source || '—'}`).join('\n'));
    };

    const showDetail = async (row) => {
        Pe.utils.showLoading('正在加载……');
        try{
            const data = await Pe.request.post('index.php/plugin/master/hook/detail', {tag: row.tag});
            hookDrawer.title = `Hook 详情 ${data.tag}`;
            detailBody.innerHTML = [
                renderRow('标签',data.tag),
                renderRow('类型',data.type),
                renderRow('说明',data.summary),
                renderRow('返回值',data.returns || '—'),
                renderRow('文档来源',data.source || '—'),
                renderRow('监听器数量',data.listenerCount),
                renderParams(data.params),
                renderListeners(data.listeners),
                renderBlock('调用示例',data.example),
            ].join('');
            hookDrawer.open = true;
        }catch(e){
            Pe.utils.error(e?.message || '加载 Hook 详情失败');
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const loadData = async (page = 1, limit = 100) => {
        Pe.utils.showLoading('正在加载……');
        try{
            const search = {};
            const keyword = String(keywordSearch.value ?? '').trim();
            if(keyword)search.keyword = keyword;
            if(typeFilter.value)search.type = typeFilter.value;
            const res = await Pe.request.post('index.php/plugin/master/hook/data', {page, limit, search});
            hookTable.data = res.data;
            hookPager.current = res.page;
            hookPager.total = res.total;
            hookPager.pageSize = res.limit;
            const s = res.summary || {};
            hookSummary.innerHTML = [
                `已登记 ${Number(s.catalog || 0)} 个标签`,
                `未登记 ${Number(s.undocumented || 0)} 个`,
                `清单失效 ${Number(s.stale || 0)} 个`,
                `类型不一致 ${Number(s.mismatch || 0)} 个`,
                s.healthy ? '巡检结果：正常' : '巡检结果：有需要处理的项',
                s.scannedAt ? `扫描时间：${Pe.utils.escape(s.scannedAt)}` : '',
            ].filter(Boolean).join(' · ');
        }catch(e){
            Pe.utils.error(e?.message || '加载 Hook 清单失败');
        }finally{
            Pe.utils.hideLoading();
        }
    };

    hookTable.columns = columns;
    await loadData();

    hookPager.addEventListener('pe-change', async (e) => {
        await loadData(e.detail.current, e.detail.pageSize);
    });
    searchBtn.addEventListener('click', () => loadData(1, hookPager.pageSize || 100));
    keywordSearch.addEventListener('keydown', (e) => {
        if(e.key === 'Enter')loadData(1, hookPager.pageSize || 100);
    });
    resetBtn.addEventListener('click', () => {
        keywordSearch.value = '';
        typeFilter.value = null;
        loadData(1, hookPager.pageSize || 100);
    });
    refreshBtn.addEventListener('click', () => loadData(hookPager.current || 1, hookPager.pageSize || 100));
    checkBtn.addEventListener('click', async () => {
        Pe.utils.showLoading('正在扫描代码……');
        try{
            const res = await Pe.request.post('index.php/plugin/master/hook/check', {});
            Pe.utils.success(res?.healthy ? '巡检完成，未发现不一致' : '巡检完成，请查看清单中的异常项');
            await loadData(1, hookPager.pageSize || 100);
        }catch(e){
            Pe.utils.error(e?.message || '巡检失败');
        }finally{
            Pe.utils.hideLoading();
        }
    });
})
{/block}
</script>
