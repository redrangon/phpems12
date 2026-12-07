{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"题型管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="题型管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordInput" placeholder="输入题型名称" style="width:220px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addQuestypeBtn" type="primary">增加题型</pe-button>
            <pe-button id="delQuestypeBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="questypeTable" selectable row-key="questid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="questypePager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="add-drawer" title="增加题型" placement="right" width="640px">
        <pe-form id="add-form">
            <pe-input
                    label="题型名称"
                    label-position="left"
                    label-width="100px"
                    placeholder="请输入题型名称"
                    name="questype"
                    rules="required"
                    required
            ></pe-input>
            <pe-radio-group
                    id="add-sort"
                    label="题型分类"
                    label-position="left"
                    label-width="100px"
                    name="questsort"
                    value="0"
                    rules="required"
                    required
            ></pe-radio-group>
            <pe-radio-group
                    id="add-choice"
                    label="选项类型"
                    label-position="left"
                    label-width="100px"
                    name="questchoice"
                    value="1"
                    rules="required"
                    required
            ></pe-radio-group>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改题型" placement="right" width="640px">
        <pe-form id="edit-form">
            <pe-input
                    label="题型名称"
                    label-position="left"
                    label-width="100px"
                    placeholder="请输入题型名称"
                    name="questype"
                    rules="required"
                    required
            ></pe-input>
            <pe-radio-group
                    id="edit-sort"
                    label="题型分类"
                    label-position="left"
                    label-width="100px"
                    name="questsort"
                    rules="required"
                    required
            ></pe-radio-group>
            <pe-radio-group
                    id="edit-choice"
                    label="选项类型"
                    label-position="left"
                    label-width="100px"
                    name="questchoice"
                    rules="required"
                    required
            ></pe-radio-group>
            <input type="hidden" name="questid"/>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('questype');
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const questypeTable = document.getElementById('questypeTable');
    const questypePager = document.getElementById('questypePager');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const addSortGroup = document.getElementById('add-sort');
    const addChoiceGroup = document.getElementById('add-choice');
    const editSortGroup = document.getElementById('edit-sort');
    const editChoiceGroup = document.getElementById('edit-choice');
    const keywordInput = document.getElementById('keywordInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addQuestypeBtn = document.getElementById('addQuestypeBtn');
    const delQuestypeBtn = document.getElementById('delQuestypeBtn');
    const muted = (text) => html`<span style="color:var(--pe-text-color-secondary,#909399)">${text}</span>`;

    // 题型分类：0 客观题，1 主观题
    const SORT_OPTIONS = [
        {value: '0', label: '客观题'},
        {value: '1', label: '主观题'},
    ];
    // 选项类型：客观题 1~5，主观题 101 填空（文本框）/ 102 问答（编辑器）
    const CHOICE_OPTIONS = {
        0: [
            {value: '1', label: '单选'},
            {value: '2', label: '多选'},
            {value: '3', label: '不定项'},
            {value: '4', label: '判断'},
            {value: '5', label: '定值填空'},
        ],
        1: [
            {value: '101', label: '文本框'},
            {value: '102', label: '编辑器', disabled: true},
        ],
    };
    const CHOICE_LABEL = {
        0: '无选项',
        1: '单选',
        2: '多选',
        3: '不定项',
        4: '判断',
        5: '定值填空',
        101: '文本框',
        102: '编辑器',
    };
    const CHOICE_HELP = {
        0: '1 单选、2 多选、3 不定项、4 判断、5 定值填空；决定题目的答题方式与判分方式',
        1: '101 用文本框作答；102 用编辑器，编辑器待完善，暂只开放 101',
    };
    const DEFAULT_CHOICE = {0: '1', 1: '101'};

    // 动态创建的 pe-radio 需要直接写属性：组件未监听 value/label 的属性变化
    const createRadio = (name, option) => {
        const radio = document.createElement('pe-radio');
        radio.setAttribute('value', option.value);
        radio.value = String(option.value);
        radio.label = option.label;
        radio.name = name;
        radio.disabled = !!option.disabled;
        return radio;
    };
    // pe-radio-group 每次同步值都会把子项 disabled 重置为 false，这里接管同步结果并固定禁用项
    const lockRadios = (group, values) => {
        group._lockedChoices = new Set(values.map(String));
        if(!group._lockSync){
            const baseSync = group._syncRadios.bind(group);
            group._lockSync = () => {
                baseSync();
                const locked = group._lockedChoices || new Set();
                group.querySelectorAll('pe-radio').forEach((radio) => {
                    const want = locked.has(String(radio.getAttribute('value')));
                    radio.disabled = want;
                    // 组件的 disabled 反射在当前环境不生效，属性补上才能拿到禁用样式
                    if(want !== radio.hasAttribute('disabled')) radio.toggleAttribute('disabled', want);
                });
            };
            group._syncRadios = group._lockSync;
        }
        group._lockSync();
    };
    // 重建 radio 子项并选中 current（current 不在集合内时退回默认值）
    const fillRadios = (group, options, current, radioName, defaultValue) => {
        group.replaceChildren(...options.map((option) => createRadio(radioName, option)));
        const exists = options.some((option) => option.value === String(current ?? ''));
        group.value = exists ? String(current) : String(defaultValue);
        lockRadios(group, options.filter((option) => option.disabled).map((option) => option.value));
    };
    const sortValue = (group) => String(group.value ?? '0') === '1' ? '1' : '0';
    // 编辑存量 102 问答时临时放开 102，保证原值能回显与保存
    const choiceOptions = (sort, allowEssay) => CHOICE_OPTIONS[sort].map((option) => {
        if(option.value === '102' && allowEssay) return {...option, disabled: false};
        return option;
    });
    const applyChoiceOptions = (sortGroup, choiceGroup, radioName, current, allowEssay = false) => {
        const sort = sortValue(sortGroup);
        const options = choiceOptions(sort, allowEssay);
        fillRadios(choiceGroup, options, current, radioName, DEFAULT_CHOICE[sort]);
        choiceGroup.help = CHOICE_HELP[sort];
    };
    const setupSortGroup = (sortGroup, choiceGroup, sortName, choiceName) => {
        fillRadios(sortGroup, SORT_OPTIONS, sortGroup.value || '0', sortName, '0');
        applyChoiceOptions(sortGroup, choiceGroup, choiceName, DEFAULT_CHOICE[sortValue(sortGroup)]);
        sortGroup.addEventListener('pe-change', () => {
            // 切换分类后，选项类型清空并落到该类默认值
            applyChoiceOptions(sortGroup, choiceGroup, choiceName, DEFAULT_CHOICE[sortValue(sortGroup)]);
        });
    };
    setupSortGroup(addSortGroup, addChoiceGroup, 'add-questsort', 'add-questchoice');
    setupSortGroup(editSortGroup, editChoiceGroup, 'edit-questsort', 'edit-questchoice');

    const choiceValueOf = (group) => Number(group.value ?? 0);
    // 校验并整理提交数据：questsort 只允许 0/1，questchoice 必须属于当前分类的可选集合
    const buildPayload = (form, sortGroup, choiceGroup) => {
        const values = form.getValues();
        const sort = sortValue(sortGroup);
        const choice = choiceValueOf(choiceGroup);
        const allowed = choiceOptions(sort, choice === 102).filter((option) => !option.disabled).map((option) => Number(option.value));
        if(!allowed.includes(choice)){
            Pe.utils.error(sort === '1' ? '请选择选项类型：101 填空' : '请选择选项类型');
            return null;
        }
        const payload = {
            questype: String(values.questype ?? '').trim(),
            questsort: Number(sort),
            questchoice: choice,
        };
        if(values.questid !== undefined && values.questid !== '') payload.questid = Number(values.questid);
        return payload;
    };
    const sortText = (value) => Number(value ?? 0) === 1 ? '主观题' : '客观题';
    const choiceText = (value) => {
        const num = Number(value ?? 0);
        const label = CHOICE_LABEL[num];
        return label ? label : muted(`选项 ${num}`);
    };
    const columns = [
        { key: 'questid', title: '编号', width: '80px'},
        { key: 'questype', title: '题型名称', width: '240px'},
        {
            key: 'questsort',
            title: '题型分类',
            width: '110px',
            render: (value) => sortText(value)
        },
        {
            key: 'questchoice',
            title: '选项类型',
            width: '160px',
            render: (value) => choiceText(value)
        },
        {
            title: '操作',
            width: '160px',
            render: (value,row) => {
                const showEdit = () => {
                    const sort = Number(row.questsort ?? 0) === 1 ? '1' : '0';
                    const choice = String(row.questchoice ?? DEFAULT_CHOICE[sort]);
                    editSortGroup.value = sort;
                    applyChoiceOptions(editSortGroup, editChoiceGroup, 'edit-questchoice', choice, choice === '102');
                    editForm.setValues({
                        questid: row.questid,
                        questype: row.questype,
                        questsort: sort,
                        questchoice: choice
                    });
                    editDrawer.open = true;
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除题型【${row.questype}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.questid]);
                        await getDataList();
                    })
                }
                return html`
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const $tablePager = new TablePager(questypeTable,questypePager,{
        dataList:'index.php/exam/master/questype/data',
        add:'index.php/exam/master/questype/add',
        modify:'index.php/exam/master/questype/modify',
        delete:'index.php/exam/master/questype/delete',
    },columns);

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };
    await getDataList();
    questypePager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    const doSearch = async () => {
        const keyword = String(keywordInput.value ?? '').trim();
        $tablePager.resetSearch({
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            search: {keyword}
        });
        await getDataList();
    };
    searchBtn.addEventListener('click',doSearch);
    keywordInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')doSearch();
    });
    resetBtn.addEventListener('click',async () => {
        keywordInput.value = '';
        $tablePager.resetSearch({
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            search: {}
        });
        await getDataList();
    });
    addQuestypeBtn.addEventListener('click',() => {
        addForm.reset();
        addSortGroup.value = '0';
        applyChoiceOptions(addSortGroup, addChoiceGroup, 'add-questchoice', DEFAULT_CHOICE['0']);
        addDrawer.open = true;
    })
    delQuestypeBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 个题型吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await getDataList();
            $tablePager.clearSelectedKeys();
        })
    })
    addDrawer.addEventListener('pe-confirm',async() => {
        const res = await addForm.validate();
        if(!res.valid)return;
        const payload = buildPayload(addForm, addSortGroup, addChoiceGroup);
        if(!payload)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.add(payload);
            $tablePager.setSearch({page: 1});
            await getDataList();
            addDrawer.open = false;
        })
    })
    editDrawer.addEventListener('pe-confirm',async() => {
        const res = await editForm.validate();
        if(!res.valid)return;
        const payload = buildPayload(editForm, editSortGroup, editChoiceGroup);
        if(!payload)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(payload);
            await getDataList();
            editDrawer.open = false;
        })
    })
})
{/block}
</script>
