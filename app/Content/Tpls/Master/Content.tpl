{extends file="LayOut"}
{block name="masterContent"}
<pe-card thin>
    <pe-breadcrumb items='[{"label":"内容","href":"index.php/content/master"},{"label":"内容管理"}]'></pe-breadcrumb>
</pe-card>
<pe-card title="内容管理" hoverable>
    <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
        <pe-input id="keywordInput" placeholder="输入内容标题" style="width:220px;"></pe-input>
        <pe-tree-select id="categorySearch" clearable placeholder="全部分类" style="width:220px;"></pe-tree-select>
        <pe-select id="statusSearch" clearable placeholder="全部状态" style="width:160px;"></pe-select>
        <pe-button id="searchBtn" type="primary">查询</pe-button>
        <pe-button id="resetBtn">重置</pe-button>
        <pe-button id="addContentBtn" type="primary">新增内容</pe-button>
        <pe-button id="delContentBtn" type="danger">删除所选</pe-button>
    </div>
    <pe-table id="contentTable" selectable row-key="contentid"></pe-table>
    <div style="padding:10px 0;">
        <pe-pagination id="contentPager" current="1" page-size="20" total="0" show-total show-size-changer show-quick-jumper></pe-pagination>
    </div>
</pe-card>

<pe-drawer id="add-drawer" title="新增内容" placement="right" width="960px">
    <pe-form id="add-form">
        <pe-input label="标题" label-position="left" label-width="90px" placeholder="请输入内容标题" name="contenttitle" rules="required" required></pe-input>
        <pe-tree-select class="categorySelector" label="所属分类" label-position="left" label-width="90px" placeholder="请选择分类" name="contentcatid" rules="required" required></pe-tree-select>
        <pe-select class="statusSelector" label="状态" label-position="left" label-width="90px" placeholder="请选择状态" name="contentstatus" rules="required" required></pe-select>
        <pe-input label="标签" label-position="left" label-width="90px" placeholder="多个标签用逗号分隔" name="contenttags"></pe-input>
        <pe-input label="关键词" label-position="left" label-width="90px" placeholder="全文检索关键词" name="contentkeywords"></pe-input>
        <pe-input label="外链" label-position="left" label-width="90px" placeholder="选填，外部链接地址" name="contentlink"></pe-input>
        <pe-thumb label="缩略图" label-position="left" label-width="90px" placeholder="请上传缩略图" name="contentthumb"></pe-thumb>
        <pe-input label="排序" label-position="left" label-width="90px" placeholder="数值越大越靠前" name="contentsequence" value="0"></pe-input>
        <pe-textarea label="简介" label-position="left" label-width="90px" placeholder="请输入内容摘要" name="contentdescribe" rows="4"></pe-textarea>
        <pe-editor label="正文" label-position="left" label-width="90px" placeholder="填写内容正文" name="contenttext"></pe-editor>
    </pe-form>
</pe-drawer>

<pe-drawer id="edit-drawer" title="修改内容" placement="right" width="960px">
    <pe-form id="edit-form">
        <pe-input label="标题" label-position="left" label-width="90px" placeholder="请输入内容标题" name="contenttitle" rules="required" required></pe-input>
        <pe-tree-select class="categorySelector" label="所属分类" label-position="left" label-width="90px" placeholder="请选择分类" name="contentcatid" rules="required" required></pe-tree-select>
        <pe-select class="statusSelector" label="状态" label-position="left" label-width="90px" placeholder="请选择状态" name="contentstatus" rules="required" required></pe-select>
        <pe-input label="标签" label-position="left" label-width="90px" placeholder="多个标签用逗号分隔" name="contenttags"></pe-input>
        <pe-input label="关键词" label-position="left" label-width="90px" placeholder="全文检索关键词" name="contentkeywords"></pe-input>
        <pe-input label="外链" label-position="left" label-width="90px" placeholder="选填，外部链接地址" name="contentlink"></pe-input>
        <pe-thumb label="缩略图" label-position="left" label-width="90px" placeholder="请上传缩略图" name="contentthumb"></pe-thumb>
        <pe-input label="排序" label-position="left" label-width="90px" placeholder="数值越大越靠前" name="contentsequence"></pe-input>
        <pe-textarea label="简介" label-position="left" label-width="90px" placeholder="请输入内容摘要" name="contentdescribe" rows="4"></pe-textarea>
        <pe-editor label="正文" label-position="left" label-width="90px" placeholder="填写内容正文" name="contenttext"></pe-editor>
    </pe-form>
