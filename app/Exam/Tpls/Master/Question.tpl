{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"试题管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="试题管理" hoverable>
        <div class="import-note">
            <p>添加或删除试题后，请到「科目管理」中更新对应科目的缓存。Excel 导入用 <code>|--|</code> 分隔选项、不支持图片，带图片的试题请用 Word 导入；也可以让 AI 生成 JSON 后导入<a href="javascript:" id="notePromptLink">查看 AI 提示词</a>。</p>
        </div>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordInput" placeholder="输入题干关键字" style="width:200px;"></pe-input>
            <pe-select id="questypeSelect" placeholder="全部题型" style="width:150px;" clearable></pe-select>
            <pe-select id="levelSelect" placeholder="全部难度" style="width:130px;" clearable></pe-select>
            <pe-select id="formSelect" placeholder="普通题（默认）" style="width:150px;" clearable></pe-select>
            <pe-select id="subjectSelect" placeholder="全部科目" style="width:160px;" clearable></pe-select>
            <pe-select id="sectionSelect" placeholder="全部章节" style="width:160px;" clearable></pe-select>
            <pe-select id="pointSelect" placeholder="全部知识点" style="width:180px;" clearable filterable></pe-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addQuestionBtn" type="primary">增加试题</pe-button>
            <pe-dropdown trigger="click" placement="bottom">
                <pe-button slot="trigger" type="primary">导入试题 ▾</pe-button>
                <pe-dropdown-item id="importXlsx">Excel(Xlsx)导入</pe-dropdown-item>
                <pe-dropdown-item id="importJson">JSON(json)导入</pe-dropdown-item>
                <pe-dropdown-item id="importDocx">Word(Docx)导入</pe-dropdown-item>
            </pe-dropdown>
            <pe-button id="promptBtn">AI 提示词</pe-button>
            <pe-button id="delQuestionBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="questionTable" selectable row-key="qkid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="questionPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-modal id="importModal" title="导入试题" width="680px">
        <div class="import-note" id="importNote"></div>
        <pe-upload id="importUpload" accept=".json" max-size="10"></pe-upload>
        <div id="importPreview" class="import-preview" hidden></div>
        <div slot="footer" class="import-actions">
            <pe-button id="importCancel">取消</pe-button>
            <pe-button id="importSubmit" type="primary" disabled>开始导入</pe-button>
        </div>
    </pe-modal>
    <pe-modal id="promptModal" title="AI 提示词" width="840px">
        <div class="prompt-note">
            <p>把下面的提示词整段交给 AI，生成 JSON 后保存为 <code>.json</code>，回到本页用「导入试题 → JSON(json)导入」上传。提示词里已附带当前系统的题型清单与章节知识点清单（含 ID），AI 需要据此填写 <code>questiontype</code> 与 <code>questionpoint</code>。</p>
        </div>
        <pre id="promptText" class="prompt-text"></pre>
        <div class="prompt-note">
            <p>导入成功后，请到「科目管理」更新对应科目的缓存，新题才会参与组卷。</p>
        </div>
        <div slot="footer" class="prompt-actions">
            <pe-button id="copyPrompt">复制提示词</pe-button>
            <pe-button id="closePrompt" type="primary">关闭</pe-button>
        </div>
    </pe-modal>
    <pe-drawer id="add-drawer" title="增加试题" placement="right" width="840px">
        <pe-form id="add-form">
            <div style="display:flex;gap:12px;">
                <pe-select
                        id="add-type"
                        label="题型"
                        label-position="left"
                        label-width="90px"
                        placeholder="请选择题型"
                        name="questiontype"
                        rules="required"
                        required
                        style="flex:1;"
                ></pe-select>
                <pe-select
                        id="add-form-type"
                        label="形式"
                        label-position="left"
                        label-width="60px"
                        placeholder="请选择形式"
                        name="questionisparent"
                        style="flex:1;"
                ></pe-select>
            </div>
            <pe-select
                    id="add-level"
                    label="难度"
                    label-position="left"
                    label-width="90px"
                    placeholder="请选择难度"
                    name="questionlevel"
                    rules="required"
                    required
            ></pe-select>
            <pe-editor
                    label="题干"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入题干内容"
                    name="question"
                    rows="4"
                    rules="required"
                    required
            ></pe-editor>
            <pe-textarea
                    id="add-select"
                    label="选项"
                    label-position="left"
                    label-width="90px"
                    placeholder="每行一个选项，例如：&#10;A. 选项一&#10;B. 选项二"
                    name="questionselect"
                    rows="4"
                    help="主观题、题帽题可留空"
            ></pe-textarea>
            <div id="add-answer-box">
                <pe-textarea
                        id="add-answer"
                        label="答案"
                        label-position="left"
                        label-width="90px"
                        placeholder="单选填 A，多选填 AC，判断填 A 或 B"
                        name="questionanswer"
                        rows="2"
                ></pe-textarea>
                <pe-radio-group
                        id="add-answer-radio"
                        label="答案"
                        label-position="left"
                        label-width="90px"
                        style="display:none;"
                ></pe-radio-group>
                <pe-checkbox-group
                        id="add-answer-check"
                        label="答案"
                        label-position="left"
                        label-width="90px"
                        style="display:none;"
                ></pe-checkbox-group>
            </div>
            <pe-textarea
                    id="add-describe"
                    label="解析"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入答案解析"
                    name="questiondescribe"
                    rows="3"
            ></pe-textarea>
            <div id="add-subject-row" style="display:flex;gap:12px;">
                <pe-select
                        id="add-subject"
                        label="科目"
                        label-position="left"
                        label-width="90px"
                        placeholder="请选择科目"
                        style="flex:1;"
                ></pe-select>
            </div>
            <pe-select
                    id="add-section"
                    label="章节"
                    label-position="left"
                    label-width="90px"
                    placeholder="请选择章节"
                    style="flex:1;"
            ></pe-select>
            <pe-select
                    id="add-points"
                    label="知识点"
                    label-position="left"
                    label-width="90px"
                    placeholder="请选择知识点"
                    name="points"
                    multiple
                    filterable
                    required
                    rules="required"
                    help="至少选择一个知识点，否则新增后不会出现在列表中"
            ></pe-select>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改试题" placement="right" width="840px">
        <pe-form id="edit-form">
            <div style="display:flex;gap:12px;">
                <pe-select
                        id="edit-type"
                        label="题型"
                        label-position="left"
                        label-width="90px"
                        placeholder="请选择题型"
                        name="questiontype"
                        rules="required"
                        required
                        style="flex:1;"
                ></pe-select>
                <pe-select
                        id="edit-form-type"
                        label="形式"
                        label-position="left"
                        label-width="60px"
                        placeholder="请选择形式"
                        name="questionisparent"
                        style="flex:1;"
                ></pe-select>
            </div>
            <pe-select
                    id="edit-level"
                    label="难度"
                    label-position="left"
                    label-width="90px"
                    placeholder="请选择难度"
                    name="questionlevel"
                    rules="required"
                    required
            ></pe-select>
            <pe-editor
                    label="题干"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入题干内容"
                    name="question"
                    rows="4"
                    rules="required"
                    required
            ></pe-editor>
            <pe-textarea
                    id="edit-select"
                    label="选项"
                    label-position="left"
                    label-width="90px"
                    placeholder="每行一个选项"
                    name="questionselect"
                    rows="4"
            ></pe-textarea>
            <div id="edit-answer-box">
                <pe-textarea
                        id="edit-answer"
                        label="答案"
                        label-position="left"
                        label-width="90px"
                        placeholder="单选填 A，多选填 AC"
                        name="questionanswer"
                        rows="2"
                ></pe-textarea>
                <pe-radio-group
                        id="edit-answer-radio"
                        label="答案"
                        label-position="left"
                        label-width="90px"
                        style="display:none;"
                ></pe-radio-group>
                <pe-checkbox-group
                        id="edit-answer-check"
                        label="答案"
                        label-position="left"
                        label-width="90px"
                        style="display:none;"
                ></pe-checkbox-group>
            </div>
            <pe-textarea
                    id="edit-describe"
                    label="解析"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入答案解析"
                    name="questiondescribe"
                    rows="3"
            ></pe-textarea>
            <input type="hidden" name="questionid"/>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="child-drawer" title="子试题" placement="right" width="960px">
        <div style="padding:0 0 10px 0;font-size:13px;color:var(--pe-text-color-secondary,#909399);">
            <span>题帽：</span><span id="childStem" style="color:var(--pe-text-color,#1f2937);"></span>
        </div>
        <pe-table id="childTable" row-key="questionid"></pe-table>
        <div slot="footer" style="display:flex;justify-content:flex-end;gap:8px;">
            <pe-button id="childAddBtn" type="primary">添加子题</pe-button>
            <pe-button id="childCloseBtn">关闭</pe-button>
        </div>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
import request from './resources/components/core/pe-request.js'
Pe.dom.ready(async function(){
    layOutInit('question');
    const LEVELS = [
        {label: '简单', value: 1},
        {label: '中等', value: 2},
        {label: '困难', value: 3},
    ];
    const FORMS = [
        {label: '普通题', value: 0},
        {label: '题帽题', value: 1},
    ];
    const questionTable = document.getElementById('questionTable');
    const questionPager = document.getElementById('questionPager');
    const keywordInput = document.getElementById('keywordInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addQuestionBtn = document.getElementById('addQuestionBtn');
    const delQuestionBtn = document.getElementById('delQuestionBtn');
    const promptBtn = document.getElementById('promptBtn');
    const notePromptLink = document.getElementById('notePromptLink');
    const importModal = document.getElementById('importModal');
    const importNote = document.getElementById('importNote');
    const importUpload = document.getElementById('importUpload');
    const importPreview = document.getElementById('importPreview');
    const importSubmit = document.getElementById('importSubmit');
    const importCancel = document.getElementById('importCancel');
    const promptModal = document.getElementById('promptModal');
    const promptText = document.getElementById('promptText');
    const copyPrompt = document.getElementById('copyPrompt');
    const closePrompt = document.getElementById('closePrompt');
    const questypeSelect = document.getElementById('questypeSelect');
    const levelSelect = document.getElementById('levelSelect');
    const formSelect = document.getElementById('formSelect');
    const subjectSelect = document.getElementById('subjectSelect');
    const sectionSelect = document.getElementById('sectionSelect');
    const pointSelect = document.getElementById('pointSelect');
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const childDrawer = document.getElementById('child-drawer');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const addTypeSelect = document.getElementById('add-type');
    const addFormSelect = document.getElementById('add-form-type');
    const addFormDescribe = document.getElementById('add-describe');
    const addLevelSelect = document.getElementById('add-level');
    const addSubjectSelect = document.getElementById('add-subject');
    const addSectionSelect = document.getElementById('add-section');
    const addPointSelect = document.getElementById('add-points');
    const editTypeSelect = document.getElementById('edit-type');
    const editFormSelect = document.getElementById('edit-form-type');
    const editFormDescribe = document.getElementById('edit-describe');
    const editLevelSelect = document.getElementById('edit-level');
    const childTable = document.getElementById('childTable');
    const childStem = document.getElementById('childStem');
    const childCloseBtn = document.getElementById('childCloseBtn');
    const childAddBtn = document.getElementById('childAddBtn');
    const addSelectField = document.getElementById('add-select');
    const addAnswerField = document.getElementById('add-answer-box');
    const addAnswerTextarea = document.getElementById('add-answer');
    const addAnswerRadio = document.getElementById('add-answer-radio');
    const addAnswerCheck = document.getElementById('add-answer-check');
    const addSubjectRow = document.getElementById('add-subject-row');
    const editSelectField = document.getElementById('edit-select');
    const editAnswerField = document.getElementById('edit-answer-box');
    const editAnswerTextarea = document.getElementById('edit-answer');
    const editAnswerRadio = document.getElementById('edit-answer-radio');
    const editAnswerCheck = document.getElementById('edit-answer-check');

    const setVisible = (fields, visible) => {
        fields.forEach((field) => {
            if(!field)return;
            field.style.display = visible ? '' : 'none';
        });
    };
    let addParentId = 0;
    let editParentId = 0;
    let childParentId = 0;
    const applyAddFormType = () => {
        if(addParentId)return;
        setVisible([addSelectField, addAnswerField,addFormDescribe], Number(addFormSelect.value) !== 1);
    };
    const applyEditFormType = () => {
        if(editParentId)return;
        setVisible([editSelectField, editAnswerField,editFormDescribe], Number(editFormSelect.value) !== 1);
    };
    const applyAddMode = (parentId) => {
        addParentId = Number(parentId) > 0 ? Number(parentId) : 0;
        const isChild = addParentId > 0;
        addDrawer.title = isChild ? '增加子题' : '增加试题';
        addDrawer.zIndex = isChild ? 1100 : 1000;
        setVisible([addFormSelect, addSubjectRow], !isChild);
        setVisible([addPointSelect], !isChild);
        addPointSelect.required = !isChild;
        addPointSelect.rules = isChild ? '' : 'required';
        setVisible([addSelectField, addAnswerField], isChild || Number(addFormSelect.value) !== 1);
    };
    const applyEditMode = (parentId, isParent) => {
        editParentId = Number(parentId) > 0 ? Number(parentId) : 0;
        const isChild = editParentId > 0;
        editDrawer.title = isChild ? '修改子题' : '修改试题';
        editDrawer.zIndex = isChild ? 1100 : 1000;
        setVisible([editFormSelect], !isChild);
        setVisible([editSelectField, editAnswerField], isChild || !isParent);
    };

    const ANSWER_LETTERS = ['A','B','C','D','E','F','G','H','I','J','K'];
    const answerParts = {
        add: {select: addTypeSelect, textarea: addAnswerTextarea, radio: addAnswerRadio, check: addAnswerCheck},
        edit: {select: editTypeSelect, textarea: editAnswerTextarea, radio: editAnswerRadio, check: editAnswerCheck},
    };
    const answerMode = (typeValue) => {
        const record = questypeMap[String(typeValue ?? '')];
        if(!record)return 0;
        if(Number(record.questsort ?? 0) !== 0)return 0;
        const choice = Number(record.questchoice ?? 0);
        if(choice === 1)return 1;
        if(choice === 2 || choice === 3)return 2;
        if(choice === 4)return 4;
        return 0;
    };
    const renderAnswerOptions = (group, mode) => {
        if(mode === 4){
            group.help = '判断题：A 为正确，B 为错误';
            group.innerHTML = '<pe-radio value="A" label="A 正确"></pe-radio><pe-radio value="B" label="B 错误"></pe-radio>';
            return;
        }
        group.help = mode === 2 ? '多选题：请勾选所有正确选项' : '单选题：请选择一个正确选项';
        const tag = mode === 2 ? 'pe-checkbox' : 'pe-radio';
        group.innerHTML = ANSWER_LETTERS.map((letter) => `<${tag} value="${letter}" label="${letter}"></${tag}>`).join('');
    };
    const applyGroupValue = (group, answer) => {
        group.value = answer;
        const letters = Array.isArray(answer) ? answer : String(answer ?? '').split('');
        group.querySelectorAll('pe-radio,pe-checkbox').forEach((item) => {
            item.checked = letters.includes(item.value);
        });
    };
    const syncAnswerControl = (key) => {
        const parts = answerParts[key];
        const mode = answerMode(parts.select.value);
        parts.textarea.style.display = mode === 0 ? '' : 'none';
        parts.radio.style.display = mode === 1 || mode === 4 ? '' : 'none';
        parts.check.style.display = mode === 2 ? '' : 'none';
        if(mode === 0)return;
        const answer = String(parts.textarea.value ?? '').trim();
        if(mode === 2){
            renderAnswerOptions(parts.check, 2);
            applyGroupValue(parts.check, answer.split('').filter((letter) => ANSWER_LETTERS.includes(letter)));
            return;
        }
        renderAnswerOptions(parts.radio, mode);
        applyGroupValue(parts.radio, answer);
    };
    addAnswerRadio.addEventListener('pe-change', (e) => {
        if(e.target !== addAnswerRadio)return;
        addAnswerTextarea.value = String(e.detail?.value ?? '');
    });
    addAnswerCheck.addEventListener('pe-change', (e) => {
        if(e.target !== addAnswerCheck)return;
        const value = Array.isArray(e.detail?.value) ? [...e.detail.value].sort() : [];
        addAnswerTextarea.value = value.join('');
    });
    editAnswerRadio.addEventListener('pe-change', (e) => {
        if(e.target !== editAnswerRadio)return;
        editAnswerTextarea.value = String(e.detail?.value ?? '');
    });
    editAnswerCheck.addEventListener('pe-change', (e) => {
        if(e.target !== editAnswerCheck)return;
        const value = Array.isArray(e.detail?.value) ? [...e.detail.value].sort() : [];
        editAnswerTextarea.value = value.join('');
    });
    addTypeSelect.addEventListener('pe-change', () => syncAnswerControl('add'));
    editTypeSelect.addEventListener('pe-change', () => syncAnswerControl('edit'));

    let questypeMap = {};
    const questypeLabel = (value) => {
        const record = questypeMap[String(value ?? '')];
        return record?.questype ?? (value ? `题型 ${value}` : '-');
    };
    const levelLabel = (value) => {
        const record = LEVELS.find((item) => Number(item.value) === Number(value));
        return record ? record.label : `${value ?? 0} 级`;
    };
    const toOptions = (map) => Object.entries(map ?? {})
        .map(([id, label]) => ({label: String(label), value: Number(id)}))
        .sort((a, b) => a.value - b.value);

    const childColumns = [
        { key: 'questionid', title: '试题ID', width: '80px'},
        { key: 'questionsequence', title: '排序', width: '60px', render: (value,row) => {
                const sortChild = async (e) => {
                    const sequence = Number(e.detail?.value ?? 0) || 0;
                    if(sequence === Number(value ?? 0)) return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.modify({
                            questionid: row.questionid,
                            questionsequence: sequence,
                        });
                        await loadChildren(childParentId);
                    });
                }
                return html`<pe-input .value=${value ?? 0} @pe-blur=${sortChild}></pe-input>`;
            }},
        { key: 'question', title: '题干', render: (value) => {
                const text = String(value ?? '').replace(/<[^>]*>/g, '').trim();
                if(!text) return html`<span style="color:var(--pe-text-color-secondary,#909399)">未填写</span>`;
                return text.length > 60 ? `${text.slice(0, 60)}……` : text;
            }},
        { key: 'questiontype', title: '题型', width: '100px', render: (value) => questypeLabel(value) },
        { key: 'questionanswer', title: '答案', width: '120px', render: (value) => {
                if(!value) return html`<span style="color:var(--pe-text-color-secondary,#909399)">未填写</span>`;
                return value;
            }},
        { key: 'questionlevel', title: '难度', width: '60px', render: (value) => levelLabel(value) },
        {
            title: '操作',
            width: '120px',
            render: (value,row) => {
                const showChildEdit = () => {
                    editForm.setValues({
                        questionid: row.questionid,
                        questiontype: Number(row.questiontype ?? 0),
                        questionisparent: 0,
                        questionlevel: Number(row.questionlevel ?? 3),
                        question: row.question ?? '',
                        questionselect: row.questionselect ?? '',
                        questionanswer: row.questionanswer ?? '',
                        questiondescribe: row.questiondescribe ?? '',
                        questionsequence: row.questionsequence ?? 0,
                    });
                    applyEditMode(childParentId, false);
                    syncAnswerControl('edit');
                    editDrawer.open = true;
                }
                const showChildDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${String(row.question ?? '').replace(/<[^>]*>/g, '').slice(0, 30)}】这条子题吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.fetch('index.php/exam/master/question/delchildren', {ids: [Number(row.questionid)]});
                        await loadChildren(childParentId);
                        await getDataList();
                    })
                }
                return html`
                    <pe-button type="primary" size="sm" @click=${showChildEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showChildDel}>删除</pe-button>
                `;
            },
        },
    ];

    const columns = [
        { key: 'qkid', title: '关联ID', width: '80px'},
        { key: 'questionid', title: '试题ID', width: '80px'},
        { key: 'question', title: '题干', render: (value) => {
                const text = String(value ?? '').replace(/<[^>]*>/g, '').trim();
                if(!text) return html`<span style="color:var(--pe-text-color-secondary,#909399)">未填写</span>`;
                return html`<span title=${text}>${text.length > 50 ? `${text.slice(0, 50)}……` : text}</span>`;
            }},
        { key: 'questiontype', title: '题型', width: '100px', render: (value) => questypeLabel(value) },
        { key: 'questionisparent', title: '形式', width: '90px', render: (value) => {
                if(Number(value) === 1) return html`<span style="color:var(--pe-color-primary,#4f46e5)">题帽题</span>`;
                return '普通题';
            }},
        { key: 'subject', title: '科目', width: '100px', render: (value) => {
                if(!value) return html`<span style="color:var(--pe-text-color-secondary,#909399)">-</span>`;
                return value;
            }},
        { key: 'section', title: '章节', width: '100px', render: (value) => {
                if(!value) return html`<span style="color:var(--pe-text-color-secondary,#909399)">-</span>`;
                return value;
            }},
        { key: 'point', title: '知识点', width: '150px', render: (value) => {
                if(!value) return html`<span style="color:var(--pe-text-color-secondary,#909399)">-</span>`;
                return value;
            }},
        { key: 'questionlevel', title: '难度', width: '60px', render: (value) => levelLabel(value) },
        {
            title: '操作',
            width: '150px',
            render: (value,row) => {
                const showEdit = () => {
                    editForm.setValues({
                        questionid: row.questionid,
                        questiontype: Number(row.questiontype ?? 0),
                        questionisparent: Number(row.questionisparent ?? 0),
                        questionlevel: Number(row.questionlevel ?? 3),
                        question: row.question ?? '',
                        questionselect: row.questionselect ?? '',
                        questionanswer: row.questionanswer ?? '',
                        questiondescribe: row.questiondescribe ?? '',
                        questionsequence: row.questionsequence ?? 0,
                    });
                    applyEditMode(0, Number(row.questionisparent) === 1);
                    syncAnswerControl('edit');
                    editDrawer.open = true;
                }
                const showChildren = async () => {
                    childParentId = Number(row.questionid);
                    childTable.columns = childColumns;
                    childTable.data = [];
                    childDrawer.open = true;
                    await loadChildren(childParentId, row.question ?? '');
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${String(row.question ?? '').slice(0, 30)}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.qkid]);
                        await getDataList();
                    })
                }
                return html`
                    ${Number(row.questionisparent) === 1
                        ? html`<pe-button type="primary" size="sm" @click=${showChildren}>子题</pe-button>`
                        : ''}
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];

    const $tablePager = new TablePager(questionTable,questionPager,{
        dataList:'index.php/exam/master/question/data',
        add:'index.php/exam/master/question/add',
        modify:'index.php/exam/master/question/modify',
        delete:'index.php/exam/master/question/delete',
    },columns);

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };

    const loadChildren = async(parentId, fallbackStem = '') => {
        Pe.utils.showLoading('正在加载……');
        try{
            const detail = await $tablePager.fetch('index.php/exam/master/question/item', {questionid: parentId});
            const children = Array.isArray(detail?.data) ? detail.data : [];
            childStem.textContent = detail?.question ?? fallbackStem;
            childTable.columns = childColumns;
            childTable.data = children;
            childDrawer.title = `子试题（${children.length}）`;
        }finally{
            Pe.utils.hideLoading();
        }
    };

    const buildSearch = (extra = {}) => {
        const search = {};
        const keyword = String(keywordInput.value ?? '').trim();
        if(keyword) search.keyword = keyword;
        const questiontype = Number(questypeSelect.value ?? 0);
        if(questiontype) search.questiontype = questiontype;
        const level = Number(levelSelect.value ?? 0);
        if(level) search.level = level;
        const point = Number(pointSelect.value ?? 0);
        const section = Number(sectionSelect.value ?? 0);
        const subject = Number(subjectSelect.value ?? 0);
        if(point) search.points = [point];
        else if(section) search.sections = [section];
        else if(subject) search.subjectid = subject;
        const params = {
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            search,
        };
        if(Number(formSelect.value) === 1) params.haschildren = true;
        return { ...params, ...extra };
    };

    const loadSections = async (subjectid) => {
        if(!subjectid) return [];
        const data = await $tablePager.fetch('index.php/exam/master/section/all', {subjectid});
        return toOptions(data);
    };

    const loadPoints = async (subjectid, sectionid) => {
        const params = { singletype: true };
        if(subjectid) params.subjectid = Number(subjectid);
        if(sectionid) params.sectionid = Number(sectionid);
        if(!params.subjectid && !params.sectionid) return [];
        const data = await $tablePager.fetch('index.php/exam/master/point/all', params);
        return toOptions(data);
    };

    try{
        const questypes = await $tablePager.fetch('index.php/exam/master/questype/all', {});
        questypeMap = questypes ?? {};
        const options = Object.entries(questypeMap)
            .map(([id, record]) => ({label: record?.questype ?? `题型 ${id}`, value: Number(id)}))
            .sort((a, b) => a.value - b.value);
        questypeSelect.options = options;
        addTypeSelect.options = options;
        editTypeSelect.options = options;
    }catch(e){
        questypeMap = {};
    }
    levelSelect.options = LEVELS;
    addLevelSelect.options = LEVELS;
    editLevelSelect.options = LEVELS;
    formSelect.options = FORMS;
    addFormSelect.options = FORMS;
    editFormSelect.options = FORMS;
    addFormSelect.addEventListener('pe-change', () => applyAddFormType());
    editFormSelect.addEventListener('pe-change', () => applyEditFormType());
    try{
        const subjectOptions = toOptions(await $tablePager.fetch('index.php/exam/master/subject/all', {}));
        subjectSelect.options = subjectOptions;
        addSubjectSelect.options = subjectOptions;
    }catch(e){}

    $tablePager.resetSearch(buildSearch());
    await getDataList();

    subjectSelect.addEventListener('pe-change', async (e) => {
        sectionSelect.options = [];
        sectionSelect.value = '';
        pointSelect.options = [];
        pointSelect.value = '';
        sectionSelect.options = await loadSections(Number(e.detail ?? 0));
    });
    sectionSelect.addEventListener('pe-change', async (e) => {
        pointSelect.options = [];
        pointSelect.value = '';
        pointSelect.options = await loadPoints(Number(subjectSelect.value ?? 0), Number(e.detail ?? 0));
    });
    addSubjectSelect.addEventListener('pe-change', async (e) => {
        const subjectid = Number(e.detail ?? 0);
        addSectionSelect.options = [];
        addSectionSelect.value = '';
        addPointSelect.options = [];
        addPointSelect.value = [];
        addSectionSelect.options = await loadSections(subjectid);
        addPointSelect.options = await loadPoints(subjectid, 0);
    });
    addSectionSelect.addEventListener('pe-change', async (e) => {
        addPointSelect.options = [];
        addPointSelect.value = [];
        addPointSelect.options = await loadPoints(Number(addSubjectSelect.value ?? 0), Number(e.detail ?? 0));
    });
    questionPager.addEventListener('pe-change', async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    childCloseBtn.addEventListener('click',() => {
        childDrawer.open = false;
    });
    const doSearch = async () => {
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    };
    searchBtn.addEventListener('click',doSearch);
    keywordInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')doSearch();
    });
    resetBtn.addEventListener('click',async () => {
        keywordInput.value = '';
        questypeSelect.value = '';
        levelSelect.value = '';
        formSelect.value = '';
        subjectSelect.value = '';
        sectionSelect.options = [];
        sectionSelect.value = '';
        pointSelect.options = [];
        pointSelect.value = '';
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    });
    addQuestionBtn.addEventListener('click',async () => {
        addForm.reset();
        addTypeSelect.value = '';
        addFormSelect.value = 0;
        addLevelSelect.value = 3;
        addSubjectSelect.value = '';
        addSectionSelect.options = [];
        addSectionSelect.value = '';
        addPointSelect.options = [];
        addPointSelect.value = [];
        applyAddMode(0);
        syncAnswerControl('add');
        addDrawer.open = true;
    });
    childAddBtn.addEventListener('click',async () => {
        addForm.reset();
        addTypeSelect.value = '';
        addFormSelect.value = 0;
        addLevelSelect.value = 3;
        addSubjectSelect.value = '';
        addSectionSelect.options = [];
        addSectionSelect.value = '';
        addPointSelect.options = [];
        addPointSelect.value = [];
        applyAddMode(childParentId);
        syncAnswerControl('add');
        addDrawer.open = true;
    });
    delQuestionBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 条试题吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await getDataList();
            $tablePager.clearSelectedKeys();
        })
    });
    addDrawer.addEventListener('pe-confirm',async () => {
        const res = await addForm.validate();
        if(!res.valid)return;
        const values = addForm.getValues();
        const isChild = addParentId > 0;
        const isParent = !isChild && Number(values.questionisparent) === 1;
        const payload = {
            questiontype: Number(values.questiontype),
            question: String(values.question ?? '').trim(),
            questionlevel: Number(values.questionlevel),
            questionisparent: isParent ? 1 : 0,
            questionchildnumber: isParent ? 0 : 1,
            questionselect: isParent ? '' : String(values.questionselect ?? ''),
            questionanswer: isParent ? '' : String(values.questionanswer ?? '').trim(),
            questiondescribe: String(values.questiondescribe ?? ''),
            questionsequence: Number(values.questionsequence ?? 0) || 0,
            points: !isChild && Array.isArray(values.points) ? values.points.map(Number) : [],
        };
        if(isChild)payload.questionparent = addParentId;
        const parentId = addParentId;
        await Pe.utils.withMessage(async () => {
            await $tablePager.add(payload);
            $tablePager.setSearch({page: 1});
            await getDataList();
            addDrawer.open = false;
            if(parentId){
                addParentId = 0;
                await loadChildren(parentId);
            }
        })
    });
    editDrawer.addEventListener('pe-confirm',async () => {
        const res = await editForm.validate();
        if(!res.valid)return;
        const values = editForm.getValues();
        const isChild = editParentId > 0;
        const payload = {
            questionid: Number(values.questionid),
            questiontype: Number(values.questiontype),
            question: String(values.question ?? '').trim(),
            questionlevel: Number(values.questionlevel),
            questionisparent: isChild ? 0 : (Number(values.questionisparent) === 1 ? 1 : 0),
            questionselect: String(values.questionselect ?? ''),
            questionanswer: String(values.questionanswer ?? '').trim(),
            questiondescribe: String(values.questiondescribe ?? ''),
            questionsequence: Number(values.questionsequence ?? 0) || 0,
        };
        if(isChild)payload.questionparent = editParentId;
        const parentId = editParentId;
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(payload);
            await getDataList();
            editDrawer.open = false;
            if(parentId){
                editParentId = 0;
                await loadChildren(parentId);
            }
        })
    });
    // ===== 导入试题（Excel / JSON / Word）=====
    const IMPORT_TYPES = {
        xlsx: {
            label: 'Excel(Xlsx)',
            accept: '.xlsx',
            note: '<p>每行一题，列顺序：题型、题干、选项、答案、解析、难度、知识点ID、是否题帽题、是否子题（第 1 行为表头）。</p><p>选项用 <code>|--|</code> 分隔，不支持图片；难度 1 简单 / 2 中等 / 3 困难；知识点ID 多个用英文逗号。题帽题父行选项留空并标记为 <code>1</code>，其后紧跟的子题行也标记为 <code>1</code>。</p><p>文件由服务端解析，失败会返回具体行号。</p>',
        },
        json: {
            label: 'JSON(json)',
            accept: '.json',
            note: '<p>适合 AI 生成后导入：上传前会先在本地校验题型、选项、答案、知识点 ID，通过后才允许提交。</p><p>题帽题用 <code>children</code> 数组表示，子题不需要 <code>questionpoint</code>。</p>',
        },
        docx: {
            label: 'Word(Docx)',
            accept: '.docx',
            note: '<p>题号必须从 1 连续编号（如 <code>1．</code>），每题用 <code>题型：</code>、<code>知识点ID：</code>、<code>答案：</code>、<code>解析：</code> 行标注；题帽题用 <code>【题冒题开始】</code> 与 <code>【题冒题结束】</code> 包裹。</p><p>支持题干与选项中的图片，文件由服务端解析，失败会返回具体题号。</p>',
        },
    };
    let importType = 'json';
    let importFile = null;
    let jsonValid = false;

    const textNode = (text, className = '') => {
        const node = document.createElement('div');
        if(className) node.className = className;
        node.textContent = text;
        return node;
    };
    const setImportPreview = (nodes, isError = false) => {
        importPreview.replaceChildren(...nodes);
        importPreview.className = isError ? 'import-preview error' : 'import-preview';
        importPreview.hidden = false;
    };
    const clearImportPreview = () => {
        importPreview.hidden = true;
        importPreview.replaceChildren();
    };
    const readFileText = (file) => new Promise((resolve, reject) => {
        const reader = new FileReader();
        reader.onload = () => resolve(String(reader.result ?? ''));
        reader.onerror = () => reject(new Error('文件读取失败'));
        reader.readAsText(file, 'utf-8');
    });

    // ===== 知识点 / 题型清单（供校验与提示词）=====
    const knowledgeCache = new Map();
    const subjectEntries = () => (subjectSelect.options ?? []).map((option) => ({
        id: Number(option.value),
        name: String(option.label ?? ''),
    }));
    const loadKnowledge = async (subjectId = 0) => {
        const key = Number(subjectId) || 0;
        if(knowledgeCache.has(key)) return knowledgeCache.get(key);
        const targets = key ? subjectEntries().filter((subject) => subject.id === key) : subjectEntries();
        const subjects = [];
        const points = new Set();
        for(const subject of targets){
            const res = await request.post('index.php/exam/master/section/export', {subjectId: subject.id});
            const sections = Array.isArray(res) ? res : (Array.isArray(res?.data) ? res.data : []);
            const list = sections.map((section) => ({
                sectionid: Number(section.sectionid),
                section: String(section.section ?? ''),
                points: (section.children ?? []).map((child) => ({
                    pointid: Number(child.pointid),
                    point: String(child.point ?? ''),
                })),
            }));
            list.forEach((section) => section.points.forEach((point) => points.add(point.pointid)));
            subjects.push({subjectid: subject.id, subject: subject.name, sections: list});
        }
        const knowledge = {subjects, points};
        knowledgeCache.set(key, knowledge);
        return knowledge;
    };
    const questypeList = () => Object.entries(questypeMap ?? {}).map(([id, record]) => ({
        questid: Number(id),
        questype: String(record.questype ?? ''),
    })).sort((a, b) => a.questid - b.questid);
    const findType = (value) => {
        const key = String(value ?? '').trim();
        if(!key) return null;
        if(questypeMap?.[key]) return questypeMap[key];
        return Object.values(questypeMap ?? {}).find((record) => String(record.questype ?? '').trim() === key) ?? null;
    };

    // ===== JSON 本地校验 =====
    const stripHtml = (html) => String(html ?? '').replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim();
    const validateQuestionJson = (list, knowledge) => {
        const errors = [];
        const stats = {total: list.length, parents: 0, points: new Set(), byType: {}};
        const checkPoint = (item, label) => {
            const raw = String(item.questionpoint ?? '').trim();
            if(!raw){
                errors.push(`${label}：缺少知识点ID（questionpoint）`);
                return;
            }
            raw.split(',').map((part) => part.trim()).filter(Boolean).forEach((part) => {
                if(!/^\d+$/.test(part)){
                    errors.push(`${label}：知识点ID「${part}」必须是数字`);
                    return;
                }
                if(knowledge.points.size && !knowledge.points.has(Number(part))){
                    errors.push(`${label}：知识点ID ${part} 不在当前知识点清单中`);
                    return;
                }
                stats.points.add(Number(part));
            });
        };
        const checkSelect = (item, record, label) => {
            if(Number(record.questsort) !== 0) {
                if(Array.isArray(item.questionselect) && item.questionselect.length){
                    errors.push(`${label}：主观题的 questionselect 应为空数组`);
                }
                return;
            }
            const choice = Number(record.questchoice);
            if(choice >= 1 && choice <= 3){
                if(!Array.isArray(item.questionselect) || item.questionselect.length < 2){
                    errors.push(`${label}：${record.questype} 至少需要 2 个选项（questionselect 数组）`);
                }
            }
            if(choice === 4){
                const answer = String(item.questionanswer ?? '').trim().toUpperCase();
                if(answer && answer !== 'A' && answer !== 'B'){
                    errors.push(`${label}：判断题答案只能是 A 或 B`);
                }
            }
        };
        list.forEach((item, index) => {
            const label = `第 ${index + 1} 题`;
            if(!item || typeof item !== 'object' || Array.isArray(item)){
                errors.push(`${label}：不是试题对象`);
                return;
            }
            const record = findType(item.questiontype);
            if(!record){
                errors.push(`${label}：题型「${item.questiontype ?? ''}」不在题型清单中`);
            }else{
                stats.byType[record.questype] = (stats.byType[record.questype] ?? 0) + 1;
            }
            if(!stripHtml(item.question)) errors.push(`${label}：题干不能为空（question）`);
            const level = Number(item.questionlevel);
            if(![1, 2, 3].includes(level)) errors.push(`${label}：难度只能是 1、2、3`);
            checkPoint(item, label);
            if(Array.isArray(item.children) && item.children.length){
                stats.parents++;
                item.children.forEach((child, childIndex) => {
                    const childLabel = `${label} · 子题 ${childIndex + 1}`;
                    if(!child || typeof child !== 'object'){
                        errors.push(`${childLabel}：不是试题对象`);
                        return;
                    }
                    const childRecord = findType(child.questiontype);
                    if(!childRecord) errors.push(`${childLabel}：题型「${child.questiontype ?? ''}」不在题型清单中`);
                    if(!stripHtml(child.question)) errors.push(`${childLabel}：题干不能为空`);
                    if(!String(child.questionanswer ?? '').trim()) errors.push(`${childLabel}：答案不能为空`);
                    if(childRecord) checkSelect(child, childRecord, childLabel);
                    const childLevel = Number(child.questionlevel);
                    if(![1, 2, 3].includes(childLevel)) errors.push(`${childLabel}：难度只能是 1、2、3`);
                });
            }else{
                if(!String(item.questionanswer ?? '').trim()) errors.push(`${label}：答案不能为空（questionanswer）`);
                if(record) checkSelect(item, record, label);
            }
        });
        return {errors, stats};
    };

    // ===== 导入弹窗 =====
    const openImport = (type) => {
        importType = type;
        importFile = null;
        jsonValid = false;
        const config = IMPORT_TYPES[type];
        importModal.title = `导入试题 · ${config.label}`;
        importNote.innerHTML = config.note;
        importUpload.accept = config.accept;
        importUpload.maxSize = 10;
        importUpload.fileList = [];
        importSubmit.disabled = true;
        clearImportPreview();
        importModal.open = true;
    };
    [['importXlsx', 'xlsx'], ['importJson', 'json'], ['importDocx', 'docx']].forEach(([id, type]) => {
        document.getElementById(id)?.addEventListener('click', () => openImport(type));
    });
    importCancel.addEventListener('click', () => {
        importModal.open = false;
    });
    importUpload.addEventListener('pe-error', (e) => {
        Pe.utils.error(e.detail?.message || '文件不符合要求');
    });
    importUpload.addEventListener('pe-change', async (e) => {
        const file = e.detail?.fileList?.[0] ?? null;
        importFile = file;
        jsonValid = false;
        importSubmit.disabled = true;
        if(!file){
            clearImportPreview();
            return;
        }
        const suffix = '.' + String(file.name).split('.').pop().toLowerCase();
        if(suffix !== IMPORT_TYPES[importType].accept){
            importFile = null;
            setImportPreview([textNode(`文件格式不对，需要 ${IMPORT_TYPES[importType].accept} 文件`, 'import-preview-title')], true);
            return;
        }
        if(importType !== 'json'){
            importSubmit.disabled = false;
            setImportPreview([
                textNode(`已选择：${file.name}`, 'import-preview-title'),
                textNode(`${IMPORT_TYPES[importType].label} 由服务端解析，导入时的错误会按行号/题号返回。`),
            ]);
            return;
        }
        try{
            Pe.utils.showLoading('正在校验 JSON……');
            const text = await readFileText(file);
            let list;
            try{
                list = JSON.parse(text);
            }catch(err){
                throw new Error('不是合法的 JSON：' + err.message);
            }
            if(!Array.isArray(list)) throw new Error('JSON 顶层必须是试题数组');
            if(list.length < 1) throw new Error('JSON 里没有试题数据');
            // 校验用全库知识点，避免因筛选科目导致误报
            const knowledge = await loadKnowledge(0);
            const {errors, stats} = validateQuestionJson(list, knowledge);
            const nodes = [textNode(`已选择：${file.name}`, 'import-preview-title')];
            if(errors.length){
                nodes.push(textNode(`共 ${stats.total} 题，发现 ${errors.length} 处问题：`));
                errors.slice(0, 6).forEach((message) => nodes.push(textNode('· ' + message)));
                if(errors.length > 6) nodes.push(textNode(`……其余 ${errors.length - 6} 处未显示`));
                setImportPreview(nodes, true);
                return;
            }
            const typeText = Object.entries(stats.byType).map(([name, count]) => `${name} ${count}`).join('、');
            nodes.push(textNode(`共 ${stats.total} 题${stats.parents ? `，其中题帽题 ${stats.parents} 道` : ''}`));
            nodes.push(textNode(`题型分布：${typeText}`));
            nodes.push(textNode(`涉及知识点：${stats.points.size} 个`));
            const previews = list.slice(0, 3).map((item, index) => `${index + 1}. ${stripHtml(item.question).slice(0, 60)}`);
            nodes.push(textNode(previews.join('　'), 'import-preview-list'));
            setImportPreview(nodes);
            jsonValid = true;
            importSubmit.disabled = false;
        }catch(err){
            importFile = null;
            setImportPreview([textNode(err.message || '文件内容有误', 'import-preview-title')], true);
        }finally{
            Pe.utils.hideLoading();
        }
    });
    importSubmit.addEventListener('click', async () => {
        if(!importFile) return;
        if(importType === 'json' && !jsonValid) return;
        const form = new FormData();
        form.append('file', importFile, importFile.name);
        Pe.utils.showLoading('正在导入，请稍候……');
        try{
            const res = await request.post('index.php/exam/master/question/import', form, {raw: true});
            Pe.utils.success('导入成功，请到「科目管理」更新对应科目的缓存');
            importModal.open = false;
            $tablePager.setSearch({page: 1});
            await getDataList();
        }catch(err){
            setImportPreview([
                textNode('导入失败', 'import-preview-title'),
                textNode(err.message || '未知错误'),
                textNode('注意：导入是逐题写入的，中断时可能已有部分题目入库，请核对后清理。', 'import-preview-list'),
            ], true);
            Pe.utils.error(err.message || '导入失败');
        }finally{
            Pe.utils.hideLoading();
        }
    });

    // ===== AI 提示词 =====
    // 按题型名称给出作答规则（题型清单只保留 questid / questype）
    const typeRule = (name) => {
        if(/判断/.test(name)) return 'questionselect 为空数组，questionanswer 只能是 A（正确）或 B（错误）';
        if(/定值/.test(name)) return 'questionselect 为空数组，questionanswer 是单个答案字符串';
        if(/多选|不定项/.test(name)) return 'questionselect 至少 2 个选项，questionanswer 用字母连写，如 "ABD"';
        if(/单选/.test(name)) return 'questionselect 至少 2 个选项，questionanswer 是一个字母，如 "A"';
        if(/填空|问答|简答|论述/.test(name)) return 'questionselect 为空数组 []，questionanswer 是参考答案文本';
        return 'questionselect 为选项数组（无选项时为空数组），questionanswer 为答案';
    };
    const buildPrompt = (types, knowledge) => {
        const typeJson = JSON.stringify(types, null, 1);
        // 只保留章节名与知识点 ID/名称，压低提示词体积
        const pointJson = JSON.stringify(knowledge.subjects.flatMap((subject) => subject.sections.map((section) => ({
            section: section.section,
            points: section.points.map((point) => ({pointid: point.pointid, point: point.point})),
        }))), null, 1);
        const subjectId = Number(subjectSelect.value ?? 0);
        const subjectName = subjectEntries().find((subject) => subject.id === subjectId)?.name ?? '';
        const typeRules = types.map((type) => `- ${type.questype}（questid=${type.questid}）：${typeRule(type.questype)}`).join('\n');
        return `# 任务
