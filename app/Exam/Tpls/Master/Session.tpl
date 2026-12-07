{extends file="LayOut"}

{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"考场管理","href":"index.php/exam/master/basic"},{"label":"考试监控"}]'></pe-breadcrumb>
    </pe-card>

    <pe-card title="考试监控" hoverable>
        <div style="padding:10px 14px;margin:0 0 12px;border-left:3px solid var(--pe-color-primary,#4f46e5);background:var(--pe-bg-hover,#f9fafb);font-size:13px;color:var(--pe-text-secondary,#6b7280);">本界面仅显示正在考试的正式考试会话</div>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="passportInput" placeholder="考生考号" style="width:190px;"></pe-input>
            <pe-button id="searchBtn" type="primary">搜索</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
        </div>
        <pe-table id="sessionTable" row-key="esid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination id="sessionPager" current="1" page-size="20" total="0" show-total show-size-changer show-quick-jumper></pe-pagination>
        </div>
    </pe-card>
{/block}

<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'

Pe.dom.ready(async function(){
    layOutInit('basic');
    const basicId = Number(new URLSearchParams(location.search).get('basicId') ?? 0);
    const passportInput = document.getElementById('passportInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const sessionTable = document.getElementById('sessionTable');
    const sessionPager = document.getElementById('sessionPager');

    if(!basicId){ Pe.utils.error('缺少考场参数，请从考场管理页进入'); return; }

    const showNotOpen = () => { Pe.utils.error('稳定起见暂不开放'); };

    const forceSubmit = async (row) => {
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: '强制收卷可能导致分数偏低，确定要收卷吗？',
        });
        if(!ok) return;
        await Pe.utils.withMessage(async () => {
            const res = await $tablePager.fetch('index.php/exam/master/session/force', {sessionid: row.examsessionid});
            Pe.utils.success('已强制交卷' + (res && res.ehid ? '，试卷编号：' + res.ehid : ''));
            await getDataList();
        });
    };

    const columns = [
        { key:'esid', title:'ID', width:'80px' },
        { key:'examsession', title:'试卷名称' },
        { key:'examsessionpassport', title:'考生考号', width:'180px' },
        { key:'examsessionstarttime', title:'开考时间', width:'180px' },
        { key:'examsessionip', title:'IP', width:'150px' },
        { key:'examsessionclient', title:'客户端环境', width:'240px' },
        { title:'操作', width:'210px', render:(value,row) => html`
            <pe-button type="primary" size="sm" @click=${() => forceSubmit(row)}>强制交卷</pe-button>
            <pe-button type="danger" size="sm" @click=${showNotOpen}>删除试卷</pe-button>
        ` },
    ];

    const $tablePager = new TablePager(sessionTable, sessionPager, {
        dataList:'index.php/exam/master/session/data',
    }, columns);

    const getDataList = async () => {
        Pe.utils.showLoading('正在加载……');
        try{
            await $tablePager.getDataList();
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const buildSearch = () => {
        const search = {};
        const passport = String(passportInput.value ?? '').trim();
        if(passport) search.passport = passport;
        return { page:1, limit:$tablePager.getSearch().limit ?? 20, basicId, search };
    };

    $tablePager.resetSearch(buildSearch());
    await getDataList();

    const doSearch = async () => {
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    };

    sessionPager.addEventListener('pe-change', async (e) => {
        $tablePager.setSearch({page:e.detail.current, limit:e.detail.pageSize});
        await getDataList();
    });

    searchBtn.addEventListener('click', doSearch);
    passportInput.addEventListener('keydown', (e) => {
        if(e.key === 'Enter') doSearch();
    });
    resetBtn.addEventListener('click', async () => {
        passportInput.value = '';
        await doSearch();
    });
});
{/block}
</script>