</pe-drawer>
{/block}

<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js';

Pe.dom.ready(async function(){
    layOutInit('content');

    const keywordInput = document.getElementById('keywordInput');
    const categorySearch = document.getElementById('categorySearch');
    const statusSearch = document.getElementById('statusSearch');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addContentBtn = document.getElementById('addContentBtn');
    const delContentBtn = document.getElementById('delContentBtn');
    const contentTable = document.getElementById('contentTable');
    const contentPager = document.getElementById('contentPager');
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');

    const statusOptions = [
        { value: '0', label: '草稿' },
        { value: '1', label: '已发布' },
        { value: '2', label: '已下线' }
    ];
    const statusMeta = {
        '0': { label: '草稿', color: '#8c8f96', bg: '#f2f3f5' },
        '1': { label: '已发布', color: '#0f766e', bg: '#e6f6f4' },
        '2': { label: '已下线', color: '#b45309', bg: '#fdf2d7' }
    };
    const store = { categories: [] };
    let editingId = 0;

    const renderStatus = (value) => {
        const meta = statusMeta[String(value)] || statusMeta['0'];
        return html`<span style="display:inline-block;padding:5px 10px;border-radius:5px;font-size:12px;line-height:18px;color:${meta.color};background:${meta.bg};">${meta.label}</span>`;
    };

    const columns = [
        { key: 'contentid', title: 'ID', width: '70px' },
        { key: 'contentsequence', title: '排序', width: '72px', render: (value, row) => {
                const sortContent = async (e) => {
                    if (Number(e.detail.value) !== Number(value)) {
                        Pe.utils.withMessage(async () => {
                            await $tablePager.modify({
                                contentid: row.contentid,
                                contentsequence: e.detail.value
                            });
                            await getDataList();
                        });
                    }
                };
                return html`<pe-input .value=${value} @pe-blur=${sortContent}></pe-input>`;
            } },
        { key: 'contentthumb', title: '缩略图', width: '92px', render: (value) => value
            ? html`<img src=${value} style="width:64px;height:40px;object-fit:cover;border-radius:4px;display:block;" />`
            : html`<span style="color:#c0c4cc;">-</span>` },
        { key: 'contenttitle', title: '标题' },
        { key: 'catname', title: '分类', width: '130px' },
        { key: 'contentstatus', title: '状态', width: '96px', render: (value) => renderStatus(value) },
        { key: 'contentinputtime', title: '发布时间', width: '170px' },
        { title: '操作', width: '120px', render: (value, row) => {
            const showEdit = () => {
                editingId = row.contentid;
                editDrawer.querySelector('.categorySelector').options = store.categories;
                editDrawer.querySelector('.statusSelector').options = statusOptions;
                editForm.setValues({
                    contenttitle: row.contenttitle ?? '',
                    contentthumb: row.contentthumb ?? '',
                    contentcatid: row.contentcatid ?? null,
                    contenttags: row.contenttags ?? '',
                    contentkeywords: row.contentkeywords ?? '',
                    contentlink: row.contentlink ?? '',
                    contentsequence: row.contentsequence ?? 0,
                    contentstatus: String(row.contentstatus ?? 0),
                    contentdescribe: row.contentdescribe ?? '',
                    contenttext: row.contenttext ?? ''
                });
                editDrawer.open = true;
            };
            const showDel = async () => {
                const ok = await Pe.utils.confirm({ title: '操作确认', content: `确定要删除《${row.contenttitle ?? ''}》吗？` });
                if (!ok) return;
                await Pe.utils.withMessage(async () => {
                    await $tablePager.delete([row.contentid]);
                    await $tablePager.getDataList();
                });
            };
            return html`<pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                        <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>`;
        } }
    ];

    const $tablePager = new TablePager(contentTable, contentPager, {
        data: 'index.php/content/master/content/data',
        dataList: 'index.php/content/master/content/data',
        add: 'index.php/content/master/content/add',
        modify: 'index.php/content/master/content/modify',
        delete: 'index.php/content/master/content/delete'
    }, columns);

    const getDataList = async () => {
        await Pe.utils.withMessage(async () => {
            await $tablePager.getDataList();
        });
    };

    const buildSearch = (extra = {}) => ({
        page: 1,
        limit: $tablePager.getSearch().limit ?? 20,
        search: {},
        ...extra
    });

    const doSearch = async () => {
        const search = {};
        const keyword = String(keywordInput.value ?? '').trim();
        if (keyword) search.keyword = keyword;
        const categoryId = categorySearch.getValue();
        if (categoryId !== '' && categoryId !== null && categoryId !== undefined) search.contentcatid = categoryId;
        const status = statusSearch.value;
        if (status !== '' && status !== null && status !== undefined) search.contentstatus = Number(status);
        $tablePager.resetSearch(buildSearch({ search }));
        await getDataList();
    };

    searchBtn.addEventListener('click', doSearch);
    keywordInput.addEventListener('keydown', (e) => e.key === 'Enter' && doSearch());

    resetBtn.addEventListener('click', async () => {
        keywordInput.value = '';
        statusSearch.value = '';
        categorySearch.value = [];
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    });

    contentPager.addEventListener('pe-change', async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize
        });
        await getDataList();
    });

    addContentBtn.addEventListener('click', () => {
        addForm.reset();
        const addCategory = addDrawer.querySelector('.categorySelector');
        addCategory.options = store.categories;
        addCategory.value = [];
        addDrawer.querySelector('.statusSelector').options = statusOptions;
        addDrawer.open = true;
    });

    const collectValues = (form) => {
        const values = form.getValues();
        return {
            contenttitle: String(values.contenttitle ?? '').trim(),
            contentthumb: values.contentthumb ?? '',
            contentcatid: Number(values.contentcatid ?? 0),
            contenttags: values.contenttags ?? '',
            contentkeywords: values.contentkeywords ?? '',
            contentlink: values.contentlink ?? '',
            contentsequence: Number(values.contentsequence ?? 0) || 0,
            contentstatus: Number(values.contentstatus ?? 0),
            contentdescribe: values.contentdescribe ?? '',
            contenttext: values.contenttext ?? ''
        };
    };

    const checkForm = async (form) => {
        const result = await form.validate();
        if (!result.valid) {
            Pe.utils.error(result.errors?.[0]?.message ?? '请检查表单填写内容');
            return false;
        }
        return true;
    };

    addDrawer.addEventListener('pe-confirm', async () => {
        if (!await checkForm(addForm)) return;
        Pe.utils.withMessage(async () => {
            await $tablePager.add(collectValues(addForm));
            await $tablePager.getDataList();
            addDrawer.open = false;
            addForm.reset();
        });
    });

    editDrawer.addEventListener('pe-confirm', async () => {
        if (!await checkForm(editForm)) return;
        Pe.utils.withMessage(async () => {
            const values = collectValues(editForm);
            values.contentid = editingId;
            await $tablePager.modify(values);
            await $tablePager.getDataList();
            editDrawer.open = false;
        });
    });

    delContentBtn.addEventListener('click', async () => {
        const ids = $tablePager.getSelectedKeys();
        if (!ids || ids.length === 0) {
            Pe.utils.error('请先选择要删除的内容');
            return;
        }
        const ok = await Pe.utils.confirm({ title: '操作确认', content: `确定要删除选中的 ${ids.length} 条内容吗？` });
        if (!ok) return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await $tablePager.getDataList();
        });
    });

    const toTreeOptions = (nodes) => (nodes ?? []).map(node => {
        const item = { label: node.title ?? node.label ?? '', value: node.id ?? node.value };
        const children = toTreeOptions(node.children);
        if (children.length > 0) item.children = children;
        return item;
    });

    const loadCategories = async () => {
        const tree = await $tablePager.fetch('index.php/content/master/category/tree') ?? [];
        store.categories = toTreeOptions(tree);
        categorySearch.options = store.categories;
    };

    statusSearch.options = statusOptions;

    $tablePager.resetSearch(buildSearch());
    await loadCategories();
    await getDataList();
});
{/block}
</script>
