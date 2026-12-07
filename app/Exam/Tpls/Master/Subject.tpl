{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"科目管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="科目管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordInput" placeholder="输入科目名称" style="width:220px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addSubjectBtn" type="primary">增加科目</pe-button>
            <pe-button id="refreshSubjectBtn" disabled>更新缓存</pe-button>
            <pe-button id="delSubjectBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="subjectTable" selectable row-key="subjectid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="subjectPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="add-drawer" title="增加科目" placement="right" width="640px">
        <pe-form id="add-form">
            <pe-input
                    label="科目名称"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入科目名称"
                    name="subject"
                    rules="required"
                    required
            ></pe-input>
            <pe-select
                    class="questypeSelector"
                    label="题型设置"
                    label-position="left"
                    label-width="90px"
                    placeholder="请选择题型"
                    name="subjectsetting"
                    multiple
                    clearable
                    rules="required"
                    required
            ></pe-select>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改科目" placement="right" width="640px">
        <pe-form id="edit-form">
            <pe-input
                    label="科目名称"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入科目名称"
                    name="subject"
                    rules="required"
                    required
            ></pe-input>
            <pe-select
                    class="questypeSelector"
                    label="题型设置"
                    label-position="left"
                    label-width="90px"
                    placeholder="请选择题型"
                    name="subjectsetting"
                    multiple
                    clearable
                    rules="required"
                    required
            ></pe-select>
            <input type="hidden" name="subjectid"/>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
import request from './resources/components/core/pe-request.js'
Pe.dom.ready(async function(){
    layOutInit('subject');
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const subjectTable = document.getElementById('subjectTable');
    const subjectPager = document.getElementById('subjectPager');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const keywordInput = document.getElementById('keywordInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addSubjectBtn = document.getElementById('addSubjectBtn');
    const refreshSubjectBtn = document.getElementById('refreshSubjectBtn');
    const delSubjectBtn = document.getElementById('delSubjectBtn');
    let refreshing = false;
    const store = {
        questypes: []
    };
    const questypeLabel = (id) => store.questypes.find((item) => item.value === Number(id))?.label ?? `题型${id}`;
    // 重算科目下所有章节知识点的题型数量与题目索引
    const refreshSubjectCache = async (ids, label) => {
        if(refreshing)return;
        const ok = await Pe.utils.confirm({
            title: '更新缓存',
            content: `将重算${label}下所有章节知识点的题型数量与题目索引，知识点较多时可能短暂卡顿，确定继续吗？`,
        });
        if(!ok)return;
        refreshing = true;
        refreshSubjectBtn.disabled = true;
        Pe.utils.showLoading('正在更新缓存……');
        try{
            const res = await request.post('index.php/exam/master/subject/refresh', {ids}, {raw: true});
            Pe.utils.success(res?.msg || '缓存已更新');
            // 先清空勾选再重载：列表重绘会丢失勾选框状态，残留选中项容易被误删
            subjectTable.setSelectedKeys([], true);
            await getDataList();
            refreshSubjectBtn.disabled = true;
            delSubjectBtn.disabled = true;
            return true;
        }catch(e){
            Pe.utils.error(e.message || '缓存更新失败');
            return false;
        }finally{
            refreshing = false;
            Pe.utils.hideLoading();
        }
    };
    const columns = [
        { key: 'subjectid', title: '编号', width: '80px'},
        { key: 'subject', title: '科目名称', width: '240px'},
        {
            key: 'subjectsetting',
            title: '题型设置',
            render: (value) => {
                const ids = Array.isArray(value) ? value : [];
                if(ids.length < 1) return html`<span style="color:var(--pe-text-color-secondary,#909399)">未设置</span>`;
                return ids.map((id) => questypeLabel(id)).join('、');
            }
        },
        { key: 'questionnumber', title: '试题数量', width: '100px'},
        { key: 'papernumber', title: '试卷数量', width: '100px'},
        {
            title: '操作',
            width: '320px',
            render: (value,row) => {
                const showEdit = async () => {
                    const selector = editDrawer.querySelector('.questypeSelector');
                    selector.options = store.questypes;
                    editForm.setValues({
                        subjectid: row.subjectid,
                        subject: row.subject,
                        subjectsetting: (Array.isArray(row.subjectsetting) ? row.subjectsetting : []).map(Number)
                    });
                    editDrawer.open = true;
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${row.subject}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.subjectid]);
                        await getDataList();
                    })
                }
                return html`
                    <a href="index.php/exam/master/section?subjectId=${row.subjectid}"><pe-button type="primary" size="sm">下属章节</pe-button></a>
                    <pe-button size="sm" @click=${() => refreshSubjectCache([row.subjectid], `【${row.subject}】科目`)}>更新缓存</pe-button>
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const $tablePager = new TablePager(subjectTable,subjectPager,{
        data:'index.php/exam/master/subject/subject',
        dataList:'index.php/exam/master/subject/data',
        add:'index.php/exam/master/subject/add',
        modify:'index.php/exam/master/subject/modify',
        delete:'index.php/exam/master/subject/delete',
    },columns);

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };
    store.questypes = Object.entries((await $tablePager.fetch('index.php/exam/master/questype/all'))??{})
        .map(([value, item]) => ({label: item.questype ?? `题型${value}`, value: Number(value)}))
        .sort((a, b) => a.value - b.value);
    await getDataList();
    subjectPager.addEventListener('pe-change',async (e) => {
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
    addSubjectBtn.addEventListener('click',() => {
        addForm.reset();
        const selector = addDrawer.querySelector('.questypeSelector');
        selector.options = store.questypes;
        selector.value = [];
        addDrawer.open = true;
    })
    subjectTable.addEventListener('pe-select',(e) => {
        const keys = e.detail?.selectedKeys ?? [];
        if(!refreshing)refreshSubjectBtn.disabled = keys.length < 1;
        delSubjectBtn.disabled = keys.length < 1;
    });
    refreshSubjectBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('请先勾选要更新缓存的科目');
            return;
        }
        const done = await refreshSubjectCache(ids, `选中的 ${ids.length} 个科目`);
        if(done){
            $tablePager.clearSelectedKeys();
            refreshSubjectBtn.disabled = true;
            delSubjectBtn.disabled = true;
        }
    })
    delSubjectBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 个科目吗？`,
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
        await Pe.utils.withMessage(async () => {
            await $tablePager.add(addForm.getValues());
            $tablePager.setSearch({page: 1});
            await getDataList();
            addDrawer.open = false;
        })
    })
    editDrawer.addEventListener('pe-confirm',async() => {
        const res = await editForm.validate();
        if(!res.valid)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(editForm.getValues());
            await getDataList();
            editDrawer.open = false;
        })
    })
})
{/block}
</script>
