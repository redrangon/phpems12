{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="任务队列" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="nameSearch" placeholder="任务名称" clearable style="width:180px;"></pe-input>
            <pe-input id="typeSearch" placeholder="队列类型" clearable style="width:140px;"></pe-input>
            <pe-select id="statusSearch" placeholder="全部状态" clearable style="width:140px;"></pe-select>
            <pe-select id="resultSearch" placeholder="全部结果" clearable style="width:140px;"></pe-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="refreshBtn">刷新</pe-button>
        </div>
        <pe-table id="taskTable" row-key="taskid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="taskPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="taskDrawer" title="任务详情" placement="right" width="720px">
        <div id="detailBody" style="padding:4px 0;"></div>
        <div slot="footer"></div>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('task');
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '任务', href: 'index.php/task/master'},
        {label: '任务队列'}
    ];
    const nameSearch = document.getElementById('nameSearch');
    const typeSearch = document.getElementById('typeSearch');
    const statusSearch = document.getElementById('statusSearch');
    const resultSearch = document.getElementById('resultSearch');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const refreshBtn = document.getElementById('refreshBtn');
    const taskTable = document.getElementById('taskTable');
    const taskPager = document.getElementById('taskPager');
    const taskDrawer = document.getElementById('taskDrawer');
    const detailBody = document.getElementById('detailBody');

    const statusOptions = [
        {label: '待执行', value: 'pending'},
        {label: '执行中', value: 'locked'},
        {label: '已完成', value: 'finished'},
    ];
    const resultOptions = [
        {label: '未执行', value: 0},
        {label: '执行失败', value: 1},
        {label: '执行成功', value: 2},
    ];
    statusSearch.options = statusOptions;
    resultSearch.options = resultOptions;

    const fmtTime = (value) => {
        const n = Number(value || 0);
        if(n <= 0)return '—';
        const d = new Date(n * 1000);
        const p = (x) => String(x).padStart(2,'0');
        return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}:${p(d.getSeconds())}`;
    };
    const tag = (text,bg,color) => html`<span style="display:inline-block;padding:2px 8px;border-radius:10px;font-size:12px;background:${bg};color:${color};">${text}</span>`;
    const statusTag = (value) => {
        const map = {
            pending: {text: '待执行', bg: '#fff8e6', color: '#b88230'},
            locked: {text: '执行中', bg: '#e8f3ff', color: '#2080f0'},
            finished: {text: '已完成', bg: '#e8f7ee', color: '#18a058'},
        };
        const s = map[value] ?? {text: value || '—', bg: '#f2f3f5', color: '#909399'};
        return tag(s.text,s.bg,s.color);
    };
    const resultTag = (value) => {
        const n = Number(value || 0);
        if(n === 2)return tag('成功','#e8f7ee','#18a058');
        if(n === 1)return tag('失败','#fdecec','#d03050');
        return tag('未执行','#f2f3f5','#909399');
    };
    const columns = [
        { key: 'taskid', title: '编号', width: '80px'},
        { key: 'taskname', title: '任务名称', width: '200px'},
        { key: 'tasktype', title: '队列类型', width: '110px', render: (value) => value || 'default'},
        { key: 'taskstatus', title: '状态', width: '100px', render: (value) => statusTag(value)},
        { key: 'taskresult', title: '结果', width: '90px', render: (value) => resultTag(value)},
        {
            key: 'taskattempts',
            title: '尝试次数',
            width: '110px',
            render: (value,row) => `${Number(value || 0)} / ${Number(row.taskmaxattempts || 0)}`
        },
        { key: 'taskscheduletime', title: '计划执行', width: '170px', render: (value) => fmtTime(value)},
        { key: 'taskstarttime', title: '开始时间', width: '170px', render: (value) => fmtTime(value)},
        { key: 'taskfinishtime', title: '结束时间', width: '170px', render: (value) => fmtTime(value)},
        {
            title: '操作',
            width: '90px',
            render: (value,row) => html`
                <pe-button type="primary" size="sm" @click=${() => showDetail(row)}>详情</pe-button>
            `,
        },
    ];
    const tablePager = new TablePager(taskTable,taskPager,{
        dataList:'index.php/task/master/task/data',
        add:'index.php/task/master/task/add',
        modify:'index.php/task/master/task/modify',
        delete:'index.php/task/master/task/delete',
    },columns);

    const renderRow = (label,value) => `<div style="display:flex;gap:12px;padding:9px 0;border-bottom:1px solid var(--pe-border-color,#ebeef5);"><div style="width:110px;flex:none;color:var(--pe-text-color-secondary,#909399);">${label}</div><div style="flex:1;word-break:break-all;">${Pe.utils.escape(value ?? '')}</div></div>`;
    const renderBlock = (label,value) => {
        const text = String(value ?? '').trim();
        return `<div style="padding:9px 0;border-bottom:1px solid var(--pe-border-color,#ebeef5);"><div style="color:var(--pe-text-color-secondary,#909399);margin-bottom:6px;">${label}</div><pre style="margin:0;padding:10px;border-radius:8px;background:var(--pe-fill-color-light,#f7f8fa);font-size:12px;line-height:1.6;white-space:pre-wrap;word-break:break-all;">${text ? Pe.utils.escape(text) : '—'}</pre></div>`;
    };
    const showDetail = (row) => {
        taskDrawer.title = `任务详情 #${row.taskid}`;
        detailBody.innerHTML = [
            renderRow('任务名称',row.taskname),
            renderRow('任务类名',row.taskclass),
            renderRow('队列类型',row.tasktype || 'default'),
            renderRow('关联计划',row.tasksid > 0 ? `#${row.tasksid}` : '—'),
            renderRow('状态',row.taskstatus),
            renderRow('结果',Number(row.taskresult || 0) === 2 ? '成功' : (Number(row.taskresult || 0) === 1 ? '失败' : '未执行')),
            renderRow('尝试次数',`${Number(row.taskattempts || 0)} / ${Number(row.taskmaxattempts || 0)}`),
            renderRow('超时时间',Number(row.tasktimeout || 0) > 0 ? `${Number(row.tasktimeout)} 秒` : '—'),
            renderRow('计划执行',fmtTime(row.taskscheduletime)),
            renderRow('锁定时间',fmtTime(row.tasklocktime)),
            renderRow('开始时间',fmtTime(row.taskstarttime)),
            renderRow('结束时间',fmtTime(row.taskfinishtime)),
            renderBlock('任务参数',row.taskpayload),
            renderBlock('执行信息',row.taskinfo),
        ].join('');
        taskDrawer.open = true;
    };

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        try{
            await tablePager.getDataList();
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const buildSearch = () => {
        const search = {};
        const name = String(nameSearch.value ?? '').trim();
        const type = String(typeSearch.value ?? '').trim();
        if(name)search.taskname = name;
        if(type)search.tasktype = type;
        if(statusSearch.value)search.taskstatus = statusSearch.value;
        if(resultSearch.value !== null && resultSearch.value !== '')
        {
            search.taskresult = Number(resultSearch.value);
        }
        return {
            page: 1,
            limit: tablePager.getSearch().limit ?? 20,
            search
        };
    };
    const doSearch = async () => {
        tablePager.resetSearch(buildSearch());
        await getDataList();
    };

    tablePager.resetSearch({page: 1, limit: 20, search: {}});
    await getDataList();

    taskPager.addEventListener('pe-change',async (e) => {
        tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    searchBtn.addEventListener('click',doSearch);
    [nameSearch,typeSearch].forEach((el) => {
        el.addEventListener('keydown',(e) => {
            if(e.key === 'Enter')doSearch();
        });
    });
    resetBtn.addEventListener('click',async () => {
        nameSearch.value = '';
        typeSearch.value = '';
        statusSearch.value = null;
        resultSearch.value = null;
        tablePager.resetSearch({
            page: 1,
            limit: tablePager.getSearch().limit ?? 20,
            search: {}
        });
        await getDataList();
    });
    refreshBtn.addEventListener('click',async () => {
        await getDataList();
    });
})
{/block}
</script>
