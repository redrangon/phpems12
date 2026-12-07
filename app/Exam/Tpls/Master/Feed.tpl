{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"错题反馈"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="错题反馈" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="questionIdInput" placeholder="输入试题ID" style="width:180px;"></pe-input>
            <pe-select id="statusFilter" placeholder="按状态筛选" clearable style="width:140px;"></pe-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="signBtn" type="primary">标记已处理</pe-button>
            <pe-button id="delFeedBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="feedTable" selectable row-key="fbid" empty-text="暂无反馈数据"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="feedPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('feed');
    const feedTable = document.getElementById('feedTable');
    const feedPager = document.getElementById('feedPager');
    const questionIdInput = document.getElementById('questionIdInput');
    const statusFilter = document.getElementById('statusFilter');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const signBtn = document.getElementById('signBtn');
    const delFeedBtn = document.getElementById('delFeedBtn');
    statusFilter.options = [
        { label: '未处理', value: 0 },
        { label: '已处理', value: 1 }
    ];
    const columns = [
        { key: 'fbid', title: '编号', width: '80px'},
        { key: 'fbquestionid', title: '试题ID', width: '100px'},
        { key: 'fbtype', title: '反馈类型', width: '120px'},
        {
            key: 'fbcontent',
            title: '反馈内容',
            render: (value) => html`<div title=${String(value ?? '')} style="max-width:320px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${value}</div>`
        },
        {
            key: 'fbusername',
            title: '反馈用户',
            width: '140px',
            render: (value,row) => value || `用户${row.fbuserid}`
        },
        { key: 'fbtime', title: '反馈时间', width: '170px'},
        {
            key: 'fbstatus',
            title: '状态',
            width: '100px',
            render: (value) => Number(value) === 1
                ? html`<span style="color:var(--pe-color-success,#67c23a)">已处理</span>`
                : html`<span style="color:var(--pe-color-warning,#e6a23c)">未处理</span>`
        },
        {
            key: 'fbdoneusername',
            title: '处理人',
            width: '140px',
            render: (value,row) => value || (row.fbdoneuserid ? `用户${row.fbdoneuserid}` : '')
        },
        { key: 'fbdonetime', title: '处理时间', width: '170px'},
        {
            title: '操作',
            width: '180px',
            render: (value,row) => {
                const doSign = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: '确定将该条反馈标记为已处理吗？',
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.fetch('index.php/exam/master/feed/sign',{ids:[row.fbid]});
                        await getDataList();
                    })
                }
                const doDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除编号为 ${row.fbid} 的反馈吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.fbid]);
                        await getDataList();
                    })
                }
                return html`
                    ${Number(row.fbstatus) === 1
                        ? html`<pe-button size="sm" disabled>已处理</pe-button>`
                        : html`<pe-button type="primary" size="sm" @click=${doSign}>标记已处理</pe-button>`}
                    <pe-button type="danger" size="sm" @click=${doDel}>删除</pe-button>
                `;
            },
        },
    ];
    const $tablePager = new TablePager(feedTable,feedPager,{
        dataList:'index.php/exam/master/feed/data',
        delete:'index.php/exam/master/feed/delete',
    },columns);

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        try{
            await $tablePager.getDataList();
        }finally{
            Pe.utils.hideLoading();
        }
    };
    await getDataList();
    feedPager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    const doSearch = async () => {
        const fbquestionid = String(questionIdInput.value ?? '').trim();
        const fbstatus = statusFilter.value;
        $tablePager.resetSearch({
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            search: {
                fbquestionid,
                fbstatus: fbstatus === '' || fbstatus === null || fbstatus === undefined ? '' : fbstatus
            }
        });
        await getDataList();
    };
    searchBtn.addEventListener('click',doSearch);
    questionIdInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')doSearch();
    });
    resetBtn.addEventListener('click',async () => {
        questionIdInput.value = '';
        statusFilter.value = '';
        $tablePager.resetSearch({
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            search: {}
        });
        await getDataList();
    });
    signBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要将选中的 ${ids.length} 条反馈标记为已处理吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/exam/master/feed/sign',{ids});
            await getDataList();
            $tablePager.clearSelectedKeys();
        })
    })
    delFeedBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 条反馈吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await getDataList();
            $tablePager.clearSelectedKeys();
        })
    })
})
{/block}
</script>
