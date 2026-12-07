{extends file="LayOut"}
{block name="masterContent"}
<pe-card thin>
    <pe-breadcrumb items='[{"label":"用户","href":"index.php/user/master"},{"label":"用户组管理"}]'></pe-breadcrumb>
</pe-card>
<pe-card title="用户组管理" hoverable>
    <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom: 10px;">
        <pe-button id="addGroupBtn" type="primary">添加用户组</pe-button>
    </div>
    <pe-table id="groupTable" selectable row-key="groupid"></pe-table>
    <div style="display:flex;align-items:center;justify-content:space-between;padding-top:12px;gap:8px;flex-wrap:wrap;">
        <div style="display:flex;gap:8px;">
            <pe-button id="delGroupBtn" type="danger">删除选中用户组</pe-button>
        </div>
        <pe-pagination id="groupPager" current="1" page-size="20" total="0" show-total show-size-changer></pe-pagination>
    </div>
</pe-card>

<pe-drawer id="addDrawer" title="添加用户组" placement="right" width="520px">
    <pe-form id="addForm">
        <pe-input name="groupname" label="用户组" placeholder="请输入用户组名称" rules="required"></pe-input>
        <pe-textarea name="groupdescribe" label="用户组描述" rows="4" placeholder="请输入用户组描述" required></pe-textarea>
    </pe-form>
</pe-drawer>

<pe-drawer id="editDrawer" title="编辑用户组" placement="right" width="520px">
    <pe-form id="editForm">
        <pe-input name="groupname" label="用户组" placeholder="请输入用户组名称" rules="required"></pe-input>
        <pe-textarea name="groupdescribe" label="用户组描述" rows="4" placeholder="请输入用户组描述" required></pe-textarea>
    </pe-form>
</pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import request from './resources/components/core/pe-request.js';