请以「${subjectName}」科目为基础，生成一份可以直接导入题库的试题 JSON 数组。只输出 JSON，不要解释文字，不要 Markdown 代码块。

# 题型清单（questiontype 必须填这里的 questid）
${typeJson}

# 各题型的作答规则
${typeRules}

# 知识点清单（questionpoint 必须填这里的 pointid，多个用英文逗号；子题不需要填）
${pointJson}

# 输出格式（字段名不可增删）
[
  {
    "questiontype": 1,
    "question": "题干，可包含 HTML",
    "questionselect": ["选项 A 内容", "选项 B 内容"],
    "questionanswer": "A",
    "questiondescribe": "习题解析",
    "questionlevel": 1,
    "questionpoint": "12,18"
  }
]

# 题帽题格式
{
  "questiontype": 2,
  "question": "题帽或材料内容",
  "questionlevel": 1,
  "questionpoint": "12",
  "children": [
    {
      "questiontype": 1,
      "question": "子题题干",
      "questionselect": ["选项 A 内容", "选项 B 内容"],
      "questionanswer": "A",
      "questiondescribe": "习题解析",
      "questionlevel": 1
    }
  ]
}

# 字段要求
- questiontype 必须取「题型清单」里的 questid，不要自造题型；题干作答方式按上面的题型规则。
- questionpoint 必须是「知识点清单」里的 pointid，多个用英文逗号分隔，不要使用清单之外的 ID。
- questionlevel 只能是 1、2、3，分别代表简单、中等、困难。
- 题目数量 20 道左右，普通题与题帽题自由搭配，题干简洁、答案唯一且正确。
- 所有字符串使用双引号，确保能被 JSON.parse 直接解析。`;
    };
    const openPrompt = async () => {
        const subjectId = Number(subjectSelect.value ?? 0);
        if(!subjectId){
            Pe.utils.error('请先在上方筛选里选择科目，再生成 AI 提示词');
            subjectSelect.scrollIntoView({block: 'center', behavior: 'smooth'});
            if(typeof subjectSelect.focus === 'function') subjectSelect.focus();
            return;
        }
        Pe.utils.showLoading('正在整理题型与知识点……');
        try{
            const knowledge = await loadKnowledge(subjectId);
            promptText.textContent = buildPrompt(questypeList(), knowledge);
            promptModal.open = true;
        }catch(err){
            Pe.utils.error(err.message || '提示词生成失败');
        }finally{
            Pe.utils.hideLoading();
        }
    };
    promptBtn.addEventListener('click', openPrompt);
    notePromptLink?.addEventListener('click', openPrompt);
    closePrompt.addEventListener('click', () => {
        promptModal.open = false;
    });
    copyPrompt.addEventListener('click', async () => {
        const text = promptText.textContent || '';
        let copied = false;
        try{
            if(navigator.clipboard && window.isSecureContext){
                await navigator.clipboard.writeText(text);
                copied = true;
            }
        }catch(err){
            copied = false;
        }
        if(!copied){
            const area = document.createElement('textarea');
            area.value = text;
            area.style.position = 'fixed';
            area.style.top = '-1000px';
            document.body.appendChild(area);
            area.select();
            try{
                copied = document.execCommand('copy');
            }catch(err){
                copied = false;
            }
            area.remove();
        }
        copied ? Pe.utils.success('提示词已复制') : Pe.utils.error('复制失败，请手动选中复制');
    });

})

{/block}
</script>
