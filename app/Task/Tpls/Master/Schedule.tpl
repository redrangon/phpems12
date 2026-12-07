{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="计划任务" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="nameSearch" placeholder="任务名称" clearable style="width:180px;"></pe-input>
            <pe-input id="typeSearch" placeholder="队列类型" clearable style="width:140px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addBtn" type="primary">新增计划</pe-button>
            <pe-button id="delBtn" type="danger">批量删除</pe-button>
        </div>
        <pe-table id="scheduleTable" selectable row-key="tsid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="schedulePager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="scheduleDrawer" title="新增计划任务" placement="right" width="640px">
        <pe-form id="scheduleForm">
            <pe-select
                    label="执行方式"
                    label-position="left"
                    label-width="110px"
                    placeholder="请选择执行方式"
                    name="tsexetype"
                    class="execSelector"
                    help="立即执行 / 定时执行会直接进入任务队列；保存为计划任务则按 Cron 表达式循环调度"
            ></pe-select>
            <pe-input
                    label="任务名称"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入任务名称"
                    name="tsname"
                    rules="required"
                    required
            ></pe-input>
            <pe-input
                    label="任务类名"
                    label-position="left"
                    label-width="110px"
                    placeholder="如 \PHPEMS\App\Task\Service\Job\Demo"
                    name="tsclass"
                    rules="required"
                    required
            ></pe-input>
            <pe-input
                    label="队列类型"
                    label-position="left"
                    label-width="110px"
                    placeholder="默认 default"
                    name="tstype"
            ></pe-input>
            <pe-input
                    label="执行时间"
                    label-position="left"
                    label-width="110px"
                    placeholder="如 2026-11-01 10:00:00"
                    name="tsloop"
                    rules="required"
                    required
                    help="定时执行填具体时间，计划任务填 Cron 表达式，如 */5 * * * *"
            ></pe-input>
            <pe-input
                    label="优先级"
                    label-position="left"
                    label-width="110px"
                    type="number"
                    placeholder="默认 1"
                    name="tspriority"
            ></pe-input>
            <pe-input
                    label="最大尝试"
                    label-position="left"
                    label-width="110px"
                    type="number"
                    placeholder="默认 1"
                    name="tsattempts"
            ></pe-input>
            <pe-select
                    label="启用状态"
                    label-position="left"
                    label-width="110px"
                    placeholder="请选择启用状态"
                    name="tsenabled"
                    class="enabledSelector"
            ></pe-select>
            <pe-textarea
                    label="任务参数"
                    label-position="left"
                    label-width="110px"
                    placeholder="JSON 格式，如 {}"
                    name="tspayload"
                    rows="4"
            ></pe-textarea>
            <pe-textarea
                    label="任务描述"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入任务描述"
                    name="tsdescribe"
                    rows="3"
            ></pe-textarea>
            <input type="hidden" name="tsid"/>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('schedule');
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '任务', href: 'index.php/task/master'},
        {label: '计划任务'}
    ];
    const nameSearch = document.getElementById('nameSearch');
    const typeSearch = document.getElementById('typeSearch');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addBtn = document.getElementById('addBtn');
    const delBtn = document.getElementById('delBtn');
    const scheduleTable = document.getElementById('scheduleTable');
    const schedulePager = document.getElementById('schedulePager');
    const scheduleDrawer = document.getElementById('scheduleDrawer');
    const scheduleForm = document.getElementById('scheduleForm');

    const execOptions = [
        {label: '立即执行', value: 1},
        {label: '定时执行', value: 2},
        {label: '保存为计划任务', value: 3},
    ];
    const enabledOptions = [
        {label: '启用', value: 1},
        {label: '禁用', value: 0},
    ];
    const execSelector = scheduleDrawer.querySelector('.execSelector');
    const enabledSelector = scheduleDrawer.querySelector('.enabledSelector');
    execSelector.options = execOptions;
    enabledSelector.options = enabledOptions;

    const fmtTime = (value) => {
        const n = Number(value || 0);
        if(n <= 0)return '—';
        const d = new Date(n * 1000);
        const p = (x) => String(x).padStart(2,'0');
        return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}:${p(d.getSeconds())}`;
    };
    const tag = (text,bg,color) => html`<span style="display:inline-block;padding:2px 8px;border-radius:10px;font-size:12px;background:${bg};color:${color};">${text}</span>`;
    const columns = [
        { key: 'tsid', title: '编号', width: '80px'},
        { key: 'tsname', title: '任务名称', width: '200px'},
        { key: 'tsclass', title: '任务类名', width: '260px', render: (value) => value || '—'},
        { key: 'tstype', title: '队列类型', width: '110px', render: (value) => value || 'default'},
        { key: 'tsloop', title: '执行时间 / Cron', width: '170px', render: (value) => value || '—'},
        { key: 'tspriority', title: '优先级', width: '90px', render: (value) => value ?? 1},
        { key: 'tsattempts', title: '最大尝试', width: '100px', render: (value) => value ?? 1},
        {
            key: 'tsenabled',
            title: '状态',
            width: '90px',
            render: (value) => Number(value) === 1
                ? tag('启用','#e8f7ee','#18a058')
                : tag('禁用','#f2f3f5','#909399')
        },
        { key: 'tslastrun', title: '上次执行', width: '170px', render: (value) => fmtTime(value)},
        { key: 'tsnextrun', title: '下次执行', width: '170px', render: (value) => fmtTime(value)},
        {
            title: '操作',
            width: '170px',
            render: (value,row) => {
                const showEdit = () => {
                    scheduleDrawer.title = '修改计划任务';
                    scheduleForm.reset();
                    scheduleDrawer.open = true;
                    execSelector.disabled = true;
                    scheduleForm.setValues({
                        tsid: row.tsid,
                        tsexetype: 3,
                        tsname: row.tsname ?? '',
                        tsclass: row.tsclass ?? '',
                        tstype: row.tstype ?? '',
                        tsloop: row.tsloop ?? '',
                        tspriority: row.tspriority ?? 1,
                        tsattempts: row.tsattempts ?? 1,
                        tsenabled: Number(row.tsenabled ?? 0),
                        tspayload: row.tspayload ?? '',
                        tsdescribe: row.tsdescribe ?? '',
                    });
                };
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${row.tsname}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await tablePager.delete([row.tsid]);
                        await getDataList();
                    })
                };
                return html`
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const tablePager = new TablePager(scheduleTable,schedulePager,{
        dataList:'index.php/task/master/schedule/data',
        add:'index.php/task/master/schedule/add',
        modify:'index.php/task/master/schedule/modify',
        delete:'index.php/task/master/schedule/delete',
    },columns);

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
        if(name)search.tsname = name;
        if(type)search.tstype = type;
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

    schedulePager.addEventListener('pe-change',async (e) => {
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
        tablePager.resetSearch({
            page: 1,
            limit: tablePager.getSearch().limit ?? 20,
            search: {}
        });
        await getDataList();
    });

    addBtn.addEventListener('click',() => {
        scheduleDrawer.title = '新增计划任务';
        scheduleForm.reset();
        scheduleDrawer.open = true;
        execSelector.disabled = false;
        scheduleForm.setValues({tsexetype: 1, tspriority: 1, tsattempts: 1, tsenabled: 0});
    });

    scheduleDrawer.addEventListener('pe-confirm',async () => {
        const res = await scheduleForm.validate();
        if(!res.valid)return;
        const values = scheduleForm.getValues();
        const tsid = Number(values.tsid || 0);
        delete values.tsid;
        if(tsid < 1 && !values.tsexetype)
        {
            Pe.utils.error('请选择执行方式');
            return false;
        }
        values.tsexetype = Number(values.tsexetype || 1);
        values.tspriority = Number(values.tspriority || 1);
        values.tsattempts = Number(values.tsattempts || 1);
        values.tsenabled = Number(values.tsenabled ?? 0);
        values.tstype = String(values.tstype || 'default').trim() || 'default';
        values.tspayload = String(values.tspayload || '').trim() || '{}';
        await Pe.utils.withMessage(async () => {
            if(tsid > 0)
            {
                values.tsid = tsid;
                await tablePager.modify(values);
            }
            else
            {
                await tablePager.add(values);
                tablePager.setSearch({page: 1});
            }
            await getDataList();
            scheduleDrawer.open = false;
        })
    });

    delBtn.addEventListener('click',async () => {
        const ids = tablePager.getSelectedKeys();
        if(ids.length < 1)
        {
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 条记录吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await tablePager.delete(ids);
            await getDataList();
            tablePager.clearSelectedKeys();
        })
    });
})
{/block}
</script>
