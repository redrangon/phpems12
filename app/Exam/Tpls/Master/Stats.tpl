{extends file="LayOut"}

{block name="masterContent"}

<div id="examStats">
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"统计中心"}]'></pe-breadcrumb>
    </pe-card>

    <pe-card thin>
        <div class="stats-toolbar">
            <pe-select id="basicSelect" placeholder="全部考场" style="width:190px;" clearable filterable></pe-select>
            <pe-select id="subjectSelect" placeholder="全部科目" style="width:160px;" clearable></pe-select>
            <pe-select id="typeSelect" placeholder="全部题型" style="width:150px;" clearable></pe-select>
            <pe-input id="keywordInput" placeholder="题干/知识点关键字" style="width:190px;"></pe-input>
            <pe-input id="startDateInput" type="date" placeholder="开始日期" style="width:165px;"></pe-input>
            <pe-input id="endDateInput" type="date" placeholder="结束日期" style="width:165px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="lowSampleBtn">显示样本不足</pe-button>
        </div>
        <div class="stats-note">
            题目、知识点、题型榜单使用练习累计数据（错误率 = 累计错误次数 / 累计作答次数），正式考试只用于分数趋势和通过率。低于 30 次作答的记录默认不进入主榜；统计范围随上方筛选条件变化。
        </div>
    </pe-card>

    <div class="stats-overview">
        <div class="stat-card accent">
            <div class="stat-label">练习累计作答</div>
            <div class="stat-value" id="practiceAttempts">0</div>
            <div class="stat-sub">正确率 <span id="practiceAccuracy">0%</span> · 错误率 <span id="practiceWrongRate">0%</span></div>
        </div>
        <div class="stat-card">
            <div class="stat-label">练习用户 / 题目</div>
            <div class="stat-value" id="practiceUsers">0</div>
            <div class="stat-sub">覆盖题目 <span id="practiceQuestions">0</span> 道</div>
        </div>
        <div class="stat-card success">
            <div class="stat-label">正式考试场次</div>
            <div class="stat-value" id="formalCount">0</div>
            <div class="stat-sub">平均分 <span id="formalAvg">0</span> · 最高分 <span id="formalMax">0</span></div>
        </div>
        <div class="stat-card">
            <div class="stat-label">正式考试通过率</div>
            <div class="stat-value" id="formalPassRate">0%</div>
            <div class="stat-sub">通过 <span id="formalPassCount">0</span> 场</div>
        </div>
        <div class="stat-card danger">
            <div class="stat-label">待复习题目</div>
            <div class="stat-value" id="reviewDue">0</div>
            <div class="stat-sub">复习记录 <span id="reviewCount">0</span> 条 · 用户 <span id="reviewUsers">0</span> 人</div>
        </div>
        <div class="stat-card">
            <div class="stat-label">样本门槛</div>
            <div class="stat-value">30</div>
            <div class="stat-sub">低于 30 次作答只作为样本不足，不进入榜单</div>
        </div>
    </div>

    <pe-card thin class="stats-table-card">
        <pe-tabs id="statsTabs" active-key="question" class="stats-tabs">
            <pe-tab-pane key="question" label="题目错误榜">
                <pe-table id="questionTable" row-key="eanswerquestionid"></pe-table>
                <div style="padding:10px 0;">
                    <pe-pagination id="questionPager" current="1" page-size="20" total="0" show-total show-size-changer></pe-pagination>
                </div>
            </pe-tab-pane>

            <pe-tab-pane key="point" label="知识点">
                <pe-table id="pointTable" row-key="eanswerpointid"></pe-table>
                <div style="padding:10px 0;">
                    <pe-pagination id="pointPager" current="1" page-size="20" total="0" show-total show-size-changer></pe-pagination>
                </div>
            </pe-tab-pane>

            <pe-tab-pane key="type" label="题型分析">
                <pe-table id="typeTable" row-key="questiontype"></pe-table>
                <div style="padding:10px 0;">
                    <pe-pagination id="typePager" current="1" page-size="20" total="0" show-total show-size-changer></pe-pagination>
                </div>
            </pe-tab-pane>

            <pe-tab-pane key="user" label="用户画像">
                <pe-table id="userTable" row-key="userId"></pe-table>
                <div style="padding:10px 0;">
                    <pe-pagination id="userPager" current="1" page-size="20" total="0" show-total show-size-changer></pe-pagination>
                </div>
            </pe-tab-pane>

            <pe-tab-pane key="trend" label="分数趋势">
                <div class="trend-wrap">
                    <div class="trend-chart">
                        <div style="font-size:13px;color:var(--pe-text-color-secondary,#909399);margin-bottom:6px;">按考试日期汇总的平均分</div>
                        <div id="trendBars" class="trend-bars"></div>
                    </div>
                    <div>
                        <div class="stats-overview" style="grid-template-columns:repeat(3,minmax(0,1fr));margin-bottom:0;" id="trendSummary"></div>
                    </div>
                </div>
                <div class="section-caption">最近正式考试明细</div>
                <pe-table id="trendTable" row-key="ehid"></pe-table>
            </pe-tab-pane>

            <pe-tab-pane key="review" label="错题与复习">
                <pe-table id="reviewTable" row-key="reviewid"></pe-table>
                <div style="padding:10px 0;">
                    <pe-pagination id="reviewPager" current="1" page-size="20" total="0" show-total show-size-changer></pe-pagination>
                </div>
            </pe-tab-pane>
        </pe-tabs>
    </pe-card>

    <pe-drawer id="userDrawer" title="用户画像" placement="right" width="560px">
        <div id="userDetail"></div>
        <div slot="footer" class="stats-drawer-actions">
            <button type="button" class="stats-drawer-close">关闭</button>
        </div>
    </pe-drawer>
