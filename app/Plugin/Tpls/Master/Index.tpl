{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="插件管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordSearch" placeholder="插件标识 / 名称 / 提供方" clearable style="width:240px;"></pe-input>
            <pe-select id="typeFilter" placeholder="全部类型" clearable style="width:140px;"></pe-select>
            <pe-select id="statusFilter" placeholder="全部状态" clearable style="width:140px;"></pe-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="refreshBtn">刷新</pe-button>
            <pe-button id="scanBtn" type="primary">扫描插件</pe-button>
        </div>
        <pe-alert type="info" title="插件数据库安装方法" style="margin:0 0 10px 0;">
            <div style="line-height:1.8;">
                <div><strong>建表文件：</strong>放在 <code style="padding:1px 5px;border-radius:4px;background:var(--pe-fill-color-light,#f7f8fa);font-family:Consolas,Menlo,monospace;">app/&lt;插件标识&gt;/Database/Migrations/*.sql</code>，表名使用 <code style="padding:1px 5px;border-radius:4px;background:var(--pe-fill-color-light,#f7f8fa);font-family:Consolas,Menlo,monospace;">{{prefix}}</code> 占位符。</div>
                <div><strong>执行安装：</strong>在服务器项目根目录运行 <code style="padding:1px 5px;border-radius:4px;background:var(--pe-fill-color-light,#f7f8fa);font-family:Consolas,Menlo,monospace;">php cli/migrate.php migrate --scope=plugin:&lt;插件标识&gt;</code>。</div>
                <div><strong>状态检查：</strong>使用 <code style="padding:1px 5px;border-radius:4px;background:var(--pe-fill-color-light,#f7f8fa);font-family:Consolas,Menlo,monospace;">status</code> 或 <code style="padding:1px 5px;border-radius:4px;background:var(--pe-fill-color-light,#f7f8fa);font-family:Consolas,Menlo,monospace;">verify</code> 子命令，作用域同为 <code style="padding:1px 5px;border-radius:4px;background:var(--pe-fill-color-light,#f7f8fa);font-family:Consolas,Menlo,monospace;">plugin:&lt;插件标识&gt;</code>。</div>
                <div>插件数据库未就绪时，状态列会显示“待安装 / 安装中 / 安装失败 / 缺表”，并拒绝启用；后台页面不直接执行 DDL。</div>
            </div>
        </pe-alert>
        <div id="dbWarning" style="display:none;margin:0 0 10px 0;padding:9px 12px;border-radius:8px;background:#fff8e6;color:#b88230;font-size:13px;"></div>
        <pe-table id="pluginTable" row-key="key"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="pluginPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="pluginDrawer" title="插件详情" placement="right" width="760px">
        <div id="detailBody" style="padding:4px 0;"></div>
        <div slot="footer"></div>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('home');
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '插件', href: 'index.php/plugin/master'},
        {label: '插件列表'}
    ];

    const keywordSearch = document.getElementById('keywordSearch');
    const typeFilter = document.getElementById('typeFilter');
    const statusFilter = document.getElementById('statusFilter');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const refreshBtn = document.getElementById('refreshBtn');
    const scanBtn = document.getElementById('scanBtn');
    const dbWarning = document.getElementById('dbWarning');
    const pluginTable = document.getElementById('pluginTable');
    const pluginPager = document.getElementById('pluginPager');
    const pluginDrawer = document.getElementById('pluginDrawer');
    const detailBody = document.getElementById('detailBody');

    typeFilter.options = [
        {label: '系统功能', value: 'system'},
        {label: '插件', value: 'plugin'},
    ];
    statusFilter.options = [
        {label: '已启用', value: 'enabled'},
        {label: '已停用', value: 'disabled'},
        {label: '未登记', value: 'unregistered'},
        {label: '系统功能', value: 'system'},
    ];

    const tag = (text,bg,color) => html`<span style="display:inline-block;padding:2px 8px;border-radius:10px;font-size:12px;background:${bg};color:${color};">${text}</span>`;
    const statusTag = (row) => {
        const map = {
            system: {text: '系统功能', bg: '#eef2f7', color: '#5b6b7f'},
            enabled: {text: '已启用', bg: '#e8f7ee', color: '#18a058'},
            disabled: {text: '已停用', bg: '#fdecec', color: '#d03050'},
            unregistered: {text: '未登记', bg: '#fff8e6', color: '#b88230'},
        };
        const s = map[row.status] ?? {text: row.statusText || '—', bg: '#f2f3f5', color: '#909399'};
        return tag(s.text,s.bg,s.color);
    };
    const typeTag = (row) => row.isSystem
        ? tag('系统功能','#eef2f7','#5b6b7f')
        : tag(row.type || 'plugin','#e8f3ff','#2080f0');
    const installTag = (row) => {
        if(row.isSystem)return '';
        const map = {
            pending: {text: '待安装', bg: '#e8f3ff', color: '#2080f0'},
            running: {text: '安装中', bg: '#fff8e6', color: '#b88230'},
            failed: {text: '安装失败', bg: '#fdecec', color: '#d03050'},
            missing: {text: '缺表', bg: '#f8e8f0', color: '#b0306a'},
        };
        const s = map[row.installState];
        return s ? tag(s.text,s.bg,s.color) : '';
    };

    const openManage = (row) => {
        if(!row?.adminUrl || !row?.canManage)return;
        window.open(row.adminUrl, '_blank', 'noopener');
    };

    const columns = [
        { key: 'name', title: '名称', width: '160px'},
        { key: 'key', title: '标识', width: '110px'},
        { key: 'type', title: '类型', width: '100px', render: (value,row) => typeTag(row)},
        { key: 'statusText', title: '状态', width: '150px', render: (value,row) => html`<div style="display:flex;gap:4px;flex-wrap:wrap;">${statusTag(row)}${installTag(row)}</div>`},
        { key: 'vendor', title: '提供方', width: '100px'},
        { key: 'version', title: '版本', width: '90px', render: (value) => value || '—'},
        { key: 'hookCount', title: '监听器', width: '80px', render: (value) => Number(value || 0)},
        {
            key: 'dependencyCount',
            title: '依赖',
            width: '70px',
            render: (value,row) => Number(value || 0) > 0 ? `${Number(value)} 项` : '—'
        },
        { key: 'path', title: '目录', width: '180px'},
        {
            title: '操作',
            width: '290px',
            render: (value,row) => html`
                <div style="display:flex;gap:6px;flex-wrap:wrap;">
                    <pe-button size="sm" @click=${() => showDetail(row)}>详情</pe-button>
                    ${row.canManage
                        ? html`<pe-button size="sm" type="primary" @click=${() => openManage(row)}>管理</pe-button>`
                        : ''}
                    ${row.isSystem ? '' : (row.enabled
                        ? html`<pe-button size="sm" type="warning" @click=${() => togglePlugin(row,false)}>停用</pe-button>`
                        : html`<pe-button size="sm" type="primary" @click=${() => togglePlugin(row,true)}>启用</pe-button>`)}
                    ${!row.isSystem && !row.enabled
                        ? html`<pe-button size="sm" type="danger" @click=${() => removePlugin(row)}>删除</pe-button>`
                        : ''}
                </div>
            `,
        },
    ];
    const tablePager = new TablePager(pluginTable,pluginPager,{
        dataList:'index.php/plugin/master/module/data',
    },columns);

    const renderRow = (label,value) => `<div style="display:flex;gap:12px;padding:9px 0;border-bottom:1px solid var(--pe-border-color,#ebeef5);"><div style="width:110px;flex:none;color:var(--pe-text-color-secondary,#909399);">${label}</div><div style="flex:1;word-break:break-all;">${Pe.utils.escape(value ?? '')}</div></div>`;
    const renderBlock = (label,value) => {
        const text = String(value ?? '').trim();
        return `<div style="padding:9px 0;border-bottom:1px solid var(--pe-border-color,#ebeef5);"><div style="color:var(--pe-text-color-secondary,#909399);margin-bottom:6px;">${label}</div><pre style="margin:0;padding:10px;border-radius:8px;background:var(--pe-fill-color-light,#f7f8fa);font-size:12px;line-height:1.6;white-space:pre-wrap;word-break:break-all;">${text ? Pe.utils.escape(text) : '—'}</pre></div>`;
    };
    const renderRefs = (label,rows) => {
        if(!Array.isArray(rows) || rows.length === 0)return renderRow(label,'—');
        const text = rows.map((row) => `${row.name || '—'}（${row.key}）${row.enabled ? '已启用' : '未启用'}${row.missing ? '，缺失' : ''}`).join('\n');
        return renderBlock(label,text);
    };
    const renderListeners = (rows) => {
        if(!Array.isArray(rows) || rows.length === 0)return renderRow('运行中监听器','—');
        return renderBlock('运行中监听器',rows.map((row) => `${row.type} ${row.tag}  ${row.callback}  priority=${row.priority}  args=${row.acceptedArgs}`).join('\n'));
    };
    const renderMigrations = (rows) => {
        if(!Array.isArray(rows) || rows.length === 0)return renderRow('数据库迁移','—');
        const text = rows.map((row) => {
            const applied = row.appliedAt > 0 ? new Date(row.appliedAt * 1000).toLocaleString() : '';
            return [row.name, row.statusText, applied, row.drift ? '校验和不一致' : ''].filter(Boolean).join('  ');
        }).join('\n');
        return renderBlock('数据库迁移', text);
    };

    const showDetail = async (row) => {
        Pe.utils.showLoading('正在加载……');
        try{
            const data = await Pe.request.post('index.php/plugin/master/module/detail', {key: row.key});
            pluginDrawer.title = `插件详情 ${data.name || data.key}`;
            detailBody.innerHTML = [
                renderRow('名称',data.name),
                renderRow('标识',data.key),
                renderRow('类型',data.typeText),
                renderRow('状态',data.statusText),
                renderRow('管理入口',data.adminUrl || '—'),
                renderRow('数据库状态',data.isSystem ? '系统功能' : data.installStateText),
                renderMigrations(data.migrations),
                renderRow('缺失表',(data.missingTables || []).join('、') || '—'),
                renderRow('目录',data.path),
                renderRow('提供方',data.vendor),
                renderRow('版本',data.version || '—'),
                renderRow('优先级',data.priority),
                renderRow('Hook 注册类',data.hookRegistrar || '—'),
                renderRow('运行中监听器',data.hookCount),
                renderRow('system_app',data.statusRow ? `appid=${data.statusRow.appid}，appstatus=${data.statusRow.appstatus}` : '无记录'),
                renderRefs('依赖',data.dependencies),
                renderRefs('被依赖',data.dependents),
                renderListeners(data.listeners),
            ].join('');
            pluginDrawer.open = true;
        }catch(e){
            Pe.utils.error(e?.message || '加载插件详情失败');
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const togglePlugin = async (row,enabled) => {
        const ok = await Pe.utils.confirm({
            title: enabled ? '启用插件' : '停用插件',
            content: enabled
                ? `启用“${row.name}”后，它的路由和 Hook 才会生效，确认继续？`
                : `停用“${row.name}”后，它的路由会返回 404，Hook 也不再加载，确认继续？`,
        });
        if(!ok)return;
        Pe.utils.showLoading(enabled ? '正在启用……' : '正在停用……');
        try{
            const res = await Pe.request.post(`index.php/plugin/master/module/${enabled ? 'enable' : 'disable'}`, {key: row.key});
            Pe.utils.success(res?.msg || '操作成功');
            await getDataList();
        }catch(e){
            Pe.utils.error(e?.message || '操作失败');
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const removePlugin = async (row) => {
        const ok = await Pe.utils.confirm({
            title: '移入回收站',
            content: `将把“${row.name}”的目录移动到 storage/plugin/trash/，并删除 system_app 记录。此操作不做物理删除，但插件会立即从列表消失，确认继续？`,
        });
        if(!ok)return;
        Pe.utils.showLoading('正在移入回收站……');
        try{
            const res = await Pe.request.post('index.php/plugin/master/module/remove', {key: row.key});
            Pe.utils.success(res?.msg || '已移入回收站');
            await getDataList();
        }catch(e){
            Pe.utils.error(e?.message || '删除失败');
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        try{
            const res = await Pe.request.post('index.php/plugin/master/module/data', tablePager.getSearch());
            pluginTable.data = res.data;
            pluginPager.current = res.page;
            pluginPager.total = res.total;
            pluginPager.pageSize = res.limit;
            tablePager.setSearch({page: res.page, limit: res.limit});
            if(res?.dbAvailable === false){
                dbWarning.style.display = 'block';
                dbWarning.textContent = 'system_app 读取失败，插件当前按停用处理：' + (res.dbError || '未知错误');
            }else{
                dbWarning.style.display = 'none';
            }
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const buildSearch = () => {
        const search = {};
        const keyword = String(keywordSearch.value ?? '').trim();
        if(keyword)search.keyword = keyword;
        if(typeFilter.value)search.type = typeFilter.value;
        if(statusFilter.value)search.status = statusFilter.value;
        return {page: 1, limit: tablePager.getSearch().limit ?? 20, search};
    };
    const doSearch = async () => {
        tablePager.resetSearch(buildSearch());
        await getDataList();
    };

    tablePager.resetSearch({page: 1, limit: 20, search: {}});
    await getDataList();

    pluginPager.addEventListener('pe-change',async (e) => {
        tablePager.setSearch({page: e.detail.current, limit: e.detail.pageSize});
        await getDataList();
    });
    searchBtn.addEventListener('click',doSearch);
    keywordSearch.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')doSearch();
    });
    resetBtn.addEventListener('click',async () => {
        keywordSearch.value = '';
        typeFilter.value = null;
        statusFilter.value = null;
        tablePager.resetSearch({page: 1, limit: tablePager.getSearch().limit ?? 20, search: {}});
        await getDataList();
    });
    refreshBtn.addEventListener('click',getDataList);
    scanBtn.addEventListener('click',async () => {
        Pe.utils.showLoading('正在扫描 app 目录……');
        try{
            const res = await Pe.request.post('index.php/plugin/master/module/scan', {});
            Pe.utils.success(res?.msg || '扫描完成');
            await getDataList();
        }catch(e){
            Pe.utils.error(e?.message || '扫描失败');
        }finally{
            Pe.utils.hideLoading();
        }
    });
})
{/block}
</script>
