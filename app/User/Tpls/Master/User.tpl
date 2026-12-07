{extends file="LayOut"}
{block name="masterContent"}
<pe-card thin>
    <pe-breadcrumb items='[{"label":"用户","href":"index.php/user/master"},{"label":"用户管理"}]'></pe-breadcrumb>
</pe-card>
<pe-card title="用户管理" hoverable>
    <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom: 10px;">
        <pe-input id="useridSearch" placeholder="用户ID" style="width:120px;"></pe-input>
        <pe-input id="usernameSearch" placeholder="用户名" style="width:160px;"></pe-input>
        <pe-input id="useremailSearch" placeholder="用户邮箱" style="width:200px;"></pe-input>
        <pe-select id="groupSearch" clearable placeholder="全部用户组" style="width:170px;"></pe-select>
        <pe-input id="rangeStart" type="date" style="width:150px;"></pe-input>
        <span style="color:#8a94a6;">至</span>
        <pe-input id="rangeEnd" type="date" style="width:150px;"></pe-input>
        <pe-button id="searchBtn" type="primary">查询</pe-button>
        <pe-button id="resetBtn">重置</pe-button>
        <span style="flex:1;"></span>
        <pe-button id="addUserBtn" type="primary">添加用户</pe-button>
        <pe-button id="importUserBtn">导入用户</pe-button>
        <pe-button id="downloadTplBtn">下载导入模板</pe-button>
        <input id="importFile" type="file" accept=".xlsx" style="display:none;" />
    </div>
    <pe-table id="userTable" selectable row-key="userid"></pe-table>
    <div style="display:flex;align-items:center;justify-content:space-between;padding-top:12px;gap:8px;flex-wrap:wrap;">
        <div style="display:flex;gap:8px;">
            <pe-button id="delUserBtn" type="danger">删除选中</pe-button>
            <pe-button id="syncUserBtn">同步选中</pe-button>
        </div>
        <pe-pagination id="userPager" current="1" page-size="20" total="0" show-total show-size-changer></pe-pagination>
    </div>
</pe-card>

<pe-drawer id="addDrawer" title="添加用户" placement="right" width="520px">
    <pe-form id="addForm">
        <pe-thumb name="userphoto" label="头像" placeholder="点击上传头像"></pe-thumb>
        <pe-input name="username" label="用户名" placeholder="请输入用户名" rules="required"></pe-input>
        <pe-input name="useremail" label="邮箱" placeholder="请输入邮箱" rules="required|email"></pe-input>
        <pe-input name="userpassword" type="password" label="密码" placeholder="请输入密码，至少6位" rules="required|min:6"></pe-input>
        <pe-select id="addGroupSelect" name="usergroupid" label="用户组" placeholder="请选择用户组"></pe-select>
        <pe-input name="usertruename" label="真实姓名" placeholder="请输入真实姓名"></pe-input>
        <pe-radio-group name="usergender" value="男" label="性别">
            <pe-radio value="男" label="男"></pe-radio>
            <pe-radio value="女" label="女"></pe-radio>
        </pe-radio-group>
    </pe-form>
</pe-drawer>

<pe-drawer id="editDrawer" title="修改用户" placement="right" width="520px">
    <pe-form id="editForm">
        <pe-thumb name="userphoto" label="头像" placeholder="点击上传头像"></pe-thumb>
        <pe-select id="editGroupSelect" name="usergroupid" label="用户组" placeholder="请选择用户组"></pe-select>
        <pe-input name="usertruename" label="真实姓名" placeholder="请输入真实姓名"></pe-input>
        <pe-radio-group name="usergender" value="男" label="性别">
            <pe-radio value="男" label="男"></pe-radio>
            <pe-radio value="女" label="女"></pe-radio>
        </pe-radio-group>
        <pe-input name="userpassport" label="护照号" disabled></pe-input>
    </pe-form>
</pe-drawer>

<pe-drawer id="passwordDrawer" title="修改密码" placement="right" width="420px">
    <pe-form id="passwordForm">
        <pe-input name="password" type="password" label="新密码" placeholder="请输入新密码，至少6位" rules="required|min:6"></pe-input>
    </pe-form>
</pe-drawer>

<pe-drawer id="logDrawer" title="用户日志" placement="right" width="760px">
    <pe-table id="logTable"></pe-table>
    <div style="padding-top:12px;">
        <pe-pagination id="logPager" current="1" page-size="10" total="0" show-total></pe-pagination>
    </div>
