{extends file="LayOut"}

{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"考场管理","href":"index.php/exam/master/basic"},{"label":"成绩管理"}]'></pe-breadcrumb>
    </pe-card>

    <pe-card title="{$basic.basic}" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <span style="font-size:13px;color:var(--pe-text-color-secondary,#909399);margin-right:8px;">成绩管理</span>
            <pe-input id="passportInput" placeholder="身份证号" style="width:190px;"></pe-input>
            <pe-input id="startDateInput" type="date" placeholder="开始日期" style="width:170px;"></pe-input>
            <pe-input id="endDateInput" type="date" placeholder="结束日期" style="width:170px;"></pe-input>
            <pe-input id="minScoreInput" type="number" placeholder="最低分" style="width:110px;"></pe-input>
            <pe-input id="maxScoreInput" type="number" placeholder="最高分" style="width:110px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="exportBtn" type="primary">导出成绩</pe-button>
        </div>
        <pe-table id="historyTable" row-key="ehid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination id="historyPager" current="1" page-size="20" total="0" show-total show-size-changer show-quick-jumper></pe-pagination>
        </div>
    </pe-card>

    <pe-drawer id="revoke-drawer" title="撤销成绩" placement="right" width="480px">
        <pe-form id="revoke-form">
            <pe-textarea label="撤销原因" label-position="left" label-width="90px" placeholder="请输入撤销原因" name="reason" rules="required" required></pe-textarea>
            <input type="hidden" name="ehId" />
        </pe-form>
    </pe-drawer>
{/block}

<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
import request from './resources/components/core/pe-request.js'

Pe.dom.ready(async function(){
    layOutInit('basic');
    const basicId = Number(new URLSearchParams(location.search).get('basicId') ?? 0);
    const passportInput = document.getElementById('passportInput');
    const startDateInput = document.getElementById('startDateInput');
    const endDateInput = document.getElementById('endDateInput');
    const minScoreInput = document.getElementById('minScoreInput');
    const maxScoreInput = document.getElementById('maxScoreInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const exportBtn = document.getElementById('exportBtn');
    const historyTable = document.getElementById('historyTable');
    const historyPager = document.getElementById('historyPager');
    const revokeDrawer = document.getElementById('revoke-drawer');
    const revokeForm = document.getElementById('revoke-form');

    if(!basicId){ Pe.utils.error('缺少考场参数，请从考场管理页进入'); return; }

    const showRevoke = (row) => {
        if(Number(row.ehneedresit) === 1){ Pe.utils.error('该成绩已作废'); return; }
        revokeForm.reset();
        revokeForm.setValues({ ehId: row.ehid });
        revokeDrawer.open = true;
    };

    const columns = [
        { key:'ehid', title:'编号', width:'80px' },
        { key:'mname', title:'姓名', width:'110px' },
        { key:'ehpassport', title:'身份证号', width:'180px' },
        { key:'ehexam', title:'考试名称', width:'220px' },
        { key:'ehscore', title:'得分', width:'90px' },
        { key:'ehstarttime', title:'开始时间', width:'170px' },
        { key:'timeText', title:'用时', width:'110px' },
        { key:'ehneedresit', title:'状态', width:'90px', render:(value) => Number(value) === 1
            ? html`<span style="color:var(--pe-color-danger,#ef4444);">作废</span>`
            : html`<span style="color:var(--pe-color-success,#16a34a);">正常</span>` },
        { title:'操作', width:'110px', render:(value,row) => Number(row.ehneedresit) === 1
            ? html`<span style="font-size:12px;color:var(--pe-text-color-secondary,#909399);">已作废</span>`
            : html`<pe-button type="danger" size="sm" @click=${() => showRevoke(row)}>撤销</pe-button>` }
    ];

    const $tablePager = new TablePager(historyTable,historyPager,{
        dataList:'index.php/exam/master/history/data',
    },columns);

    const getDataList = async () => {
        Pe.utils.showLoading('正在加载……');
        try{
            await $tablePager.getDataList();
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const buildSearch = (extra = {}) => {
        const search = {};
        const passport = String(passportInput.value ?? '').trim();
        const startDate = String(startDateInput.value ?? '').trim();
        const endDate = String(endDateInput.value ?? '').trim();
        const minScore = String(minScoreInput.value ?? '').trim();
        const maxScore = String(maxScoreInput.value ?? '').trim();
        if(passport) search.ehpassport = passport;
        if(startDate || endDate) search.range = [startDate, endDate];
        if(minScore) search.minscore = minScore;
        if(maxScore) search.maxscore = maxScore;
        return { page:1, limit:$tablePager.getSearch().limit ?? 20, basicId, search, ...extra };
    };

    $tablePager.resetSearch(buildSearch());
    await getDataList();

    const doSearch = async () => {
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    };

    historyPager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({ page:e.detail.current, limit:e.detail.pageSize });
        await getDataList();
    });

    searchBtn.addEventListener('click',doSearch);
    passportInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter') doSearch();
    });

    resetBtn.addEventListener('click',async () => {
        passportInput.value = '';
        startDateInput.value = '';
        endDateInput.value = '';
        minScoreInput.value = '';
        maxScoreInput.value = '';
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    });

    revokeDrawer.addEventListener('pe-confirm',async () => {
        const res = await revokeForm.validate();
        if(!res.valid) return;
        const values = revokeForm.getValues();
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/exam/master/history/delete',{
                ehId: values.ehId,
                reason: values.reason,
            });
            revokeDrawer.open = false;
            await getDataList();
        });
    });

    exportBtn.addEventListener('click',async () => {
        const search = buildSearch().search;
        Pe.utils.showLoading('正在导出……');
        try{
            const blob = await request.post('index.php/exam/master/history/export',
                { basicId, search },
                { responseType: 'blob', silent: true }
            );
            const url = URL.createObjectURL(blob);
            const link = document.createElement('a');
            link.href = url;
            link.download = '考试记录.xlsx';
            document.body.appendChild(link);
            link.click();
            document.body.removeChild(link);
            URL.revokeObjectURL(url);
        }catch(e){
            Pe.utils.error(e?.message || '导出失败');
        }finally{
            Pe.utils.hideLoading();
        }
    });
})
{/block}
</script>