Pe.dom.ready(async () => {
    layOutInit('group');

    const addGroupBtn = document.getElementById('addGroupBtn');
    const delGroupBtn = document.getElementById('delGroupBtn');
    const groupTable = document.getElementById('groupTable');
    const groupPager = document.getElementById('groupPager');

    const addDrawer = document.getElementById('addDrawer');
    const addForm = document.getElementById('addForm');

    const editDrawer = document.getElementById('editDrawer');
    const editForm = document.getElementById('editForm');

    const pickText = (value) => String(value ?? '').trim();

    const columns = [
        { key: 'groupid', title: 'ID', width: '70px' },
        { key: 'groupname', title: '用户组', width: '200px' },
        {
            title: '默认注册',
            width: '120px',
            render: (value, row) => {
                const isDefault = Number(row.groupdefault) === 1;
                const isAdmin = Number(row.groupmoduleid) === 1;
                return html`
                    <span style="display:inline-flex;align-items:center;gap:6px;"
                          title=${isAdmin ? '管理员用户组不能设为默认注册' : '点击设为默认注册组'}>
                        <pe-radio
                                .checked=${isDefault}
                                .disabled=${isAdmin}
                                @pe-change=${() => setDefaultGroup(row)}
                        ></pe-radio>
                        ${isDefault
                                ? html`<span style="color:var(--pe-color-primary, #3b82f6);font-size:12px;">已默认</span>`
                                : ''}
                    </span>
                `;
            }
        },
        { key: 'groupdescribe', title: '用户组描述' },
        {
            title: '操作',
            width: '180px',
            render: (value, row) => html`
                <div style="display:flex;flex-wrap:wrap;gap:4px;">
                    <pe-button size="sm" type="primary" @click=${() => openEdit(row)}>编辑</pe-button>
                    <pe-button size="sm" type="danger" @click=${() => removeGroups([row.groupid])}>删除</pe-button>
                </div>
            `
        }
    ];

    groupTable.columns = columns;

    // Group::Data 返回全量数组，分页在前端完成
    let allGroups = [];
    let currentPage = 1;
    let currentPageSize = 20;

    const getSelectedIds = () => (groupTable.getSelectedKeys() ?? [])
        .filter((id) => id !== undefined && id !== null && id !== '');

    const syncDelBtn = () => {
        delGroupBtn.disabled = getSelectedIds().length === 0;
    };

    const renderTable = () => {
        const total = allGroups.length;
        const maxPage = Math.max(1, Math.ceil(total / currentPageSize));
        if (currentPage > maxPage) currentPage = maxPage;

        const start = (currentPage - 1) * currentPageSize;
        groupTable.data = allGroups.slice(start, start + currentPageSize);
        groupTable.clearSelection();

        groupPager.total = total;
        groupPager.current = currentPage;
        groupPager.pageSize = currentPageSize;

        syncDelBtn();
    };

    const loadData = async () => {
        const list = await request.post('index.php/user/master/group/data') ?? [];
        allGroups = Array.isArray(list) ? list : [];
        renderTable();
    };

    groupPager.addEventListener('pe-change', (event) => {
        const detail = event.detail ?? {};
        currentPage = Number(detail.current) || 1;
        currentPageSize = Number(detail.pageSize) || currentPageSize;
        renderTable();
    });

    groupTable.addEventListener('pe-select', syncDelBtn);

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

    const setDefaultGroup = async (row) => {
        if (Number(row.groupmoduleid) === 1) {
            Pe.utils.error('管理员用户组不能设为默认注册');
            return;
        }
        if (Number(row.groupdefault) === 1) return;

        let done = false;
        await Pe.utils.withMessage(async () => {
            await request.post('index.php/user/master/group/default', { groupId: row.groupid });
            done = true;
            Pe.utils.success('操作成功');
        });

        // 失败时勾选已被切走，以服务端数据复位
        if (done) await loadData();
        else renderTable();
    };

    addGroupBtn.addEventListener('click', () => {
        addForm.reset();
        addDrawer.open = true;
    });

    addDrawer.addEventListener('pe-confirm', async () => {
        if (!await checkForm(addForm)) return;

        const values = addForm.getValues() ?? {};
        const groupname = pickText(values.groupname);
        const groupdescribe = pickText(values.groupdescribe);

        if (!groupname) {
            Pe.utils.error('请输入用户组名称');
            return;
        }
        if (!groupdescribe) {
            Pe.utils.error('请输入用户组描述');
            return;
        }

        let done = false;
        await Pe.utils.withMessage(async () => {
            await request.post('index.php/user/master/group/add', { groupname, groupdescribe });
            done = true;
            addDrawer.open = false;
            Pe.utils.success('添加成功');
        });

        if (done) await loadData();
    });

    let editingGroup = null;

    const openEdit = (row) => {
        editingGroup = row;
        editForm.setValues({
            groupname: row.groupname ?? '',
            groupdescribe: row.groupdescribe ?? ''
        });
        editDrawer.open = true;
    };

    editDrawer.addEventListener('pe-confirm', async () => {
        if (!editingGroup) return;
        if (!await checkForm(editForm)) return;

        const values = editForm.getValues() ?? {};
        const groupname = pickText(values.groupname);
        const groupdescribe = pickText(values.groupdescribe);

        if (!groupname) {
            Pe.utils.error('请输入用户组名称');
            return;
        }
        if (!groupdescribe) {
            Pe.utils.error('请输入用户组描述');
            return;
        }

        let done = false;
        await Pe.utils.withMessage(async () => {
            await request.post('index.php/user/master/group/modify', {
                groupid: editingGroup.groupid,
                groupname,
                groupdescribe
            });
            done = true;
            editDrawer.open = false;
            Pe.utils.success('修改成功');
        });

        if (done) await loadData();
    });

    const removeGroups = async (ids) => {
        const content = ids.length === 1
            ? '确定要删除该用户组吗？'
            : `确定要删除选中的 ${ids.length} 个用户组吗？`;
        const ok = await Pe.utils.confirm({ title: '操作确认', content });
        if (!ok) return;

        let done = false;
        await Pe.utils.withMessage(async () => {
            await request.post('index.php/user/master/group/delete', { ids });
            done = true;
            Pe.utils.success('删除成功');
        });

        if (done) await loadData();
    };

    delGroupBtn.addEventListener('click', async () => {
        const ids = getSelectedIds();
        if (ids.length === 0) {
            Pe.utils.error('请先选择要删除的用户组');
            return;
        }
        await removeGroups(ids);
    });

    await loadData();
});
{/block}
</script>