</pe-drawer>

<pe-drawer id="coinDrawer" title="消费记录" placement="right" width="760px">
    <div class="user-coin-toolbar">
        <span class="user-coin-tip">充值记录将以负值积分展示。</span>
        <pe-button id="coinRechargeBtn" type="primary" size="sm">积分充值</pe-button>
    </div>
    <pe-table id="coinTable"></pe-table>
    <div style="padding-top:12px;">
        <pe-pagination id="coinPager" current="1" page-size="10" total="0" show-total></pe-pagination>
    </div>
    <div slot="footer" class="user-coin-drawer-footer">
        <pe-button id="coinDrawerClose">关闭</pe-button>
    </div>
</pe-drawer>

<pe-modal id="coinRechargeModal" title="积分充值" width="560px">
    <div class="user-coin-recharge">
        <p class="user-coin-recharge-user">充值用户：<strong id="coinRechargePassport">-</strong></p>
        <p class="user-coin-recharge-tip">充值金额计入用户余额，消费日志按负值积分记录。</p>
        <div class="user-coin-grid" id="coinRechargeGrid">
            <button type="button" class="user-coin-option active" data-amount="10">
                <span class="user-coin-number">10</span>
                <span class="user-coin-unit">积分</span>
            </button>
            <button type="button" class="user-coin-option" data-amount="50">
                <span class="user-coin-number">50</span>
                <span class="user-coin-unit">积分</span>
            </button>
            <button type="button" class="user-coin-option" data-amount="100">
                <span class="user-coin-number">100</span>
                <span class="user-coin-unit">积分</span>
            </button>
            <button type="button" class="user-coin-option" data-amount="200">
                <span class="user-coin-number">200</span>
                <span class="user-coin-unit">积分</span>
            </button>
            <button type="button" class="user-coin-option" data-amount="500">
                <span class="user-coin-number">500</span>
                <span class="user-coin-unit">积分</span>
            </button>
            <button type="button" class="user-coin-option" data-amount="1000">
                <span class="user-coin-number">1000</span>
                <span class="user-coin-unit">积分</span>
            </button>
        </div>
        <p class="user-coin-selected">已选 <strong id="coinRechargeAmount">10</strong> 积分</p>
    </div>
    <div slot="footer" class="user-coin-recharge-footer">
        <pe-button id="coinRechargeCancel">取消</pe-button>
        <pe-button id="coinRechargeSubmit" type="primary">充值</pe-button>
    </div>
</pe-modal>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js';
import request from './resources/components/core/pe-request.js';

