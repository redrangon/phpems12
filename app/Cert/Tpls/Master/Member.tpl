{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="领取人员" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="usernameInput" placeholder="用户名" style="width:200px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addBtn" type="primary">添加人员</pe-button>
            <pe-button id="importBtn">批量导入</pe-button>
            <pe-button id="verifyBtn">审核通过</pe-button>
            <pe-button id="delBtn" type="danger">删除选中</pe-button>
        </div>
        <pe-table id="memberTable" selectable row-key="cemid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="memberPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="addDrawer" title="添加人员" placement="right" width="560px">
        <pe-form id="addForm">
            <pe-input label="通行证" label-position="left" label-width="90px" name="cempassport"
                      placeholder="请输入用户通行证 ID" rules="required" required></pe-input>
            <div style="font-size:12px;color:var(--pe-text-color-secondary,#909399);">
                到期时间将按证书的有效期天数自动计算。
            </div>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="editDrawer" title="修改到期时间" placement="right" width="560px">
        <pe-form id="editForm">
            <pe-input id="editPassport" label="通行证" label-position="left" label-width="90px" disabled></pe-input>
            <pe-input label="到期时间" label-position="left" label-width="90px" name="cemexpirytime"
                      type="date" rules="required" required></pe-input>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="importDrawer" title="批量导入" placement="right" width="600px">
        <pe-form id="importForm">
            <pe-select label="导入类型" label-position="left" label-width="90px" name="importType"></pe-select>
            <pe-textarea label="导入数据" label-position="left" label-width="90px" name="importData" rows="8"
                         placeholder="每行一个，需与导入类型匹配" rules="required" required></pe-textarea>
        </pe-form>
    </pe-drawer>
{/block}

<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('member');
    const ceId = new URLSearchParams(location.search).get('ceId') || '';
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '证书', href: 'index.php/cert/master/cert'},
        {label: '领取人员'}
    ];
    const usernameInput = document.getElementById('usernameInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addBtn = document.getElementById('addBtn');
    const importBtn = document.getElementById('importBtn');
    const verifyBtn = document.getElementById('verifyBtn');
    const delBtn = document.getElementById('delBtn');
    const memberTable = document.getElementById('memberTable');
    const memberPager = document.getElementById('memberPager');
    const addDrawer = document.getElementById('addDrawer');
    const addForm = document.getElementById('addForm');
    const editDrawer = document.getElementById('editDrawer');
    const editForm = document.getElementById('editForm');
    const editPassport = document.getElementById('editPassport');
    const importDrawer = document.getElementById('importDrawer');
    const importForm = document.getElementById('importForm');
    const importType = importForm.querySelector('[name="importType"]');
    importType.options = [
        {label: '按用户名导入', value: '1'},
        {label: '按通行证导入', value: '2'},
    ];
    importType.value = '1';
    let editingRow = null;
    let $tablePager = null;

    if(!ceId){
        document.getElementById('mainCard').title = '领取人员（缺少证书参数）';
        Pe.utils.error('缺少证书参数 ceId');
        return;
    }

    const openAdd = () => {
        addForm.reset();
        addForm.setValues({cempassport: ''});
        addDrawer.open = true;
    };

    const openEdit = (row) => {
        editingRow = row;
        editForm.reset();
        editPassport.value = row.cempassport ?? '';
        editForm.setValues({cemexpirytime: (row.cemexpirytime || '').slice(0, 10)});
        editDrawer.open = true;
    };

    const removeRows = async (ids) => {
        if(!ids || ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return;
        }
        const ok = await Pe.utils.confirm({title: '操作确认', content: '确定删除选中的 ' + ids.length + ' 条人员记录吗？'});
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            $tablePager.clearSelectedKeys();
            await getDataList();
        });
    };

    const verifyRows = async () => {
        const ids = $tablePager.getSelectedKeys();
        if(!ids || ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return;
        }
        const ok = await Pe.utils.confirm({title: '操作确认', content: '确定将通过选中的 ' + ids.length + ' 条人员记录吗？'});
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/cert/master/member/verify', {ids});
            $tablePager.clearSelectedKeys();
            await getDataList();
        });
    };

    const statusRender = (value) => String(value) === '1'
        ? html`<span style="display:inline-block;padding:0 8px;line-height:20px;border-radius:10px;font-size:12px;color:#0f9d58;background:#e8f5ee;">已通过</span>`
        : html`<span style="display:inline-block;padding:0 8px;line-height:20px;border-radius:10px;font-size:12px;color:#909399;background:#f2f3f5;">待审核</span>`;

    const columns = [
        {key: 'cemid', title: 'ID', width: '70px'},
        {key: 'cempassport', title: '通行证', width: '180px'},
        {key: 'mname', title: '用户名', width: '140px',
         render: (value) => value || html`<span style="color:#c0c4cc;">-</span>`},
        {key: 'cemsn', title: '证书编号', width: '200px'},
        {key: 'cemtime', title: '领取时间', width: '130px', render: (value) => value || '-'},
        {key: 'cemexpirytime', title: '到期时间', width: '130px', render: (value) => value || '-'},
        {key: 'cemstatus', title: '状态', width: '100px', render: statusRender},
        {key: 'op', title: '操作', width: '170px',
         render: (value, row) => html`
            <span style="display:inline-flex;gap:6px;">
                <pe-button size="sm" @click=${() => openEdit(row)}>修改到期</pe-button>
                <pe-button size="sm" type="danger" @click=${() => removeRows([row.cemid])}>删除</pe-button>
            </span>`},
    ];

    $tablePager = new TablePager(memberTable, memberPager, {
        dataList: 'index.php/cert/master/member/data',
        add: 'index.php/cert/master/member/add',
        modify: 'index.php/cert/master/member/modify',
        delete: 'index.php/cert/master/member/delete',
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
        const username = (usernameInput.value || '').trim();
        if(username)search.username = username;
        return {page: 1, limit: $tablePager.getSearch().limit ?? 20, ceId, search};
    };

    const doSearch = async () => {
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    };

    $tablePager.resetSearch({page: 1, limit: 20, ceId, search: {}});
    await getDataList();

    memberPager.addEventListener('pe-change', async (e) => {
        $tablePager.setSearch({page: e.detail.current, limit: e.detail.pageSize});
        await getDataList();
    });

    searchBtn.addEventListener('click', doSearch);
    usernameInput.addEventListener('keydown', (e) => {
        if(e.key === 'Enter')doSearch();
    });
    resetBtn.addEventListener('click', async () => {
        usernameInput.value = '';
        $tablePager.resetSearch({page: 1, limit: $tablePager.getSearch().limit ?? 20, ceId, search: {}});
        await getDataList();
    });
    addBtn.addEventListener('click', openAdd);
    importBtn.addEventListener('click', () => {
        importForm.reset();
        importForm.setValues({importData: ''});
        importType.value = '1';
        importDrawer.open = true;
    });
    verifyBtn.addEventListener('click', verifyRows);
    delBtn.addEventListener('click', async () => {
        await removeRows($tablePager.getSelectedKeys());
    });

    addDrawer.addEventListener('pe-confirm', async () => {
        const res = await addForm.validate();
        if(!res.valid)return;
        const values = addForm.getValues();
        await Pe.utils.withMessage(async () => {
            await $tablePager.add({ceId, cempassport: values.cempassport});
            $tablePager.setSearch({page: 1});
            addDrawer.close();
            await getDataList();
        });
    });

    editDrawer.addEventListener('pe-confirm', async () => {
        const res = await editForm.validate();
        if(!res.valid)return;
        const values = editForm.getValues();
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify({cemId: editingRow.cemid, cemexpirytime: values.cemexpirytime});
            editDrawer.close();
            await getDataList();
        });
    });

    importDrawer.addEventListener('pe-confirm', async () => {
        const res = await importForm.validate();
        if(!res.valid)return;
        const values = importForm.getValues();
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/cert/master/member/import', {
                ceId,
                importType: values.importType,
                importData: values.importData,
            });
            $tablePager.setSearch({page: 1});
            importDrawer.close();
            await getDataList();
        });
    });
});
{/block}
</script>