</div>
{/block}

<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
import request from './resources/components/core/pe-request.js'
import {render} from 'lit'

Pe.dom.ready(async function(){
    layOutInit('stats');

    const basicSelect = document.getElementById('basicSelect');
    const subjectSelect = document.getElementById('subjectSelect');
    const typeSelect = document.getElementById('typeSelect');
    const keywordInput = document.getElementById('keywordInput');
    const startDateInput = document.getElementById('startDateInput');
    const endDateInput = document.getElementById('endDateInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const lowSampleBtn = document.getElementById('lowSampleBtn');
    const statsTabs = document.getElementById('statsTabs');
    const userDrawer = document.getElementById('userDrawer');
    const closeStatsDrawer = () => {
        userDrawer.open = false;
    };
    document.querySelector('#userDrawer .stats-drawer-close')?.addEventListener('click', closeStatsDrawer);
    const userDetail = document.getElementById('userDetail');
    const trendBars = document.getElementById('trendBars');
    const trendSummary = document.getElementById('trendSummary');
    const trendTable = document.getElementById('trendTable');

    const pct = (value) => `${Number(value ?? 0).toFixed(1)}%`;
    const fmtTime = (value) => {
        const number = Number(value ?? 0);
        if(!number) return '—';
        const date = new Date(number * 1000);
        const pad = (n) => String(n).padStart(2, '0');
        return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}`;
    };
    const ratePill = (value, invert = false) => {
        const number = Number(value ?? 0);
        const cls = invert
            ? (number >= 60 ? 'bad' : (number >= 30 ? 'mid' : 'ok'))
            : (number >= 80 ? 'ok' : (number >= 60 ? 'mid' : 'bad'));
        return html`<span class="rate-pill ${cls}">${number.toFixed(1)}%</span>`;
    };
    const attemptsCell = (value, row) => html`
        ${Number(value ?? 0).toLocaleString()}
        ${Number(row?.sampleEnough ?? 1) === 0 ? html`<span class="rate-pill mid" style="margin-left:6px;">样本不足</span>` : ''}
    `;
    const text = (value, max = 90) => {
        const str = String(value ?? '').trim();
        return str.length > max ? `${str.slice(0, max)}…` : (str || '—');
    };

    const optionValue = (select) => Number(select.value ?? 0) || 0;
    let includeLow = false;
    const readFilters = () => {
        const filters = {};
        const basicId = optionValue(basicSelect);
        const subjectId = optionValue(subjectSelect);
        const typeId = optionValue(typeSelect);
        const keyword = String(keywordInput.value ?? '').trim();
        const start = String(startDateInput.value ?? '').trim();
        const end = String(endDateInput.value ?? '').trim();
        if(basicId) filters.basicId = basicId;
        if(subjectId) filters.subjectId = subjectId;
        if(typeId) filters.typeId = typeId;
        if(keyword) filters.keyword = keyword;
        if(start || end) filters.range = [start, end];
        if(includeLow) filters.includeLow = 1;
        return filters;
    };
    const pageSearch = (pager, page = 1) => ({
        ...readFilters(),
        page,
        limit: pager.getSearch().limit ?? 20,
    });

    const questionColumns = [
        {key:'question', title:'题目', minWidth:'300px', render:(value) => html`<div class="table-question">${text(value, 100)}</div>`},
        {key:'typeName', title:'题型', width:'110px'},
        {key:'attempts', title:'作答次数', width:'120px', render:(value,row) => attemptsCell(value,row)},
        {key:'wrong', title:'错误次数', width:'90px'},
        {key:'accuracy', title:'正确率', width:'90px', render:(value) => ratePill(value)},
        {key:'wrongRate', title:'错误率', width:'90px', render:(value) => ratePill(value, true)},
    ];
    const pointColumns = [
        {key:'point', title:'知识点', minWidth:'220px'},
        {key:'questions', title:'题目数', width:'85px'},
        {key:'attempts', title:'作答次数', width:'120px', render:(value,row) => attemptsCell(value,row)},
        {key:'wrong', title:'错误次数', width:'90px'},
        {key:'accuracy', title:'正确率', width:'90px', render:(value) => ratePill(value)},
        {key:'wrongRate', title:'错误率', width:'90px', render:(value) => ratePill(value, true)},
    ];
    const typeColumns = [
        {key:'typeName', title:'题型', width:'140px'},
        {key:'questions', title:'题目数', width:'85px'},
        {key:'attempts', title:'作答次数', width:'120px', render:(value,row) => attemptsCell(value,row)},
        {key:'wrong', title:'错误次数', width:'90px'},
        {key:'accuracy', title:'正确率', width:'90px', render:(value) => ratePill(value)},
        {key:'wrongRate', title:'错误率', width:'90px', render:(value) => ratePill(value, true)},
    ];
    const userColumns = [
        {key:'username', title:'用户', minWidth:'170px'},
        {key:'groupName', title:'用户组', width:'120px'},
        {key:'attempts', title:'作答次数', width:'120px', render:(value,row) => attemptsCell(value,row)},
        {key:'questions', title:'题目数', width:'80px'},
        {key:'accuracy', title:'正确率', width:'90px', render:(value) => ratePill(value)},
        {key:'lasttime', title:'最近作答', width:'150px', render:(value) => fmtTime(value)},
        {title:'操作', width:'80px', render:(value, row) => html`<pe-button type="primary" size="sm" @click=${() => showUser(row)}>画像</pe-button>`},
    ];
    const trendColumns = [
        {key:'date', title:'时间', width:'150px'},
        {key:'exam', title:'正式考试', minWidth:'200px', render:(value) => text(value, 60)},
        {key:'avgScore', title:'得分', width:'100px'},
        {key:'passResult', title:'结果', width:'100px', render:(value) => Number(value) === 1
            ? html`<span style="color:var(--pe-color-success,#16a34a);">通过</span>`
            : html`<span style="color:var(--pe-text-color-secondary,#909399);">未通过</span>`},
    ];
    const reviewColumns = [
        {key:'username', title:'用户', width:'150px'},
        {key:'question', title:'题目', minWidth:'280px', render:(value) => html`<div class="table-question">${text(value, 100)}</div>`},
        {key:'point', title:'知识点', width:'160px'},
        {key:'stage', title:'阶段', width:'80px', render:(value) => `第 ${Number(value ?? 0) + 1} 阶段`},
        {key:'wrongcount', title:'累计错误', width:'90px'},
        {key:'nexttime', title:'下次复习', width:'150px', render:(value) => fmtTime(value)},
        {key:'overdue', title:'状态', width:'80px', render:(value) => Number(value) === 1
            ? html`<span style="color:var(--pe-color-danger,#ef4444);">待复习</span>`
            : html`<span style="color:var(--pe-text-color-secondary,#909399);">已排期</span>`},
    ];

    const questionTP = new TablePager(document.getElementById('questionTable'), document.getElementById('questionPager'), {dataList:'index.php/exam/master/stats/questions'}, questionColumns);
    const pointTP = new TablePager(document.getElementById('pointTable'), document.getElementById('pointPager'), {dataList:'index.php/exam/master/stats/points'}, pointColumns);
    const typeTP = new TablePager(document.getElementById('typeTable'), document.getElementById('typePager'), {dataList:'index.php/exam/master/stats/types'}, typeColumns);
    const userTP = new TablePager(document.getElementById('userTable'), document.getElementById('userPager'), {dataList:'index.php/exam/master/stats/users'}, userColumns);
    const reviewTP = new TablePager(document.getElementById('reviewTable'), document.getElementById('reviewPager'), {dataList:'index.php/exam/master/stats/reviews'}, reviewColumns);

    [questionTP, pointTP, typeTP, userTP, reviewTP].forEach((pager) => pager.setSearch({limit: 20}));

    const loadFilters = async() => {
        try{
            const data = await request.post('index.php/exam/master/stats/filters', {});
            basicSelect.options = (data?.basics ?? []).map((row) => ({
                label: String(row.basic ?? `考场 ${row.basicid}`),
                value: Number(row.basicid ?? 0),
            }));
            subjectSelect.options = (data?.subjects ?? []).map((row) => ({
                label: String(row.subject ?? `科目 ${row.subjectid}`),
                value: Number(row.subjectid ?? 0),
            }));
            typeSelect.options = (data?.types ?? []).map((row) => ({
                label: String(row.questype ?? `题型 ${row.questid}`),
                value: Number(row.questid ?? 0),
            }));
        }catch(e){
            Pe.utils.error(e?.message || '筛选条件加载失败');
        }
    };

    const setMetric = (id, value) => {
        const el = document.getElementById(id);
        if(el) el.textContent = String(value ?? '—');
    };

    const loadOverview = async() => {
        const data = await request.post('index.php/exam/master/stats/overview', readFilters());
        const practice = data?.practice ?? {};
        const formal = data?.formal ?? {};
        const review = data?.review ?? {};
        setMetric('practiceAttempts', Number(practice.attempts ?? 0).toLocaleString());
        setMetric('practiceAccuracy', pct(practice.accuracy));
        setMetric('practiceWrongRate', pct(practice.wrongRate));
        setMetric('practiceUsers', Number(practice.users ?? 0).toLocaleString());
        setMetric('practiceQuestions', Number(practice.questions ?? 0).toLocaleString());
        setMetric('formalCount', Number(formal.count ?? 0).toLocaleString());
        setMetric('formalAvg', Number(formal.avgScore ?? 0).toFixed(1));
        setMetric('formalMax', Number(formal.maxScore ?? 0).toFixed(1));
        setMetric('formalPassRate', pct(formal.passRate));
        setMetric('formalPassCount', Number(formal.passCount ?? 0).toLocaleString());
        setMetric('reviewDue', Number(review.due ?? 0).toLocaleString());
        setMetric('reviewCount', Number(review.count ?? 0).toLocaleString());
        setMetric('reviewUsers', Number(review.users ?? 0).toLocaleString());
    };

    const loadTrend = async() => {
        const data = await request.post('index.php/exam/master/stats/trend', readFilters());
        const summary = data?.summary ?? {};
        render(html`
            <div class="stat-card accent">
                <div class="stat-label">正式考试场次</div>
                <div class="stat-value">${Number(summary.count ?? 0).toLocaleString()}</div>
            </div>
            <div class="stat-card success">
                <div class="stat-label">平均分</div>
                <div class="stat-value">${Number(summary.avgScore ?? 0).toFixed(1)}</div>
            </div>
            <div class="stat-card">
                <div class="stat-label">通过率</div>
                <div class="stat-value">${pct(summary.passRate)}</div>
            </div>
        `, trendSummary);

        const trend = Array.isArray(data?.trend) ? data.trend : [];
        const max = Math.max(...trend.map((item) => Number(item.avgScore ?? 0)), 1);
        render(html`
            ${trend.length ? trend.slice(-20).map((item) => html`
                <div class="trend-bar-item">
                    <div class="trend-bar-value">${Number(item.avgScore ?? 0).toFixed(1)}</div>
                    <div class="trend-bar" style=${`height:${Math.max(4, Number(item.avgScore ?? 0) / max * 128)}px`}></div>
                    <div class="trend-bar-label">${String(item.date ?? '').slice(5)}</div>
                </div>
            `) : html`<div style="color:var(--pe-text-color-secondary,#909399);font-size:13px;padding:55px 0;text-align:center;width:100%;">暂无正式考试数据</div>`}
        `, trendBars);

        trendTable.columns = trendColumns;
        trendTable.data = Array.isArray(data?.recent) ? data.recent.map((row) => ({
            ...row,
            date: fmtTime(row.time),
            avgScore: Number(row.score ?? 0).toFixed(1),
            passResult: Number(row.isPass ?? 0),
        })) : [];
    };

    const loadAllTables = async() => {
        const pagers = [questionTP, pointTP, typeTP, userTP, reviewTP];
        for(const pager of pagers) pager.resetSearch(pageSearch(pager, 1));
        await Promise.all(pagers.map((pager) => pager.getDataList()));
    };

    const refresh = async() => {
        Pe.utils.showLoading('正在加载统计……');
        try{
            await Promise.all([loadOverview(), loadTrend(), loadAllTables()]);
        }catch(e){
            Pe.utils.error(e?.message || '统计加载失败');
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const bindPager = (tablePager, pagerEl) => {
        pagerEl.addEventListener('pe-change', async(e) => {
            tablePager.setSearch({page:e.detail.current, limit:e.detail.pageSize});
            Pe.utils.showLoading('正在加载……');
            try{
                await tablePager.getDataList();
            }finally{
                Pe.utils.hideLoading();
            }
        });
    };
    bindPager(questionTP, document.getElementById('questionPager'));
    bindPager(pointTP, document.getElementById('pointPager'));
    bindPager(typeTP, document.getElementById('typePager'));
    bindPager(userTP, document.getElementById('userPager'));
    bindPager(reviewTP, document.getElementById('reviewPager'));

    const showUser = async(row) => {
        userDrawer.open = true;
        userDrawer.title = `用户画像 · ${row.username ?? ''}`;
        render(html`<div style="padding:30px;color:var(--pe-text-color-secondary,#909399);">正在加载……</div>`, userDetail);
        try{
            const data = await request.post('index.php/exam/master/stats/user', {
                id: Number(row.userId ?? 0),
                ...readFilters(),
            });
            const user = data?.user ?? {};
            const summary = data?.summary ?? {};
            const formal = data?.formal ?? {};
            const review = data?.review ?? {};
            render(html`
                <div class="profile-title">
                    <div>
                        <div class="profile-name">${user.displayName || user.username || '用户'}</div>
                        <div class="profile-meta">${user.groupName || '未分组'} · 最近登录 ${fmtTime(user.lasttime)}</div>
                    </div>
                    <pe-tag type="primary">基础版</pe-tag>
                </div>
                <div class="profile-grid">
                    <div class="mini"><span>练习作答</span><strong>${Number(summary.attempts ?? 0).toLocaleString()}</strong></div>
                    <div class="mini"><span>练习正确率</span><strong>${pct(summary.accuracy)}</strong></div>
                    <div class="mini"><span>覆盖题目</span><strong>${Number(summary.questions ?? 0).toLocaleString()}</strong></div>
                    <div class="mini"><span>最近作答</span><strong style="font-size:13px;">${fmtTime(summary.lasttime)}</strong></div>
                    <div class="mini"><span>正式考试</span><strong>${Number(formal.count ?? 0).toLocaleString()}</strong></div>
                    <div class="mini"><span>正式平均分</span><strong>${Number(formal.avgScore ?? 0).toFixed(1)}</strong></div>
                    <div class="mini"><span>复习记录</span><strong>${Number(review.count ?? 0).toLocaleString()}</strong></div>
                    <div class="mini"><span>待复习</span><strong style="color:var(--pe-color-danger,#ef4444);">${Number(review.due ?? 0).toLocaleString()}</strong></div>
                </div>

                <div class="profile-section-title">薄弱题型</div>
                ${Array.isArray(data?.weakTypes) && data.weakTypes.length ? data.weakTypes.map((item) => html`
                    <div class="weak-row">
                        <span class="name">${item.typeName || '未知题型'}</span>
                        <span class="rate">${pct(item.accuracy)} · ${Number(item.wrong ?? 0)} 次错误</span>
                    </div>
                `) : html`<div style="font-size:13px;color:var(--pe-text-color-secondary,#909399);">暂无练习数据</div>`}

                <div class="profile-section-title">薄弱知识点</div>
                ${Array.isArray(data?.weakPoints) && data.weakPoints.length ? data.weakPoints.map((item) => html`
                    <div class="weak-row">
                        <span class="name">${item.point || '未命名知识点'}</span>
                        <span class="rate">${pct(item.accuracy)} · ${Number(item.wrong ?? 0)} 次错误</span>
                    </div>
                `) : html`<div style="font-size:13px;color:var(--pe-text-color-secondary,#909399);">暂无练习数据</div>`}

                <div class="profile-section-title">最近正式考试</div>
                ${Array.isArray(data?.formalRecent) && data.formalRecent.length ? data.formalRecent.map((item) => html`
                    <div class="weak-row">
                        <span class="name">${text(item.exam, 40)}</span>
                        <span class="rate" style="color:${Number(item.isPass ?? 0) ? 'var(--pe-color-success,#16a34a)' : 'var(--pe-color-danger,#ef4444)'};">${Number(item.score ?? 0).toFixed(1)} 分 · ${fmtTime(item.time)}</span>
                    </div>
                `) : html`<div style="font-size:13px;color:var(--pe-text-color-secondary,#909399);">暂无正式考试记录</div>`}
            `, userDetail);
        }catch(e){
            render(html`<div style="padding:30px;color:var(--pe-color-danger,#ef4444);">加载失败：${String(e?.message || '未知错误')}</div>`, userDetail);
        }
    };

    searchBtn.addEventListener('click',refresh);
    keywordInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter') refresh();
    });
    lowSampleBtn.addEventListener('click',async() => {
        includeLow = !includeLow;
        lowSampleBtn.textContent = includeLow ? '只看样本充足' : '显示样本不足';
        await refresh();
    });
    resetBtn.addEventListener('click',async() => {
        basicSelect.value = '';
        subjectSelect.value = '';
        typeSelect.value = '';
        keywordInput.value = '';
        startDateInput.value = '';
        endDateInput.value = '';
        includeLow = false;
        lowSampleBtn.textContent = '显示样本不足';
        await refresh();
    });
    statsTabs.addEventListener('pe-change', (e) => {
        if(String(e.detail ?? '') === 'trend') loadTrend();
    });

    await loadFilters();
    await refresh();
})
{/block}
</script>
