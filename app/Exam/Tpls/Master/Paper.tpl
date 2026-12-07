{extends file="LayOut"}
{block name="masterContent"}
    <style>
        .paper-toolbar { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; padding-bottom: 10px; }
        .paper-config { margin-top: 12px; }
        .paper-config__item { border: 1px solid var(--pe-border-color, #e5e7eb); border-radius: 8px; padding: 12px; margin-bottom: 12px; }
        .paper-config__head { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
        .paper-config__title { font-weight: 600; color: var(--pe-text-color-primary, #303133); }
        .paper-config__grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 8px 12px; margin-top: 10px; }
        .paper-config__hint { margin-top: 8px; font-size: 12px; line-height: 1.6; color: var(--pe-text-color-secondary, #909399); }
        .paper-config__actions { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
        .paper-config__count { font-size: 12px; color: var(--pe-text-color-secondary, #909399); }
        .paper-sort { border: 1px dashed var(--pe-border-color, #dcdfe6); border-radius: 8px; padding: 10px 12px; margin-bottom: 12px; background: var(--pe-fill-color-light, #f8f9fb); }
        .paper-sort__head { display: flex; justify-content: space-between; align-items: center; gap: 10px; margin-bottom: 8px; }
        .paper-sort__title { font-weight: 600; color: var(--pe-text-color-primary, #303133); }
        .paper-sort__hint { font-size: 12px; font-weight: 400; color: var(--pe-text-color-secondary, #909399); }
        .paper-sort__list { display: flex; gap: 8px; flex-wrap: wrap; min-height: 32px; }
        .paper-sort__item { display: inline-flex; align-items: center; min-height: 30px; padding: 0 14px; border: 1px solid var(--pe-color-primary, #02756e); border-radius: 6px; background: var(--pe-color-primary, #02756e); color: #fff; font-size: 13px; cursor: grab; user-select: none; transition: border-color .15s, background-color .15s, box-shadow .15s; }
        .paper-sort__item:hover { border-color: var(--pe-color-primary-hover, #02756e); background: var(--pe-color-primary-hover, #02756e); }
        .paper-sort__item.is-dragging { opacity: .45; cursor: grabbing; }
        .paper-sort__item.is-over { border-color: var(--pe-color-primary, #02756e); background: var(--pe-color-primary-hover, #02756e); box-shadow: 0 0 0 2px var(--pe-color-primary-light, #eef2ff); }
        .paper-empty { padding: 20px; text-align: center; color: var(--pe-text-color-secondary, #909399); }
        .paper-view { margin-bottom: 16px; }
        .paper-view__title { margin: 0 0 8px 0; font-weight: 600; color: var(--pe-text-color-primary, #303133); }
        .paper-view__item { display: flex; gap: 10px; align-items: flex-start; padding: 6px 0; border-bottom: 1px dashed var(--pe-border-color, #e5e7eb); line-height: 1.6; }
        .paper-view__item:last-child { border-bottom: none; }
        .paper-view__text { flex: 1; }
        .paper-view__tag { font-size: 12px; color: var(--pe-color-primary, #4f46e5); white-space: nowrap; }
        .paper-score__sum { display: flex; justify-content: flex-end; gap: 8px; padding: 10px 0; color: var(--pe-text-color-primary, #303133); }
        .paper-score__sum strong { color: var(--pe-color-danger, #f56c6c); }
        .paper-score__grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 10px; }
        .paper-score__item { border: 1px solid var(--pe-border-color, #e5e7eb); border-radius: 6px; padding: 8px; display: flex; flex-direction: column; gap: 6px; }
        .paper-score__text { font-size: 12px; line-height: 1.5; color: var(--pe-text-color-secondary, #909399); max-height: 38px; overflow: hidden; }
        .paper-score__group { margin-bottom: 16px; }
    </style>
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试管理"},{"label":"试卷管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="试卷管理" hoverable>
        <div class="paper-toolbar">
            <pe-input id="keywordInput" placeholder="请输入试卷名称" style="width:220px;"></pe-input>
            <pe-select id="subjectSelect" placeholder="全部科目" style="width:180px;"></pe-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-dropdown id="addDropdown" trigger="click" placement="bottom">
                <pe-button slot="trigger" type="primary">添加试卷</pe-button>
                <pe-dropdown-item data-value="1">随机组卷</pe-dropdown-item>
                <pe-dropdown-item data-value="2">手动组卷</pe-dropdown-item>
            </pe-dropdown>
            <pe-button id="delPaperBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="paperTable" selectable row-key="examid" empty-text="暂无试卷"></pe-table>
        <div style="display:flex;justify-content:flex-end;padding-top:12px;">
            <pe-pagination id="paperPager" current="1" page-size="20" total="0" show-total show-size-changer show-quick-jumper></pe-pagination>
        </div>
    </pe-card>

    <pe-drawer id="addDrawer" title="添加试卷" placement="right" width="900px">
        <pe-form id="addForm">
            <div style="display:flex;gap:12px;">
                <pe-select id="addSubject" label="考试科目" label-position="left" label-width="100px" placeholder="请选择考试科目" name="examsubject" required rules="required" style="flex:1;"></pe-select>
                <pe-input id="addName" label="试卷名称" label-position="left" label-width="100px" placeholder="请输入试卷名称" name="exam" required rules="required" style="flex:1;"></pe-input>
            </div>
            <div style="display:flex;gap:12px;">
                <pe-input id="addTime" label="考试时间" label-position="left" label-width="100px" placeholder="分钟" name="examtotaltime" type="number" style="flex:1;"></pe-input>
                <pe-input id="addTotal" label="总分" label-position="left" label-width="100px" placeholder="总分" name="examtotalscore" type="number" style="flex:1;"></pe-input>
                <pe-input id="addPass" label="及格线" label-position="left" label-width="100px" placeholder="及格线" name="exampassmark" type="number" style="flex:1;"></pe-input>
            </div>
            <div class="paper-config" id="addConfig"></div>
        </pe-form>
    </pe-drawer>

    <pe-drawer id="editDrawer" title="修改试卷" placement="right" width="900px">
        <pe-form id="editForm">
            <div style="display:flex;gap:12px;">
                <pe-input id="editName" label="试卷名称" label-position="left" label-width="100px" placeholder="请输入试卷名称" name="exam" required rules="required" style="flex:1;"></pe-input>
                <pe-input id="editTime" label="考试时间" label-position="left" label-width="100px" placeholder="分钟" name="examtotaltime" type="number" style="flex:1;"></pe-input>
            </div>
            <div style="display:flex;gap:12px;">
                <pe-input id="editTotal" label="总分" label-position="left" label-width="100px" placeholder="总分" name="examtotalscore" type="number" style="flex:1;"></pe-input>
                <pe-input id="editPass" label="及格线" label-position="left" label-width="100px" placeholder="及格线" name="exampassmark" type="number" style="flex:1;"></pe-input>
            </div>
            <div style="padding:6px 0 0 0;font-size:12px;color:var(--pe-text-color-secondary,#909399);">
                科目：<span id="editSubjectText">-</span>
            </div>
            <div class="paper-config" id="editConfig"></div>
        </pe-form>
    </pe-drawer>

    <pe-drawer id="pickDrawer" title="选择试题" placement="right" width="1000px">
        <div class="paper-toolbar">
            <pe-input id="pickKeyword" placeholder="请输入关键字" style="width:200px;"></pe-input>
            <pe-select id="pickType" placeholder="全部形式" style="width:140px;"></pe-select>
            <pe-select id="pickSection" placeholder="全部章节" multiple style="width:200px;"></pe-select>
            <pe-select id="pickPoint" placeholder="全部知识点" multiple style="width:220px;"></pe-select>
            <pe-button id="pickSearchBtn" type="primary">查询</pe-button>
        </div>
        <pe-table id="pickTable" selectable row-key="qkid" empty-text="暂无试题"></pe-table>
        <div style="display:flex;justify-content:flex-end;padding-top:12px;">
            <pe-pagination id="pickPager" current="1" page-size="10" total="0" show-total show-size-changer></pe-pagination>
        </div>
        <div slot="footer" style="display:flex;justify-content:flex-end;gap:8px;">
            <pe-button id="pickCancelBtn">取消</pe-button>
            <pe-button id="pickConfirmBtn" type="primary">确定</pe-button>
        </div>
    </pe-drawer>

    <pe-drawer id="viewDrawer" title="查看试题" placement="right" width="900px">
        <div id="viewContent"></div>
        <div slot="footer" style="display:flex;justify-content:flex-end;">
            <pe-button id="viewCloseBtn">关闭</pe-button>
        </div>
    </pe-drawer>

    <pe-drawer id="scoreDrawer" title="试题设分" placement="right" width="900px">
        <div class="paper-score__sum">
            <span>总分：<strong id="scoreTotalText">0</strong></span>
            <span>当前合计：<strong id="scoreSumText">0</strong></span>
        </div>
        <div id="scoreContent"></div>
        <div slot="footer" style="display:flex;justify-content:flex-end;gap:8px;">
            <pe-button id="scoreCancelBtn">取消</pe-button>
            <pe-button id="scoreSaveBtn" type="primary">保存</pe-button>
        </div>
    </pe-drawer>
{/block}
<script type="module">
    {block name="masterScript"}
    import TablePager from './resources/components/model/tablepager.js'
    import request from './resources/components/core/pe-request.js'
    Pe.dom.ready(async function(){
        layOutInit('paper');
        const PAPER_TYPES = [
            {label: '随机组卷', value: 1},
            {label: '手动组卷', value: 2},
        ];
        const PICK_TYPES = [
            {label: '普通题', value: 0},
            {label: '题帽题', value: 1},
        ];
        const el = (id) => document.getElementById(id);
        const paperTable = el('paperTable');
        const paperPager = el('paperPager');
        const keywordInput = el('keywordInput');
        const subjectSelect = el('subjectSelect');
        const searchBtn = el('searchBtn');
        const resetBtn = el('resetBtn');
        const addDropdown = el('addDropdown');
        const delPaperBtn = el('delPaperBtn');
        const addDrawer = el('addDrawer');
        const editDrawer = el('editDrawer');
        const pickDrawer = el('pickDrawer');
        const viewDrawer = el('viewDrawer');
        const scoreDrawer = el('scoreDrawer');
        const addForm = el('addForm');
        const editForm = el('editForm');
        const addSubjectSelect = el('addSubject');
        const addNameInput = el('addName');
        const addTimeInput = el('addTime');
        const addTotalInput = el('addTotal');
        const addPassInput = el('addPass');
        const editNameInput = el('editName');
        const editTimeInput = el('editTime');
        const editTotalInput = el('editTotal');
        const editPassInput = el('editPass');
        const editSubjectText = el('editSubjectText');
        const addConfig = el('addConfig');
        const editConfig = el('editConfig');
        const pickKeyword = el('pickKeyword');
        const pickType = el('pickType');
        const pickSection = el('pickSection');
        const pickPoint = el('pickPoint');
        const pickSearchBtn = el('pickSearchBtn');
        const pickTable = el('pickTable');
        const pickPager = el('pickPager');
        const pickCancelBtn = el('pickCancelBtn');
        const pickConfirmBtn = el('pickConfirmBtn');
        const viewContent = el('viewContent');
        const viewCloseBtn = el('viewCloseBtn');
        const scoreContent = el('scoreContent');
        const scoreTotalText = el('scoreTotalText');
        const scoreSumText = el('scoreSumText');
        const scoreCancelBtn = el('scoreCancelBtn');
        const scoreSaveBtn = el('scoreSaveBtn');

        let questypeMap = {};
        let subjectOptionMap = {};
        let addState = null;
        let editState = null;
        let pickTarget = null;
        let pickSelected = new Map();
        let pickSelectedIds = new Set();
        let pickSyncing = false;
        let manualView = null;

        const toNumber = (value) => {
            const num = Number(value);
            return Number.isFinite(num) ? num : 0;
        };
        const escapeAttr = (value) => String(value ?? '')
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;');
        const toOptions = (map) => Object.entries(map ?? {})
            .map(([id, label]) => ({label: String(label), value: Number(id)}))
            .sort((a, b) => a.value - b.value);
        const subjectLabel = (id) => subjectOptionMap[String(id ?? '')] ?? `科目 ${id}`;
        const questypeName = (id) => questypeMap[String(id ?? '')]?.questype ?? `题型 ${id}`;
        const paperTypeLabel = (value) => {
            const record = PAPER_TYPES.find((item) => Number(item.value) === Number(value));
            return record ? record.label : '-';
        };
        const stripHtml = (value) => String(value ?? '').replace(/<[^>]*>/g, '').trim();
        const truncate = (value, size = 40) => {
            const text = stripHtml(value);
            if(!text) return '未填写';
            return text.length > size ? `${text.slice(0, size)}……` : text;
        };
        const pickRows = (group) => group?.rowsquestions ?? group?.rowsQuestions ?? [];
        const countChildren = (rows) => (rows ?? []).reduce((acc, row) => acc + (Array.isArray(row.data) ? row.data.length : 0), 0);
        const validateBasic = (values, state, needSubject) => {
            if(needSubject && toNumber(state?.subjectid) < 1) return '请选择考试科目';
            if(String(values.exam ?? '').trim() === '') return '请输入试卷名称';
            if(toNumber(values.examtotaltime) < 1) return '请输入考试时间';
            if(toNumber(values.examtotalscore) < 1) return '请输入总分';
            return '';
        };

        const createState = (examtype) => ({
            examid: 0,
            examtype: Number(examtype ?? 1),
            subjectid: 0,
            examsetting: {questionTypes: {}, examScale: {}, lite: []},
            examquestions: {},
            questionText: {},
            questionChildren: {},
            examscalemodel: 0,
        });
        const ensureQuestionType = (state, questid) => {
            if(!state.examsetting.questionTypes[questid]){
                state.examsetting.questionTypes[questid] = {
                    number: 0,
                    score: 0,
                    describe: '',
                    easyNumber: 0,
                    middleNumber: 0,
                    hardNumber: 0,
                };
            }
            return state.examsetting.questionTypes[questid];
        };
        const ensureQuestions = (state, questid) => {
            if(!state.examquestions[questid]){
                state.examquestions[questid] = {questions: [], rowsquestions: []};
            }
            return state.examquestions[questid];
        };
        const questidList = (state) => {
            const ids = new Set(Object.keys(state.examsetting.questionTypes ?? {}).map(Number));
            if(ids.size < 1){
                Object.keys(questypeMap).forEach((id) => ids.add(Number(id)));
            }
            const ordered = [];
            const seen = new Set();
            const lite = Array.isArray(state.examsetting.lite) ? state.examsetting.lite : [];
            lite.forEach((raw) => {
                const id = Number(raw);
                if(id < 1 || !ids.has(id) || seen.has(id)) return;
                seen.add(id);
                ordered.push(id);
            });
            [...ids]
                .filter((id) => Number.isFinite(id) && id > 0 && !seen.has(id))
                .sort((a, b) => a - b)
                .forEach((id) => ordered.push(id));
            return ordered;
        };
        const applySubjectSetting = (state, setting) => {
            state.examsetting = {questionTypes: {}, examScale: {}, lite: []};
            state.examquestions = {};
            state.questionText = {};
            state.questionChildren = {};
            (Array.isArray(setting) ? setting : []).forEach((id) => {
                const questid = Number(id);
                if(questid < 1) return;
                ensureQuestionType(state, questid);
                ensureQuestions(state, questid);
                if(!state.examsetting.lite.includes(questid)) state.examsetting.lite.push(questid);
            });
            state.examscalemodel = 0;
        };
        const scaleEnabled = (state) => Object.keys(state.examsetting.examScale ?? {}).length > 0;
        const scaleText = (state, questid) => state.examsetting.examScale?.[questid] ?? '';

        const configField = (questid, field, label, value, type = 'number') => {
            return `<pe-input data-questid="${questid}" data-field="${field}" type="${type}" label="${label}" label-position="left" label-width="80px" placeholder="${label}" value="${escapeAttr(value)}" style="width:100%;"></pe-input>`;
        };
        const renderConfig = (container, state) => {
            if(!state || !state.subjectid){
                container.innerHTML = '<div class="paper-empty">请先选择考试科目</div>';
                return;
            }
            const ids = questidList(state);
            if(ids.length < 1){
                container.innerHTML = '<div class="paper-empty">当前科目未配置题型</div>';
                return;
            }
            const manual = Number(state.examtype) === 2;
            const scaleOn = Number(state.examscalemodel) === 1;
            const scaleToggle = manual ? '' : `<div class="paper-config__item" style="display:flex;justify-content:space-between;align-items:center;">
            <span class="paper-config__title">题型配比（统一设置）</span>
            <pe-radio-group data-role="globalScaleEnable" value="${scaleOn ? 1 : 0}" style="width:auto;">
                <pe-radio value="0">不开启</pe-radio>
                <pe-radio value="1">开启</pe-radio>
            </pe-radio-group>
        </div>`;
            const orderBar = `<div class="paper-sort">
            <div class="paper-sort__head">
                <span class="paper-sort__title">题型顺序</span>
                <span class="paper-sort__hint">拖动调整，试卷按此顺序展示</span>
            </div>
            <div class="paper-sort__list" data-role="questionOrder">
                ${ids.map((questid) => `<span class="paper-sort__item" draggable="true" data-questid="${questid}" title="拖动调整题型顺序">${escapeAttr(questypeName(questid))}</span>`).join('')}
            </div>
        </div>`;
            container.innerHTML = orderBar + scaleToggle + ids.map((questid) => {
                const item = ensureQuestionType(state, questid);
                const picked = ensureQuestions(state, questid);
                const normal = picked.questions.length;
                const rows = picked.rowsquestions.length;
                let inner = '';
                inner += `<div class="paper-config__grid">
                ${configField(questid, 'number', '共题数', item.number)}
                ${configField(questid, 'score', '每题分数', item.score)}
            </div>
            <div style="margin-top:8px;">
                ${configField(questid, 'describe', '题型说明', item.describe, 'text')}
            </div>`;
                if(!manual){
                    if(scaleOn){
                        inner += `<div style="margin-top:8px;">
                        <pe-textarea data-questid="${questid}" data-field="scale" rows="4" placeholder="知识点ID1,知识点ID2:总题数:易题数,中题数,难题数；每行一个，可设置多行" value="${escapeAttr(scaleText(state, questid))}" style="width:100%;"></pe-textarea>
                        <div class="paper-config__hint">每行格式：知识点ID1,知识点ID2:总题数:易题数,中题数,难题数</div>
                    </div>`;
                    }else{
                        inner += `<div class="paper-config__grid">
                        ${configField(questid, 'easyNumber', '易题数', item.easyNumber)}
                        ${configField(questid, 'middleNumber', '中题数', item.middleNumber)}
                        ${configField(questid, 'hardNumber', '难题数', item.hardNumber)}
                    </div>`;
                    }
                }else{
                    inner += `<div class="paper-config__actions" style="margin-top:10px;">
                    <span class="paper-config__count">普通题（${normal}）</span>
                    <span class="paper-config__count">题帽题（${rows}）</span>
                    <pe-button data-action="pick" data-questid="${questid}">选题</pe-button>
                    <pe-button data-action="view" data-questid="${questid}">看题</pe-button>
                    <pe-button data-action="clear" data-questid="${questid}">清空</pe-button>
                </div>`;
                }
                return `<div class="paper-config__item">
                <div class="paper-config__head">
                    <span class="paper-config__title">${questypeName(questid)}</span>
                </div>
                ${inner}
            </div>`;
            }).join('');
        };
        const syncConfig = (container, state) => {
            container.querySelectorAll('[data-field]').forEach((node) => {
                const questid = Number(node.dataset.questid);
                const field = node.dataset.field;
                if(!questid || !field) return;
                const item = ensureQuestionType(state, questid);
                if(field === 'scale'){
                    if(!state.examsetting.examScale) state.examsetting.examScale = {};
                    state.examsetting.examScale[questid] = String(node.value ?? '');
                    return;
                }
                if(field === 'describe'){
                    item.describe = String(node.value ?? '');
                }else{
                    item[field] = toNumber(node.value);
                }
            });
            const globalNode = container.querySelector('[data-role="globalScaleEnable"]');
            if(globalNode){
                const on = String(globalNode.value ?? '') === '1';
                state.examscalemodel = on ? 1 : 0;
                if(!state.examsetting.examScale) state.examsetting.examScale = {};
                if(on){
                    questidList(state).forEach((questid) => {
                        if(!(questid in state.examsetting.examScale)) state.examsetting.examScale[questid] = '';
                    });
                }else{
                    state.examsetting.examScale = {};
                }
            }else{
                state.examscalemodel = scaleEnabled(state) ? 1 : 0;
            }
        };
        const checkSetting = (state, examtotalscore) => {
            const types = state.examsetting.questionTypes ?? {};
            const manual = Number(state.examtype) === 2;
            let total = 0;
            for(const key of Object.keys(types)){
                const item = types[key];
                const number = toNumber(item.number);
                const score = toNumber(item.score);
                total += number * score;
                if(manual) continue;
                if(state.examscalemodel === 1){
                    const rows = String(state.examsetting.examScale[key] ?? '')
                        .split('\n')
                        .map((line) => line.trim())
                        .filter((line) => line !== '');
                    if(rows.length < 1){
                        return {ok: false, message: `题型【${questypeName(key)}】未填写题型配比`};
                    }
                    let rowTotal = 0;
                    for(const row of rows){
                        const sections = row.split(':');
                        if(sections.length !== 3){
                            return {ok: false, message: `题型【${questypeName(key)}】配比格式错误：${row}`};
                        }
                        const levels = String(sections[2]).split(',').map((value) => toNumber(value));
                        if(levels.length !== 3){
                            return {ok: false, message: `题型【${questypeName(key)}】的易、中、难题数量需为 3 个`};
                        }
                        const levelSum = levels[0] + levels[1] + levels[2];
                        const rowNumber = toNumber(sections[1]);
                        if(levelSum !== rowNumber){
                            return {ok: false, message: `题型【${questypeName(key)}】题数 ${rowNumber} 与难度数量之和 ${levelSum} 不一致`};
                        }
                        rowTotal += rowNumber;
                    }
                    if(number > 0 && rowTotal !== number){
                        return {ok: false, message: `题型【${questypeName(key)}】配比总题数 ${rowTotal} 与共题数 ${number} 不一致`};
                    }
                }else{
                    const easy = toNumber(item.easyNumber);
                    const middle = toNumber(item.middleNumber);
                    const hard = toNumber(item.hardNumber);
                    if(easy + middle + hard !== number){
                        return {ok: false, message: `题型【${questypeName(key)}】的易、中、难题数量之和与共题数不一致`};
                    }
                }
            }
            if(toNumber(examtotalscore) !== total){
                return {ok: false, message: `试题分数和（${total}）与总分（${toNumber(examtotalscore)}）不一致`};
            }
            return {ok: true, total};
        };
        const buildPayload = (state, values, examsubject) => {
            const questionTypes = {};
            const examQuestions = {};
            Object.keys(state.examsetting.questionTypes ?? {}).forEach((key) => {
                const item = state.examsetting.questionTypes[key];
                questionTypes[key] = {
                    number: toNumber(item.number),
                    score: toNumber(item.score),
                    describe: String(item.describe ?? ''),
                    easyNumber: toNumber(item.easyNumber),
                    middleNumber: toNumber(item.middleNumber),
                    hardNumber: toNumber(item.hardNumber),
                };
                const picked = state.examquestions[key] ?? {questions: [], rowsquestions: []};
                examQuestions[key] = {
                    questions: (picked.questions ?? []).map((row) => toNumber(row.questionid ?? row)),
                    rowsquestions: (picked.rowsquestions ?? []).map((row) => toNumber(row.questionid ?? row)),
                };
            });
            const examsetting = {
                questionTypes,
                examScale: state.examsetting.examScale ?? {},
                lite: questidList(state),
            };
            return {
                examid: state.examid || undefined,
                examsubject: toNumber(examsubject),
                exam: String(values.exam ?? ''),
                examtotaltime: toNumber(values.examtotaltime),
                examtotalscore: toNumber(values.examtotalscore),
                exampassmark: toNumber(values.exampassmark),
                examtype: toNumber(state.examtype),
                examscalemodel: toNumber(state.examscalemodel),
                examsetting,
                examquestions: examQuestions,
            };
        };
        const $tablePager = new TablePager(paperTable, paperPager, {
            data: 'index.php/exam/master/paper/data',
            dataList: 'index.php/exam/master/paper/data',
            add: 'index.php/exam/master/paper/add',
            modify: 'index.php/exam/master/paper/modify',
            delete: 'index.php/exam/master/paper/delete',
        }, []);

        const buildSearch = () => {
            const search = {};
            const keyword = String(keywordInput.value ?? '').trim();
            if(keyword !== '') search.keyword = keyword;
            const subjectid = toNumber(subjectSelect.value);
            if(subjectid > 0) search.subjectid = subjectid;
            return {page: 1, limit: $tablePager.getSearch().limit ?? 20, search};
        };
        const getDataList = async () => {
            await Pe.utils.withLoading(() => $tablePager.getDataList(), {text: '正在加载……'});
        };
        const doSearch = async () => {
            $tablePager.resetSearch(buildSearch());
            await getDataList();
        };
        const downloadPaper = async (row) => {
            await Pe.utils.withLoading(async () => {
                const blob = await request.post(
                    'index.php/exam/master/paper/export',
                    {paperid: row.examid},
                    {responseType: 'blob'}
                );
                const url = URL.createObjectURL(blob);
                const link = document.createElement('a');
                link.href = url;
                link.download = `${String(row.exam ?? '试卷')}.docx`;
                document.body.appendChild(link);
                link.click();
                document.body.removeChild(link);
                URL.revokeObjectURL(url);
            }, {text: '正在生成试卷……'});
        };
        const showDelete = async (row) => {
            const confirmed = await Pe.utils.confirm({
                title: '删除试卷',
                content: `确定删除试卷「${String(row.exam ?? '')}」吗？`,
            });
            if(!confirmed) return;
            await Pe.utils.withMessage(async () => {
                await $tablePager.delete([row.examid]);
                await getDataList();
                $tablePager.clearSelectedKeys();
            });
        };
        const openAdd = (examtype) => {
            addState = createState(examtype);
            addForm.reset();
            addSubjectSelect.value = '';
            addNameInput.value = '';
            addTimeInput.value = '';
            addTotalInput.value = '';
            addPassInput.value = '';
            renderConfig(addConfig, addState);
            addDrawer.title = `添加试卷（${paperTypeLabel(examtype)}）`;
            addDrawer.open = true;
        };
        const changeSubject = async (state, subjectid, container) => {
            state.subjectid = toNumber(subjectid);
            if(state.subjectid > 0){
                try{
                    const subject = await $tablePager.fetch('index.php/exam/master/subject/subject', {subjectid: state.subjectid});
                    applySubjectSetting(state, subject?.subjectsetting ?? {});
                }catch(e){
                    applySubjectSetting(state, {});
                }
            }else{
                applySubjectSetting(state, {});
            }
            renderConfig(container, state);
        };
        const openEdit = async (row) => {
            await Pe.utils.withLoading(async () => {
                const paper = await $tablePager.fetch('index.php/exam/master/paper/paper', {paperid: row.examid});
                editState = createState(paper?.examtype ?? row.examtype);
                editState.examid = toNumber(paper?.examid ?? row.examid);
                editState.subjectid = toNumber(paper?.examsubject ?? row.examsubject);
                const setting = paper?.examsetting ?? {};
                editState.examsetting = {
                    questionTypes: {...(setting.questionTypes ?? {})},
                    examScale: {...(setting.examScale ?? {})},
                    lite: Array.isArray(setting.lite)
                        ? setting.lite.map(Number).filter((id) => Number.isFinite(id) && id > 0)
                        : [],
                };
                editState.examquestions = {};
                Object.entries(paper?.examquestions ?? {}).forEach(([key, value]) => {
                    editState.examquestions[key] = {
                        questions: [...(value?.questions ?? [])],
                        rowsquestions: [...pickRows(value)],
                    };
                });
                if(Object.keys(editState.examsetting.questionTypes).length < 1){
                    try{
                        const subject = await $tablePager.fetch('index.php/exam/master/subject/subject', {subjectid: editState.subjectid});
                        applySubjectSetting(editState, subject?.subjectsetting ?? {});
                    }catch(e){}
                }
                Object.keys(editState.examsetting.questionTypes).forEach((key) => ensureQuestionType(editState, Number(key)));
                Object.keys(editState.examquestions).forEach((key) => ensureQuestions(editState, Number(key)));
                editState.examsetting.lite = questidList(editState);
                editState.examscalemodel = toNumber(paper?.examscalemodel) || (scaleEnabled(editState) ? 1 : 0);
                if(editState.examscalemodel === 1){
                    Object.keys(editState.examsetting.questionTypes).forEach((key) => {
                        if(!(Number(key) in (editState.examsetting.examScale ?? {}))) editState.examsetting.examScale[Number(key)] = '';
                    });
                }
                editSubjectText.textContent = subjectLabel(editState.subjectid);
                editForm.setValues({
                    exam: paper?.exam ?? '',
                    examtotaltime: paper?.examtotaltime ?? 0,
                    examtotalscore: paper?.examtotalscore ?? 0,
                    exampassmark: paper?.exampassmark ?? 0,
                });
                renderConfig(editConfig, editState);
                editDrawer.title = `修改试卷（${paperTypeLabel(editState.examtype)}）`;
                editDrawer.open = true;
            }, {text: '正在加载试卷……'});
        };
        const submitPaper = async (state, form, container, drawer, isEdit) => {
            if(!state) return;
            syncConfig(container, state);
            const values = form.getValues();
            const err = validateBasic(values, state, !isEdit);
            if(err !== ''){
                Pe.utils.error(err);
                return;
            }
            const check = checkSetting(state, values.examtotalscore);
            if(!check.ok){
                Pe.utils.error(check.message);
                return;
            }
            const payload = buildPayload(state, values, state.subjectid);
            if(isEdit){
                payload.examid = state.examid;
                await Pe.utils.withMessage(async () => {
                    await $tablePager.modify(payload);
                    await getDataList();
                    drawer.open = false;
                });
            }else{
                delete payload.examid;
                await Pe.utils.withMessage(async () => {
                    await $tablePager.add(payload);
                    $tablePager.setSearch({page: 1});
                    await getDataList();
                    drawer.open = false;
                });
            }
        };
        const submitAdd = () => submitPaper(addState, addForm, addConfig, addDrawer, false);
        const submitEdit = () => submitPaper(editState, editForm, editConfig, editDrawer, true);
        let scorePaper = null;
        let pickPage = 1;
        let pickLimit = 10;
        let pickPageKeys = new Set();
        const pickColumns = [
            { key: 'qkid', title: '关联ID', width: '80px' },
            { key: 'questionid', title: '试题ID', width: '90px' },
            { key: 'question', title: '题干', render: (value) => html`<span title=${stripHtml(value)}>${truncate(value, 50)}</span>` },
            { key: 'questiontype', title: '题型', width: '110px', render: (value) => questypeName(value) },
            { key: 'questionchildnumber', title: '子题数', width: '90px' },
        ];
        const loadSections = async (subjectid) => {
            try{
                return toOptions(await $tablePager.fetch('index.php/exam/master/section/all', {subjectid}) ?? {});
            }catch(e){
                return [];
            }
        };
        const loadPoints = async (subjectid, sectionid) => {
            try{
                const data = await $tablePager.fetch('index.php/exam/master/point/all', {subjectid, sectionid}) ?? {};
                const map = {};
                Object.entries(data).forEach(([key, value]) => {
                    if(value && typeof value === 'object' && !Array.isArray(value)){
                        Object.entries(value).forEach(([id, label]) => { map[id] = label; });
                    }else{
                        map[key] = value;
                    }
                });
                return toOptions(map);
            }catch(e){
                return [];
            }
        };
        const loadPick = async () => {
            if(!pickTarget) return;
            const search = {subjectid: pickTarget.subjectid};
            if(pickTarget.questid > 0) search.questiontype = pickTarget.questid;
            const keyword = String(pickKeyword.value ?? '').trim();
            if(keyword !== '') search.keyword = keyword;
            const sections = pickSection.value;
            if(Array.isArray(sections) && sections.length > 0) search.sections = sections.map(Number);
            const points = pickPoint.value;
            if(Array.isArray(points) && points.length > 0) search.points = points.map(Number);
            await Pe.utils.withLoading(async () => {
                const result = await $tablePager.fetch('index.php/exam/master/question/data', {
                    page: pickPage,
                    limit: pickLimit,
                    haschildren: toNumber(pickType.value ?? 0),
                    search,
                });
                const rows = Array.isArray(result?.data) ? result.data : [];
                pickTable.data = rows;
                pickPager.current = toNumber(result?.page ?? pickPage) || 1;
                pickPager.pageSize = toNumber(result?.limit ?? pickLimit) || 10;
                pickPager.total = toNumber(result?.total ?? 0);
                pickPageKeys = new Set(rows
                    .map((row) => toNumber(row.questionid))
                    .filter((key) => pickSelectedIds.has(key)));
                pickPageKeys.forEach((key) => {
                    const row = rows.find((r) => toNumber(r.questionid) === key);
                    if(row) pickSelected.set(key, row);
                });
                pickSyncing = true;
                try{
                    const selectedRowKeys = rows
                        .filter((row) => pickSelectedIds.has(toNumber(row.questionid)))
                        .map((row) => row.qkid);
                    pickTable.setSelectedKeys(selectedRowKeys);
                }finally{
                    pickSyncing = false;
                }
            }, {text: '正在加载……'});
        };
        const syncPickSelectionFromBucket = () => {
            pickSelected.clear();
            pickPageKeys = new Set();
            if(!pickTarget){
                pickSelectedIds = new Set();
                return;
            }
            const group = ensureQuestions(pickTarget.state, pickTarget.questid);
            const bucket = toNumber(pickType.value ?? 0) === 1 ? group.rowsquestions : group.questions;
            pickSelectedIds = new Set(bucket.map((item) => toNumber(item?.questionid ?? item)).filter((id) => id > 0));
        };
        const openPick = async (state, questid) => {
            pickTarget = {state, questid: Number(questid), subjectid: state.subjectid};
            pickPage = 1;
            pickLimit = toNumber(pickPager.pageSize) || 10;
            pickKeyword.value = '';
            pickType.value = 0;
            pickSection.value = [];
            pickPoint.value = [];
            pickPoint.options = [];
            pickTable.columns = pickColumns;
            syncPickSelectionFromBucket();
            pickDrawer.title = `选择试题（${questypeName(questid)}）`;
            pickDrawer.open = true;
            pickSection.options = await loadSections(pickTarget.subjectid);
            await loadPick();
        };
        const confirmPick = () => {
            if(!pickTarget) return;
            if(pickSelectedIds.size < 1){
                Pe.utils.error('未选择任何试题');
                return;
            }
            const group = ensureQuestions(pickTarget.state, pickTarget.questid);
            const bucket = toNumber(pickType.value ?? 0) === 1 ? group.rowsquestions : group.questions;
            const kept = bucket.filter((item) => pickSelectedIds.has(toNumber(item?.questionid ?? item)));
            const keptIds = new Set(kept.map((item) => toNumber(item?.questionid ?? item)));
            pickSelected.forEach((row, id) => {
                if(!pickSelectedIds.has(id) || keptIds.has(id)) return;
                kept.push({questionid: row.questionid, question: row.question, questionchildnumber: toNumber(row.questionchildnumber)});
            });
            bucket.length = 0;
            bucket.push(...kept);
            const container = pickTarget.state === addState ? addConfig : editConfig;
            renderConfig(container, pickTarget.state);
            pickDrawer.open = false;
        };
        const renderView = (data) => {
            const groups = data?.questions ?? {};
            const keys = (Array.isArray(data?.lite) && data.lite.length > 0 ? data.lite : Object.keys(groups))
                .map(Number)
                .filter((key) => key > 0 && groups[key] !== undefined);
            const parts = keys.map((key) => {
                const group = groups[key] ?? {};
                const normal = group.questions ?? [];
                const rows = pickRows(group);
                if(normal.length + rows.length < 1) return '';
                const childTotal = countChildren(rows);
                const line = (index, text, tag = '') => `<div class="paper-view__item">
                <div class="paper-view__text">${index}. ${escapeAttr(truncate(text, 120))}</div>
                ${tag === '' ? '' : `<span class="paper-view__tag">${tag}</span>`}
            </div>`;
                let index = 0;
                const items = [
                    ...normal.map((item) => line(++index, item.question)),
                    ...rows.map((item) => {
                        const children = Array.isArray(item.data) ? item.data.length : 0;
                        return line(++index, item.question, children > 0 ? `子题数：${children}` : '');
                    }),
                ];
                return `<div class="paper-view">
                <div class="paper-view__title">${questypeName(key)}（${normal.length + childTotal}）</div>
                ${items.join('')}
            </div>`;
            }).join('');
            return parts === '' ? '<div class="paper-empty">当前试卷暂无试题</div>' : parts;
        };
        const showView = async (row) => {
            manualView = null;
            await Pe.utils.withLoading(async () => {
                const data = await $tablePager.fetch('index.php/exam/master/paper/question', {paperid: row.examid});
                viewContent.innerHTML = renderView(data);
                viewDrawer.title = `查看试题（${String(row.exam ?? '')}）`;
                viewDrawer.open = true;
            }, {text: '正在加载试题……'});
        };
        const questionTextOf = (state, item) => {
            if(item && typeof item === 'object'){
                if(item.question) return String(item.question);
                const id = toNumber(item.questionid);
                return String(state.questionText?.[id] ?? `试题ID：${id}`);
            }
            const id = toNumber(item);
            return String(state.questionText?.[id] ?? `试题ID：${id}`);
        };
        const questionChildrenOf = (state, item) => {
            const id = toNumber(item?.questionid ?? item);
            const cached = toNumber(state.questionChildren?.[id]);
            if(cached > 0) return cached;
            if(item && typeof item === 'object') return toNumber(item.questionchildnumber);
            return 0;
        };
        const fillQuestionText = async (state) => {
            if(!state.examid) return;
            try{
                const data = await $tablePager.fetch('index.php/exam/master/paper/question', {paperid: state.examid});
                const groups = data?.questions ?? {};
                Object.keys(groups).forEach((key) => {
                    const group = groups[key] ?? {};
                    [...(group.questions ?? []), ...pickRows(group)].forEach((item) => {
                        const id = toNumber(item?.questionid);
                        if(id < 1) return;
                        state.questionText[id] = String(item.question ?? '');
                        if(Array.isArray(item.data)) state.questionChildren[id] = item.data.length;
                    });
                });
            }catch(e){}
        };
        const renderManualView = () => {
            if(!manualView) return;
            const {state, questid} = manualView;
            const group = ensureQuestions(state, questid);
            const block = (title, kind, items) => {
                if(items.length < 1) return '';
                const isRow = kind === 'rowsquestions';
                const total = isRow ? items.reduce((acc, item) => acc + questionChildrenOf(state, item), 0) : items.length;
                return `<div class="paper-view">
                <div class="paper-view__title">${title}（${total}）</div>
                ${items.map((item, index) => {
                const children = isRow ? questionChildrenOf(state, item) : 0;
                return `<div class="paper-view__item">
                <div class="paper-view__text">${index + 1}. ${escapeAttr(truncate(questionTextOf(state, item), 120))}</div>
                ${children > 0 ? `<span class="paper-view__tag">子题数：${children}</span>` : ''}
                <pe-button data-action="view-remove" data-kind="${kind}" data-index="${index}" type="danger" size="sm">移除</pe-button>
                </div>`;
                }).join('')}
            </div>`;
            };
            const parts = block('普通题', 'questions', group.questions) + block('题帽题', 'rowsquestions', group.rowsquestions);
            viewContent.innerHTML = parts === '' ? '<div class="paper-empty">当前题型暂未选择试题</div>' : parts;
        };
        const openManualView = async (state, questid) => {
            manualView = {state, questid};
            await Pe.utils.withLoading(async () => {
                await fillQuestionText(state);
                renderManualView();
                viewDrawer.title = `查看试题（${questypeName(questid)}）`;
                viewDrawer.open = true;
            }, {text: '正在加载试题……'});
        };
        const renderScore = (data) => {
            const groups = data?.questions ?? {};
            const examscore = data?.examscore ?? {};
            const scoreItem = (item, index) => `<div class="paper-score__item">
            <div class="paper-score__text">${index + 1}. ${escapeAttr(truncate(item.question, 60))}</div>
            <pe-input data-questionid="${item.questionid}" type="number" placeholder="分数" value="${escapeAttr(examscore[item.questionid] ?? '')}" style="width:100%;"></pe-input>
        </div>`;
            const keys = (Array.isArray(data?.lite) && data.lite.length > 0 ? data.lite : Object.keys(groups))
                .map(Number)
                .filter((key) => key > 0 && groups[key] !== undefined);
            const parts = keys.map((key) => {
                const group = groups[key] ?? {};
                const normal = group.questions ?? [];
                const rows = pickRows(group);
                const blocks = [];
                if(normal.length > 0){
                    blocks.push(`<div class="paper-score__grid">${normal.map(scoreItem).join('')}</div>`);
                }
                rows.forEach((row) => {
                    const children = Array.isArray(row.data) ? row.data : [];
                    if(children.length < 1) return;
                    blocks.push(`<div class="paper-view__title" style="margin-top:10px;">${escapeAttr(truncate(row.question, 60))}</div>`);
                    blocks.push(`<div class="paper-score__grid">${children.map(scoreItem).join('')}</div>`);
                });
                if(blocks.length < 1) return '';
                const count = normal.length + countChildren(rows);
                return `<div class="paper-score__group">
                <div class="paper-view__title">${questypeName(key)}（${count}）</div>
                ${blocks.join('')}
            </div>`;
            }).join('');
            return parts === '' ? '<div class="paper-empty">当前试卷暂无试题</div>' : parts;
        };
        const refreshScoreSum = () => {
            let sum = 0;
            scoreContent.querySelectorAll('[data-questionid]').forEach((node) => {
                sum += toNumber(node.value);
            });
            scoreSumText.textContent = String(sum);
            return sum;
        };
        const showScore = async (row) => {
            await Pe.utils.withLoading(async () => {
                const data = await $tablePager.fetch('index.php/exam/master/paper/question', {paperid: row.examid});
                scorePaper = row;
                scoreContent.innerHTML = renderScore(data);
                scoreTotalText.textContent = String(toNumber(row.examtotalscore));
                scoreDrawer.title = `试题设分（${String(row.exam ?? '')}）`;
                scoreDrawer.open = true;
                refreshScoreSum();
            }, {text: '正在加载试题……'});
        };
        const saveScore = async () => {
            if(!scorePaper) return;
            const examscore = {};
            scoreContent.querySelectorAll('[data-questionid]').forEach((node) => {
                examscore[node.dataset.questionid] = toNumber(node.value);
            });
            const sum = Object.values(examscore).reduce((acc, value) => acc + toNumber(value), 0);
            if(sum !== toNumber(scorePaper.examtotalscore)){
                Pe.utils.error('试题分数和与总分不一致');
                return;
            }
            await Pe.utils.withMessage(async () => {
                await $tablePager.modify({examid: scorePaper.examid, examscore});
                scoreDrawer.open = false;
                await getDataList();
            });
        };

        const columns = [
            { key: 'examid', title: 'ID', width: '80px' },
            { key: 'examtype', title: '试卷类型', width: '110px', render: (value) => paperTypeLabel(value) },
            { key: 'exam', title: '试卷名称' },
            { key: 'subject', title: '科目', width: '140px', render: (value) => value || '-' },
            { key: 'examtotalscore', title: '总分', width: '90px' },
            { key: 'examtime', title: '组卷时间', width: '130px' },
            {
                title: '操作',
                width: '240px',
                render: (value, row) => {
                    const manual = Number(row.examtype) === 2;
                    return html`
                    <pe-button type="primary" size="sm" @click=${() => openEdit(row)}>编辑</pe-button>
                    ${manual ? html`
                    <pe-button size="sm" @click=${() => showView(row)}>看题</pe-button>
                    <pe-button size="sm" @click=${() => showScore(row)}>设分</pe-button>
                    <pe-button size="sm" @click=${() => downloadPaper(row)}>下载</pe-button>
                    ` : ''}
                    <pe-button type="danger" size="sm" @click=${() => showDelete(row)}>删除</pe-button>
                `;
                },
            },
        ];
        $tablePager.setColumns(columns);

        searchBtn.addEventListener('click', doSearch);
        resetBtn.addEventListener('click', async () => {
            keywordInput.value = '';
            subjectSelect.value = '';
            await doSearch();
        });
        keywordInput.addEventListener('keydown', (e) => {
            if(e.key === 'Enter') doSearch();
        });
        paperPager.addEventListener('pe-change', async (e) => {
            $tablePager.setSearch({page: e.detail.current, limit: e.detail.pageSize});
            await getDataList();
        });
        delPaperBtn.addEventListener('click', async () => {
            const keys = $tablePager.getSelectedKeys();
            if(keys.length < 1){
                Pe.utils.error('未选择任何数据');
                return;
            }
            const confirmed = await Pe.utils.confirm({
                title: '批量删除',
                content: `确定删除选中的 ${keys.length} 份试卷吗？`,
            });
            if(!confirmed) return;
            await Pe.utils.withMessage(async () => {
                await $tablePager.delete(keys);
                await getDataList();
                $tablePager.clearSelectedKeys();
            });
        });
        addDropdown.addEventListener('pe-select', (e) => {
            openAdd(toNumber(e.detail?.value ?? 1) || 1);
        });
        addSubjectSelect.addEventListener('pe-change', async (e) => {
            await changeSubject(addState, e.detail, addConfig);
        });
        addDrawer.addEventListener('pe-confirm', submitAdd);
        editDrawer.addEventListener('pe-confirm', submitEdit);
        const bindConfigEvents = (container, getState) => {
            let sortDragId = 0;
            const sortItemOf = (target) => target?.closest?.('.paper-sort__item') ?? null;
            container.addEventListener('dragstart', (e) => {
                const item = sortItemOf(e.target);
                if(!item || !container.contains(item)) return;
                sortDragId = toNumber(item.dataset.questid);
                if(sortDragId < 1) return;
                item.classList.add('is-dragging');
                if(e.dataTransfer){
                    e.dataTransfer.effectAllowed = 'move';
                    e.dataTransfer.setData('text/plain', String(sortDragId));
                }
            });
            container.addEventListener('dragover', (e) => {
                const list = e.target?.closest?.('[data-role="questionOrder"]');
                if(!list || !container.contains(list)) return;
                e.preventDefault();
                if(e.dataTransfer) e.dataTransfer.dropEffect = 'move';
                const item = sortItemOf(e.target);
                container.querySelectorAll('.paper-sort__item.is-over').forEach((node) => {
                    if(node !== item) node.classList.remove('is-over');
                });
                if(item) item.classList.add('is-over');
            });
            container.addEventListener('dragleave', (e) => {
                const item = sortItemOf(e.target);
                if(item) item.classList.remove('is-over');
            });
            container.addEventListener('drop', (e) => {
                const list = e.target?.closest?.('[data-role="questionOrder"]');
                if(!list || !container.contains(list) || sortDragId < 1) return;
                e.preventDefault();
                const state = getState();
                if(!state) return;
                const item = sortItemOf(e.target);
                const targetId = item ? toNumber(item.dataset.questid) : 0;
                if(targetId === sortDragId) return;
                const order = questidList(state);
                const from = order.indexOf(sortDragId);
                if(from < 0) return;
                const to = targetId > 0 ? order.indexOf(targetId) : order.length - 1;
                if(to < 0) return;
                syncConfig(container, state);
                order.splice(from, 1);
                order.splice(to, 0, sortDragId);
                state.examsetting.lite = order;
                sortDragId = 0;
                renderConfig(container, state);
            });
            container.addEventListener('dragend', () => {
                sortDragId = 0;
                container.querySelectorAll('.paper-sort__item').forEach((node) => {
                    node.classList.remove('is-dragging', 'is-over');
                });
            });
            container.addEventListener('pe-change', (e) => {
                const state = getState();
                if(!state) return;
                syncConfig(container, state);
                if(e.target?.dataset?.role === 'globalScaleEnable') renderConfig(container, state);
            });
            container.addEventListener('click', (e) => {
                const button = e.target?.closest?.('[data-action]') ?? e.target;
                if(!button || !button.dataset?.action) return;
                const state = getState();
                if(!state) return;
                const questid = toNumber(button.dataset.questid);
                if(button.dataset.action === 'pick'){
                    openPick(state, questid);
                    return;
                }
                if(button.dataset.action === 'view'){
                    openManualView(state, questid);
                    return;
                }
                if(button.dataset.action === 'clear'){
                    state.examquestions[questid] = {questions: [], rowsquestions: []};
                    syncConfig(container, state);
                    renderConfig(container, state);
                }
            });
        };
        bindConfigEvents(addConfig, () => addState);
        bindConfigEvents(editConfig, () => editState);
        pickSearchBtn.addEventListener('click', async () => {
            pickPage = 1;
            await loadPick();
        });
        pickKeyword.addEventListener('keydown', (e) => {
            if(e.key === 'Enter'){
                pickPage = 1;
                loadPick();
            }
        });
        pickType.addEventListener('pe-change', async () => {
            pickPage = 1;
            syncPickSelectionFromBucket();
            await loadPick();
        });
        pickSection.addEventListener('pe-change', async () => {
            pickPoint.value = [];
            pickPoint.options = await loadPoints(toNumber(pickTarget?.subjectid ?? 0), pickSection.value ?? []);
            pickPage = 1;
            await loadPick();
        });
        pickPoint.addEventListener('pe-change', async () => {
            pickPage = 1;
            await loadPick();
        });
        pickPager.addEventListener('pe-change', async (e) => {
            pickPage = e.detail.current;
            pickLimit = e.detail.pageSize;
            await loadPick();
        });
        pickTable.addEventListener('pe-select', (e) => {
            if(pickSyncing) return;
            const rows = Array.isArray(e.detail?.selectedRows) ? e.detail.selectedRows : [];
            const keys = new Set(rows.map((row) => toNumber(row.questionid)));
            pickPageKeys.forEach((key) => {
                if(!keys.has(key)){
                    pickSelected.delete(key);
                    pickSelectedIds.delete(key);
                }
            });
            rows.forEach((row) => {
                const id = toNumber(row.questionid);
                pickSelected.set(id, row);
                pickSelectedIds.add(id);
            });
            pickPageKeys = keys;
        });
        pickCancelBtn.addEventListener('click', () => { pickDrawer.open = false; });
        pickConfirmBtn.addEventListener('click', confirmPick);
        viewContent.addEventListener('click', (e) => {
            const button = e.target?.closest?.('[data-action="view-remove"]') ?? e.target;
            if(!button || button?.dataset?.action !== 'view-remove') return;
            if(!manualView) return;
            const {state, questid} = manualView;
            const kind = button.dataset.kind === 'rowsquestions' ? 'rowsquestions' : 'questions';
            const group = ensureQuestions(state, questid);
            const list = group[kind] ?? [];
            const index = toNumber(button.dataset.index);
            if(index < 0 || index >= list.length) return;
            const container = state === addState ? addConfig : editConfig;
            syncConfig(container, state);
            list.splice(index, 1);
            renderConfig(container, state);
            renderManualView();
        });
        viewCloseBtn.addEventListener('click', () => { viewDrawer.open = false; });
        scoreCancelBtn.addEventListener('click', () => { scoreDrawer.open = false; });
        scoreContent.addEventListener('pe-change', refreshScoreSum);
        scoreSaveBtn.addEventListener('click', saveScore);

        try{
            questypeMap = await $tablePager.fetch('index.php/exam/master/questype/all', {}) ?? {};
        }catch(e){
            questypeMap = {};
        }
        pickType.options = PICK_TYPES;
        try{
            subjectOptionMap = await $tablePager.fetch('index.php/exam/master/subject/all', {}) ?? {};
            const options = toOptions(subjectOptionMap);
            subjectSelect.options = options;
            addSubjectSelect.options = options;
        }catch(e){
            subjectOptionMap = {};
        }

        $tablePager.resetSearch(buildSearch());
        await getDataList();
    })
    {/block}
</script>