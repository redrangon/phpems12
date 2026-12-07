{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"考场管理","href":"index.php/exam/master/basic"},{"label":"人员管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="{$basic.basic}" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="nameInput" placeholder="姓名" clearable style="width:150px;"></pe-input>
            <pe-input id="passportInput" placeholder="身份证号" clearable style="width:200px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addMemberBtn" type="primary">增加人员</pe-button>
            <pe-button id="delMemberBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="memberTable" selectable row-key="emid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination id="memberPager" current="1" page-size="20" total="0" show-total show-size-changer show-quick-jumper></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="add-drawer" title="增加人员" placement="right" width="480px">
        <pe-form id="add-form">
            <pe-input label="身份证号" label-position="left" label-width="90px" placeholder="请输入身份证号" name="empassport" rules="required" required></pe-input>
            <pe-input label="到期时间" label-position="left" label-width="90px" type="date" name="emendtime" rules="required" required></pe-input>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改人员" placement="right" width="480px">
        <pe-form id="edit-form">
            <input type="hidden" name="emId"/>
            <pe-input label="身份证号" label-position="left" label-width="90px" name="empassport" disabled></pe-input>
            <pe-input label="到期时间" label-position="left" label-width="90px" type="date" name="emendtime" rules="required" required></pe-input>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('basic');
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const memberTable = document.getElementById('memberTable');
    const memberPager = document.getElementById('memberPager');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const addMemberBtn = document.getElementById('addMemberBtn');
    const delMemberBtn = document.getElementById('delMemberBtn');
    const nameInput = document.getElementById('nameInput');
    const passportInput = document.getElementById('passportInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const basicId = Number(new URLSearchParams(location.search).get('basicId') ?? 0);
    if(!basicId){
        Pe.utils.error('缺少考场参数，请从考场管理页进入');
        return;
    }
    const columns = [
        { key:'emid', title:'编号', width:'80px' },
        { key:'mname', title:'姓名', width:'120px' },
        { key:'empassport', title:'身份证号', width:'200px' },
        { key:'emstarttime', title:'加入时间', width:'140px' },
        { key:'emendtime', title:'到期时间', width:'140px' },
        { title:'操作', width:'180px', render:(value,row) => html`
            <pe-button type="primary" size="sm" @click=${() => showEdit(row)}>修改</pe-button>
            <pe-button type="danger" size="sm" @click=${() => showDel(row)}>删除</pe-button>
        ` }
    ];
    const $tablePager = new TablePager(memberTable, memberPager, {
        dataList: 'index.php/exam/master/member/data',
        add: 'index.php/exam/master/member/add',
        modify: 'index.php/exam/master/member/modify',
        delete: 'index.php/exam/master/member/delete'
    }, columns);
    const getDataList = async () => {
        Pe.utils.showLoading('正在加载……');
        try{
            await $tablePager.getDataList();
        }finally{
            Pe.utils.hideLoading();
        }
    };
    const buildSearch = (extra = {}) => ({
        page: 1,
        limit: $tablePager.getSearch().limit ?? 20,
        basicId,
        search: {},
        ...extra
    });
    $tablePager.resetSearch(buildSearch());
    await getDataList();
    memberPager.addEventListener('pe-change', async (e) => {
        $tablePager.setSearch({ page: e.detail.current, limit: e.detail.pageSize });
        await getDataList();
    });
    searchBtn.addEventListener('click', async () => {
        const search = {};
        if(nameInput.value) search.username = nameInput.value;
        if(passportInput.value) search.passport = passportInput.value;
        $tablePager.setSearch({ page: 1, search });
        await getDataList();
    });
    resetBtn.addEventListener('click', async () => {
        nameInput.value = '';
        passportInput.value = '';
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    });
    const showEdit = (row) => {
        editForm.setValues({
            emId: row.emid,
            empassport: row.empassport ?? '',
            emendtime: row.emendtime ?? ''
        });
        editDrawer.open = true;
    };
    const showDel = async (row) => {
        const ok = await Pe.utils.confirm({ title:'操作确认', content:`确定要删除人员「${row.mname || row.empassport}」吗？` });
        if(!ok) return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete([row.emid]);
            await getDataList();
        });
    };
    addMemberBtn.addEventListener('click', () => {
        addForm.reset();
        addDrawer.open = true;
    });
    delMemberBtn.addEventListener('click', async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({ title:'操作确认', content:`确定要删除选中的 ${ids.length} 条人员记录吗？` });
        if(!ok) return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await getDataList();
            $tablePager.clearSelectedKeys();
        });
    });
    addDrawer.addEventListener('pe-confirm', async () => {
        const res = await addForm.validate();
        if(!res.valid) return;
        const values = addForm.getValues();
        values.embasicId = basicId;
        await Pe.utils.withMessage(async () => {
            await $tablePager.add(values);
            $tablePager.setSearch({ page: 1 });
            await getDataList();
            addDrawer.open = false;
        });
    });
    editDrawer.addEventListener('pe-confirm', async () => {
        const res = await editForm.validate();
        if(!res.valid) return;
        const values = editForm.getValues();
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify({ emId: values.emId, emendtime: values.emendtime });
            await getDataList();
            editDrawer.open = false;
        });
    });
})
{/block}
</script>
