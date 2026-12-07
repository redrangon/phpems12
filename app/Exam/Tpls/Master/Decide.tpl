{extends file="LayOut"}

{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"考场管理","href":"index.php/exam/master/basic"},{"label":"试卷批改"}]'></pe-breadcrumb>
    </pe-card>

    <pe-card title="试卷批改" hoverable>
        <div style="padding:10px 14px;margin:0 0 12px;border-left:3px solid var(--pe-color-primary,#4f46e5);background:var(--pe-bg-hover,#f9fafb);font-size:13px;color:var(--pe-text-secondary,#6b7280);">仅显示待批改（含主观题）的试卷；客观题已由系统自动计分。</div>
        <pe-table id="decideTable" row-key="ehid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination id="decidePager" current="1" page-size="20" total="0" show-total show-size-changer show-quick-jumper></pe-pagination>
        </div>
    </pe-card>

    <pe-drawer id="decideDrawer" title="评分" placement="right" width="800px">
        <div id="decideBody" style="padding:4px 8px 24px;"></div>
    </pe-drawer>
{/block}

<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'

Pe.dom.ready(async function(){
    layOutInit('basic');
    const basicId = Number(new URLSearchParams(location.search).get('basicId') ?? 0);
    const decideTable = document.getElementById('decideTable');
    const decidePager = document.getElementById('decidePager');
    const decideDrawer = document.getElementById('decideDrawer');
    const decideBody = document.getElementById('decideBody');

    if(!basicId){ Pe.utils.error('缺少考场参数，请从考场管理页进入'); return; }

    let questionTypes = {};
    let currentEhId = 0;
    let currentQuestions = [];
    let currentAnswers = {};

    const columns = [
        { key:'ehid', title:'ID', width:'80px' },
        { key:'ehexam', title:'试卷名称' },
        { key:'ehpassport', title:'考生考号', width:'180px' },
        { key:'typeName', title:'类型', width:'110px' },
        { key:'ehstarttime', title:'开考时间', width:'170px' },
        { key:'ehtime', title:'耗时（秒）', width:'110px' },
        { title:'操作', width:'90px', render:(value,row) => html`
            <pe-button type="primary" size="sm" @click=${() => showDecide(row.ehid)}>评分</pe-button>
        ` },
    ];

    const $tablePager = new TablePager(decideTable, decidePager, {
        dataList:'index.php/exam/master/decide/data',
    }, columns);

    const getDataList = async () => {
        Pe.utils.showLoading('正在加载……');
        try{
            await $tablePager.getDataList();
        }finally{
            Pe.utils.hideLoading();
        }
    };

    // 不传 search：Decide.php::Data 里 search 非空会调用未定义的 buildSearchQuery（会 500），
    // 且待批改条件 ehstatus=0 后端已硬编码
    const buildSearch = () => ({
        page: 1,
        limit: $tablePager.getSearch().limit ?? 20,
        basicId,
    });

    const askAi = async (question, maxScore, answer) => {
        if(!answer){
            await Pe.utils.confirm({ title:'分析结果', content:'本题未做答，建议分数：0分', cancelText:'关闭' });
            return;
        }
        Pe.utils.showLoading('AI 分析中……');
        let text = '';
        try{
            const data = await peRequest.post('index.php/exam/master/decide/ai', {
                parent: question.parent ?? null,
                question: question.question,
                questionanswer: question.questionanswer,
                answer: answer,
                maxscore: maxScore,
            });
            text = Array.isArray(data) ? data.join('') : String(data ?? '');
        }catch(e){
            Pe.utils.hideLoading();
            Pe.utils.error(e.message || 'AI 分析失败');
            return;
        }
        Pe.utils.hideLoading();
        const ok = await Pe.utils.confirm({
            title:'分析结果',
            content: text,
            cancelText:'关闭',
            okText:'采纳建议',
            width:'560px',
        });
        if(!ok) return;
        const m = text.match(/得分为[:：]\s*([0-9]+(?:\.[0-9]+)?)/);
        if(!m) return;
        const score = Math.min(Number(m[1]), Number(maxScore ?? 0));
        if(!(score >= 0)) return;
        const input = decideBody.querySelector(`[name="score_${question.questionid}"]`);
        if(input) input.value = String(score);
    };

    const renderScoreCard = (question, index, maxScore, userAnswer) => {
        const qid = question.questionid;
        return `
        <div style="border:1px solid var(--pe-border-color,#e5e7eb);border-radius:8px;padding:14px 16px;margin:0 0 14px;">
            <div style="font-weight:600;margin:0 0 8px;">第${index + 1}题（本题满分：${maxScore}分）</div>
            ${question.parent ? `<div style="padding:8px 10px;margin:0 0 8px;background:var(--pe-bg-active,#f3f4f6);border-radius:6px;font-size:14px;line-height:2;">${question.parent}</div>` : ''}
            <div style="font-size:16px;line-height:2;padding:4px 0 12px 0;">${question.question}</div>
            <div style="font-size:13px;color:var(--pe-text-secondary,#6b7280);margin:0 0 4px;">标准答案：</div>
            <div style="font-size:14px;line-height:2;padding:0 0 10px 0;border-bottom:1px dashed var(--pe-border-color,#e5e7eb);">${question.questionanswer ?? ''}</div>
            <div style="font-size:13px;color:var(--pe-text-secondary,#6b7280);margin:10px 0 4px;">考生答案：</div>
            <div style="font-size:14px;line-height:2;padding:0 0 10px 0;border-bottom:1px dashed var(--pe-border-color,#e5e7eb);">${userAnswer ?? '<span style="color:var(--pe-text-disabled,#9ca3af);">（未作答）</span>'}</div>
            <div style="display:flex;align-items:center;gap:10px;margin-top:12px;">
                <span style="font-size:13px;color:var(--pe-text-secondary,#6b7280);white-space:nowrap;">评分：</span>
                <input type="number" name="score_${qid}" min="0" max="${maxScore}" step="0.5"
                       placeholder="本题满分${maxScore}分,请填写分数" data-max="${maxScore}"
                       style="flex:1;height:36px;padding:0 10px;border:1px solid var(--pe-border-color,#e5e7eb);border-radius:6px;font-size:14px;color:var(--pe-text-color,#1f2937);"/>
                <pe-button class="ai-btn" data-qid="${qid}" type="primary" size="sm">AI建议</pe-button>
            </div>
        </div>`;
    };

    const showDecide = async (ehid) => {
        let detail;
        Pe.utils.showLoading('正在加载试卷……');
        try{
            detail = await peRequest.post('index.php/exam/master/decide/detail', {ehId: ehid});
        }catch(e){
            Pe.utils.error(e.message || '加载试卷详情失败');
            return;
        }finally{
            Pe.utils.hideLoading();
        }

        currentEhId = detail.ehid ?? ehid;
        const d = detail.detail ?? {};
        const setting = d.ehdsetting ?? {};
        const maxScores = setting.questionScore ?? {};
        currentAnswers = d.ehdanswer ?? {};
        const grouped = d.ehdquestion ?? {};

        const flat = [];
        Object.values(grouped).forEach((list) => {
            if(Array.isArray(list)) flat.push(...list);
        });
        // 仅主观题（questsort === 1）需人工评分，与 Vue 版一致
        currentQuestions = flat.filter((q) => Number(questionTypes[q.questiontype]?.questsort) === 1);

        if(currentQuestions.length === 0){
            Pe.utils.error('本试卷没有需要人工评分的主观题');
            return;
        }

        decideBody.innerHTML = currentQuestions.map((question, index) =>
            renderScoreCard(
                question,
                index,
                maxScores[question.questionid] ?? 0,
                currentAnswers[question.questionid] ?? null
            )
        ).join('');

        decideDrawer.open = true;
    };

    decideBody.addEventListener('click', (e) => {
        const btn = e.target.closest('.ai-btn');
        if(!btn) return;
        const qid = btn.dataset.qid;
        const question = currentQuestions.find((q) => String(q.questionid) === String(qid));
        if(!question) return;
        const maxScore = decideBody.querySelector(`[name="score_${qid}"]`)?.dataset?.max ?? 0;
        askAi(question, maxScore, currentAnswers[question.questionid]);
    });

    decideDrawer.addEventListener('pe-confirm', async () => {
        const examScore = {};
        const inputs = Array.from(decideBody.querySelectorAll('input[type="number"]'));
        for(const input of inputs){
            const qid = input.name.replace('score_', '');
            const raw = String(input.value ?? '').trim();
            if(raw === ''){ Pe.utils.error('请为所有题目填写分数'); return; }
            const max = Number(input.dataset.max ?? 0);
            let score = Number(raw);
            if(isNaN(score) || score < 0){ Pe.utils.error('分数格式不正确'); return; }
            if(score > max) score = max;
            examScore[qid] = score;
        }
        if(Object.keys(examScore).length === 0) return;
        decideDrawer.open = false;
        await Pe.utils.withMessage(async () => {
            await peRequest.post('index.php/exam/master/decide/decide', {ehid: currentEhId, examScore});
            Pe.utils.success('评分已保存');
            await getDataList();
        });
    });

    const init = async () => {
        try{
            questionTypes = await peRequest.post('index.php/exam/master/questype/all', {}) ?? {};
        }catch(e){
            Pe.utils.error(e.message || '加载题型失败');
            return;
        }
        $tablePager.resetSearch(buildSearch());
        await getDataList();
        decidePager.addEventListener('pe-change', async (e) => {
            $tablePager.setSearch({page:e.detail.current, limit:e.detail.pageSize});
            await getDataList();
        });
    };

    await init();
});
{/block}
</script>