Pe.dom.ready(async () => {
    layOutInit('user');

    const useridSearch = document.getElementById('useridSearch');
    const usernameSearch = document.getElementById('usernameSearch');
    const useremailSearch = document.getElementById('useremailSearch');
    const groupSearch = document.getElementById('groupSearch');
    const rangeStart = document.getElementById('rangeStart');
    const rangeEnd = document.getElementById('rangeEnd');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addUserBtn = document.getElementById('addUserBtn');
    const importUserBtn = document.getElementById('importUserBtn');
    const downloadTplBtn = document.getElementById('downloadTplBtn');
    const importFile = document.getElementById('importFile');
    const delUserBtn = document.getElementById('delUserBtn');
    const syncUserBtn = document.getElementById('syncUserBtn');
    const userTable = document.getElementById('userTable');
    const userPager = document.getElementById('userPager');

    const addDrawer = document.getElementById('addDrawer');
    const addForm = document.getElementById('addForm');
    const addGroupSelect = document.getElementById('addGroupSelect');

    const editDrawer = document.getElementById('editDrawer');
    const editForm = document.getElementById('editForm');
    const editGroupSelect = document.getElementById('editGroupSelect');

    const passwordDrawer = document.getElementById('passwordDrawer');
    const passwordForm = document.getElementById('passwordForm');

    const logDrawer = document.getElementById('logDrawer');
    const logTable = document.getElementById('logTable');
    const logPager = document.getElementById('logPager');

    const coinDrawer = document.getElementById('coinDrawer');
    const coinTable = document.getElementById('coinTable');
    const coinPager = document.getElementById('coinPager');
    const coinRechargeBtn = document.getElementById('coinRechargeBtn');
    const coinDrawerClose = document.getElementById('coinDrawerClose');
    const coinRechargeModal = document.getElementById('coinRechargeModal');
    const coinRechargePassport = document.getElementById('coinRechargePassport');
    const coinRechargeGrid = document.getElementById('coinRechargeGrid');
    const coinRechargeAmount = document.getElementById('coinRechargeAmount');
    const coinRechargeCancel = document.getElementById('coinRechargeCancel');
    const coinRechargeSubmit = document.getElementById('coinRechargeSubmit');

    const columns = [
        { key: 'userid', title: 'ID', width: '70px' },
        { key: 'username', title: '用户名', width: '180px' },
        { key: 'userpassport', title: '护照号', width: '220px' },
        { key: 'useremail', title: '邮箱' },
        { key: 'usertruename', title: '真实姓名', width: '130px' },
        { key: 'usercoin', title: '积分', width: '90px' },
        { key: 'groupname', title: '用户组', width: '140px' },
        { key: 'userregtime', title: '注册时间', width: '120px' },
        {
            title: '操作',
            width: '280px',
            render: (value, row) => html`
                <div style="display:flex;flex-wrap:wrap;gap:4px;">
                    <pe-button size="sm" type="primary" @click=${() => logViewer.open(row.userid)}>日志</pe-button>
                    <pe-button size="sm" @click=${() => coinViewer.open(row.userpassport)}>消费</pe-button>
                    <pe-button size="sm" type="primary" @click=${() => openEdit(row)}>编辑</pe-button>
                    <pe-button size="sm" @click=${() => openPassword(row.userid)}>改密</pe-button>
                    <pe-button size="sm" type="danger" @click=${() => deleteRow(row.userid)}>删除</pe-button>
                </div>
            `
        }
    ];

    const urls = {
        data: 'index.php/user/master/user/data',
        dataList: 'index.php/user/master/user/data',
        add: 'index.php/user/master/user/add',
        modify: 'index.php/user/master/user/modify',
        delete: 'index.php/user/master/user/delete'
    };

    const $tablePager = new TablePager(userTable, userPager, urls, columns);

    const pickText = (value) => String(value ?? '').trim();

    const buildSearch = () => {
        const search = {};
        const userid = pickText(useridSearch.value);
        if (userid) search.userid = userid;
        const username = pickText(usernameSearch.value);
        if (username) search.username = username;
        const useremail = pickText(useremailSearch.value);
        if (useremail) search.useremail = useremail;
        const groupid = groupSearch.value;
        if (groupid !== undefined && groupid !== null && groupid !== '') search.groupid = groupid;
        const start = pickText(rangeStart.value);
        const end = pickText(rangeEnd.value);
        if (start && end) search.range = [start, `${end} 23:59:59`];
        return { page: 1, limit: 20, search };
    };

    const getDataList = async () => {
        await Pe.utils.withMessage(async () => {
            await $tablePager.getDataList();
        });
    };

    const doSearch = async () => {
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    };

    const loadGroups = async () => {
        const groups = await $tablePager.fetch('index.php/user/master/group/data') ?? [];
        const options = (groups ?? []).map((group) => ({
            label: group.groupname ?? '',
            value: group.groupid
        }));
        groupSearch.options = options;
        addGroupSelect.options = options;
        editGroupSelect.options = options;
    };

    const collectAddValues = () => {
        const values = addForm.getValues() ?? {};
        return {
            userphoto: values.userphoto ?? '',
            username: pickText(values.username),
            useremail: pickText(values.useremail),
            userpassword: String(values.userpassword ?? ''),
            usergroupid: Number(values.usergroupid ?? 0),
            usertruename: pickText(values.usertruename),
            usergender: values.usergender || '男'
        };
    };

    const checkForm = async (form) => {
        if (typeof form.validate !== 'function') return true;
        const result = await form.validate();
        if (result && result.valid === false) {
            const first = (result.errors ?? []).find((item) => item && item.valid === false);
            Pe.utils.error(first?.message ?? '请检查表单填写是否正确');
            return false;
        }
        return true;
    };

    addUserBtn.addEventListener('click', () => {
        addForm.reset();
        addDrawer.open = true;
    });

    addDrawer.addEventListener('pe-confirm', async () => {
        if (!await checkForm(addForm)) return;
        const values = collectAddValues();
        if (!values.username) {
            Pe.utils.error('请输入用户名');
            return;
        }
        if (!values.useremail) {
            Pe.utils.error('请输入邮箱');
            return;
        }
        if (values.userpassword.length < 6) {
            Pe.utils.error('密码不能少于6位');
            return;
        }
        if (!values.usergroupid) {
            Pe.utils.error('请选择用户组');
            return;
        }
        await Pe.utils.withMessage(async () => {
            await $tablePager.add(values);
            addDrawer.open = false;
            await $tablePager.getDataList();
        });
    });

    let editingUser = null;

    const openEdit = (row) => {
        editingUser = row;
        editForm.setValues({
            userphoto: row.userphoto ?? '',
            usergroupid: row.usergroupid ?? '',
            usertruename: row.usertruename ?? '',
            usergender: row.usergender || '男',
            userpassport: row.userpassport ?? ''
        });
        editDrawer.open = true;
    };

    editDrawer.addEventListener('pe-confirm', async () => {
        if (!editingUser) return;
        const values = editForm.getValues() ?? {};
        const groupid = Number(values.usergroupid ?? 0);
        if (!groupid) {
            Pe.utils.error('请选择用户组');
            return;
        }
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify({
                userId: editingUser.userid,
                userphoto: values.userphoto ?? '',
                usergroupid: groupid,
                usertruename: pickText(values.usertruename),
                usergender: values.usergender || '男',
                userpassport: editingUser.userpassport ?? ''
            });
            editDrawer.open = false;
            await $tablePager.getDataList();
        });
    });

    let passwordUserid = null;

    const openPassword = (userid) => {
        passwordUserid = userid;
        passwordForm.reset();
        passwordDrawer.open = true;
    };

    passwordDrawer.addEventListener('pe-confirm', async () => {
        if (!passwordUserid) return;
        const values = passwordForm.getValues() ?? {};
        const password = String(values.password ?? '');
        if (password.length < 6) {
            Pe.utils.error('密码不能少于6位');
            return;
        }
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/user/master/user/password', {
                userid: passwordUserid,
                password
            });
            passwordDrawer.open = false;
            Pe.utils.success('修改密码成功');
        });
    });

    const deleteRow = async (userid) => {
        const ok = await Pe.utils.confirm({ title: '操作确认', content: '确定要删除该用户吗？' });
        if (!ok) return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete([userid]);
            await $tablePager.getDataList();
        });
    };

    const getSelectedIds = () => ($tablePager.getSelectedKeys() ?? []).filter((id) => id !== undefined && id !== null && id !== '');

    searchBtn.addEventListener('click', doSearch);

    resetBtn.addEventListener('click', async () => {
        useridSearch.value = '';
        usernameSearch.value = '';
        useremailSearch.value = '';
        groupSearch.value = '';
        rangeStart.value = '';
        rangeEnd.value = '';
        await doSearch();
    });

    delUserBtn.addEventListener('click', async () => {
        const ids = getSelectedIds();
        if (ids.length === 0) {
            Pe.utils.error('请先选择要删除的用户');
            return;
        }
        const ok = await Pe.utils.confirm({ title: '操作确认', content: `确定要删除选中的 ${ids.length} 个用户吗？` });
        if (!ok) return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await $tablePager.getDataList();
        });
    });

    syncUserBtn.addEventListener('click', async () => {
        const ids = getSelectedIds();
        if (ids.length === 0) {
            Pe.utils.error('请先选择要同步的用户');
            return;
        }
        const ok = await Pe.utils.confirm({ title: '操作确认', content: `确定要同步选中的 ${ids.length} 个用户吗？` });
        if (!ok) return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/user/master/user/sync', { ids });
            await $tablePager.getDataList();
        });
    });

    const createRecordViewer = ({ drawer, table, pager, url, keyName, columns: recordColumns }) => {
        let key = null;
        let page = 1;
        let limit = 10;
        table.columns = recordColumns;
        const load = async (resetPage = false) => {
            if (resetPage) page = 1;
            const result = await request.post(url, { [keyName]: key, page, limit }) ?? {};
            table.data = result.data ?? [];
            pager.total = result.total ?? 0;
            pager.current = result.page ?? page;
            pager.pageSize = result.limit ?? limit;
            page = result.page ?? page;
            limit = result.limit ?? limit;
        };
        pager.addEventListener('pe-change', (event) => {
            page = event.detail.current ?? page;
            limit = event.detail.pageSize ?? limit;
            Pe.utils.withMessage(load);
        });
        drawer.addEventListener('pe-close', () => {
            table.data = [];
        });
        return {
            async open(value) {
                key = value;
                page = 1;
                limit = 10;
                drawer.open = true;
                await Pe.utils.withMessage(load);
            },
            async reload(resetPage = false) {
                if (key === null || key === undefined || key === '') return;
                await load(resetPage);
            },
            getKey() {
                return key;
            }
        };
    };

    const logViewer = createRecordViewer({
        drawer: logDrawer,
        table: logTable,
        pager: logPager,
        url: 'index.php/user/master/user/log',
        keyName: 'userid',
        columns: [
            { key: 'ultime', title: '时间', width: '170px' },
            { key: 'ulip', title: 'IP', width: '140px' },
            { key: 'ulcliect', title: '客户端' }
        ]
    });

    const coinViewer = createRecordViewer({
        drawer: coinDrawer,
        table: coinTable,
        pager: coinPager,
        url: 'index.php/user/master/coin/data',
        keyName: 'passport',
        columns: [
            { key: 'ueid', title: '流水号', width: '80px' },
            { key: 'uedescribe', title: '消费记录' },
            { key: 'ueamount', title: '消费积分', width: '100px' },
            { key: 'uetime', title: '消费时间', width: '170px' }
        ]
    });

    let selectedCoin = 10;
    let rechargeSubmitting = false;

    const setRechargeAmount = (amount) => {
        selectedCoin = Number(amount) || 10;
        coinRechargeAmount.textContent = String(selectedCoin);
        coinRechargeGrid.querySelectorAll('.user-coin-option').forEach((option) => {
            option.classList.toggle('active', Number(option.dataset.amount) === selectedCoin);
        });
    };

    const openCoinRecharge = () => {
        const passport = coinViewer.getKey();
        if (!passport) {
            Pe.utils.error('请先打开一个用户的消费记录');
            return;
        }
        coinRechargePassport.textContent = passport;
        rechargeSubmitting = false;
        coinRechargeSubmit.loading = false;
        setRechargeAmount(10);
        coinRechargeModal.open = true;
    };

    coinRechargeBtn.addEventListener('click', openCoinRecharge);
    coinDrawerClose.addEventListener('click', () => {
        coinDrawer.open = false;
    });
    coinRechargeCancel.addEventListener('click', () => {
        coinRechargeModal.open = false;
    });
    coinRechargeGrid.addEventListener('click', (event) => {
        const option = event.target.closest('.user-coin-option');
        if (!option) return;
        setRechargeAmount(option.dataset.amount);
    });
    coinRechargeModal.addEventListener('pe-close', () => {
        rechargeSubmitting = false;
        coinRechargeSubmit.loading = false;
    });

    coinRechargeSubmit.addEventListener('click', async () => {
        if (rechargeSubmitting) return;
        const passport = coinViewer.getKey();
        if (!passport) {
            Pe.utils.error('请先打开一个用户的消费记录');
            return;
        }
        const coin = Number(selectedCoin);
        if (!Number.isInteger(coin) || coin <= 0) {
            Pe.utils.error('请选择有效的充值额度');
            return;
        }

        rechargeSubmitting = true;
        coinRechargeSubmit.loading = true;
        try {
            await Pe.utils.withMessage(async () => {
                await request.post('index.php/user/master/coin/save', { passport, coin });
                coinRechargeModal.open = false;
                await coinViewer.reload(true);
                await $tablePager.getDataList();
                Pe.utils.success(`已为 ${passport} 充值 ${coin} 积分`);
            });
        } finally {
            rechargeSubmitting = false;
            coinRechargeSubmit.loading = false;
        }
    });

    downloadTplBtn.addEventListener('click', () => {
        window.location.href = 'storage/tmp/user_import_template.xlsx';
    });

    importUserBtn.addEventListener('click', () => importFile.click());

    importFile.addEventListener('change', async () => {
        const file = importFile.files?.[0] ?? null;
        importFile.value = '';
        if (!file) return;
        if (!/\.xlsx$/i.test(file.name)) {
            Pe.utils.error('请选择 .xlsx 格式的文件');
            return;
        }
        const formData = new FormData();
        formData.append('file', file);
        await Pe.utils.withMessage(async () => {
            await request.post('index.php/user/master/user/import', formData);
            await $tablePager.getDataList();
        });
    });

    $tablePager.resetSearch(buildSearch());
    await loadGroups();
    await getDataList();
});
{/block}
</script>
