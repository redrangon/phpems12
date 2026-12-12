{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"课程","href":"index.php/course/master"},{"label":"科目管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="科目管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordInput" placeholder="输入科目名称" clearable style="width:220px;"></pe-input>
            <pe-tree-select id="categorySearch" placeholder="全部分类" clearable style="width:220px;"></pe-tree-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addSubjectBtn" type="primary">增加科目</pe-button>
            <pe-button id="refreshNumberBtn">刷新人数</pe-button>
            <pe-button id="delSubjectBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="subjectTable" selectable row-key="csid"></pe-table>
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
    <pe-drawer id="add-drawer" title="增加科目" placement="right" width="660px">
        <pe-form id="add-form">
            <pe-input
                    label="科目名称"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入科目名称"
                    name="cstitle"
                    rules="required"
                    required
            ></pe-input>
            <pe-tree-select
                    class="categorySelector"
                    label="所属分类"
                    label-position="left"
                    label-width="90px"
                    placeholder="请选择分类"
                    name="cscatid"
                    rules="required"
                    required
            ></pe-tree-select>
            <pe-thumb
                    label="缩略图"
                    label-position="left"
                    label-width="90px"
                    placeholder="请上传缩略图"
                    name="csthumb"
            ></pe-thumb>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="90px"
                    type="number"
                    placeholder="数字越大越靠前"
                    name="cssequence"
            ></pe-input>
            <pe-radio-group
                    label="进度控制"
                    label-position="left"
                    label-width="90px"
                    name="csprogress"
                    required
                    value="5"
            >
                <pe-radio label="允许" value="0"></pe-radio>
                <pe-radio label="禁止" value="1"></pe-radio>
            </pe-radio-group>
            <pe-radio-group
                    label="人脸对比"
                    label-position="left"
                    label-width="90px"
                    name="csfacetime"
                    required
                    value="5"
            >
                <pe-radio label="不验证" value="0"></pe-radio>
                <pe-radio label="5分钟" value="5"></pe-radio>
                <pe-radio label="10分钟" value="10"></pe-radio>
                <pe-radio label="20分钟" value="20"></pe-radio>
                <pe-radio label="30分钟" value="30"></pe-radio>
                <pe-radio label="60分钟" value="60"></pe-radio>
            </pe-radio-group>
            <pe-textarea
                    label="简介"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入简介"
                    name="csdescribe"
                    rows="4"
            ></pe-textarea>
            <pe-editor
                    label="详细介绍"
                    label-position="left"
                    label-width="90px"
                    name="cstext"
                    height="260px"
            ></pe-editor>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改科目" placement="right" width="660px">
        <pe-form id="edit-form">
            <pe-input
                    label="科目名称"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入科目名称"
                    name="cstitle"
                    rules="required"
                    required
            ></pe-input>
            <pe-tree-select
                    class="categorySelector"
                    label="所属分类"
                    label-position="left"
                    label-width="90px"
                    placeholder="请选择分类"
                    name="cscatid"
                    rules="required"
                    required
            ></pe-tree-select>
            <pe-thumb
                    label="缩略图"
                    label-position="left"
                    label-width="90px"
                    placeholder="请上传缩略图"
                    name="csthumb"
            ></pe-thumb>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="90px"
                    type="number"
                    placeholder="数字越大越靠前"
                    name="cssequence"
            ></pe-input>
            <pe-radio-group
                    label="进度控制"
                    label-position="left"
                    label-width="90px"
                    name="csprogress"
                    required
                    value="5"
            >
                <pe-radio label="允许" value="0"></pe-radio>
                <pe-radio label="禁止" value="1"></pe-radio>
            </pe-radio-group>
            <pe-radio-group
                    label="人脸对比"
                    label-position="left"
                    label-width="90px"
                    name="csfacetime"
                    required
                    value="5"
            >
                <pe-radio label="不验证" value="0"></pe-radio>
                <pe-radio label="5分钟" value="5"></pe-radio>
                <pe-radio label="10分钟" value="10"></pe-radio>
                <pe-radio label="20分钟" value="20"></pe-radio>
                <pe-radio label="30分钟" value="30"></pe-radio>
                <pe-radio label="60分钟" value="60"></pe-radio>
            </pe-radio-group>
            <pe-textarea
                    label="简介"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入简介"
                    name="csdescribe"
                    rows="4"
            ></pe-textarea>
            <pe-editor
                    label="详细介绍"
                    label-position="left"
                    label-width="90px"
                    name="cstext"
                    height="260px"
            ></pe-editor>
            <input type="hidden" name="csid"/>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('subject');
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const subjectTable = document.getElementById('subjectTable');
    const subjectPager = document.getElementById('subjectPager');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const keywordInput = document.getElementById('keywordInput');
    const categorySearch = document.getElementById('categorySearch');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addSubjectBtn = document.getElementById('addSubjectBtn');
    const refreshNumberBtn = document.getElementById('refreshNumberBtn');
    const delSubjectBtn = document.getElementById('delSubjectBtn');
    const store = {
        categories: []
    };
    // 后端 category/tree 返回 {id, title, children}，转换为 pe-tree-select 默认键名
    const normalizeCategoryTree = (nodes = []) => (nodes ?? []).map(node => ({
        value: Number(node.id),
        label: node.title,
        children: Array.isArray(node.children) && node.children.length
            ? normalizeCategoryTree(node.children)
            : undefined
    }));
    const getCategoryOptions = () => store.categories;
    const columns = [
        { key: 'csid', title: '编号', width: '80px'},
        {
            key: 'csthumb',
            title: '缩略图',
            width: '110px',
            render: (value) => value
                ? html`<img src="${value}" style="width:64px;height:44px;object-fit:cover;border-radius:4px;display:block;"/>`
                : html`<span style="color:var(--pe-text-color-secondary,#909399)">无</span>`
        },
        { key: 'cstitle', title: '科目名称'},
        { key: 'catname', title: '所属分类', width: '140px'},
        { key: 'csnumber', title: '学员数', width: '90px'},
        { key: 'cssequence', title: '排序', width: '80px'},
        { key: 'cstime', title: '创建时间', width: '120px'},
        {
            title: '操作',
            width: '240px',
            render: (value,row) => {
                const showEdit = async () => {
                    const selector = editDrawer.querySelector('.categorySelector');
                    selector.options = getCategoryOptions();
                    editForm.reset();
                    editDrawer.open = true;
                    editForm.setValues({
                        csid: row.csid,
                        cstitle: row.cstitle,
                        cscatid: Number(row.cscatid),
                        csthumb: row.csthumb ?? '',
                        csfacetime:Number(row.csfacetime),
                        csprogress:Number(row.csprogress),
                        cssequence: row.cssequence ?? 0,
                        csdescribe: row.csdescribe ?? '',
                        cstext: row.cstext ?? ''
                    });
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${row.cstitle}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.csid]);
                        await getDataList();
                    })
                }
                return html`
                    <a href="index.php/course/master/course?csid=${row.csid}"><pe-button type="primary" size="sm">课程</pe-button></a>
                    <a href="index.php/course/master/member?csId=${row.csid}"><pe-button type="primary" size="sm">学员</pe-button></a>
                    <a href="index.php/course/master/price?csId=${row.csid}"><pe-button type="primary" size="sm">价格</pe-button></a>
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const $tablePager = new TablePager(subjectTable,subjectPager,{
        dataList:'index.php/course/master/subject/data',
        add:'index.php/course/master/subject/add',
        modify:'index.php/course/master/subject/modify',
        delete:'index.php/course/master/subject/delete',
    },columns);

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };
    store.categories = normalizeCategoryTree(await $tablePager.fetch('index.php/course/master/category/tree'));
    categorySearch.options = getCategoryOptions();
    await getDataList();
    subjectPager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    const buildSearch = (extra = {}) => {
        const keyword = String(keywordInput.value ?? '').trim();
        const search = {};
        if(keyword)search.keyword = keyword;
        const cscatid = Number(categorySearch.value ?? 0);
        if(cscatid)search.cscatid = cscatid;
        return {
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            search: { ...search,...extra}
        };
    };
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
        categorySearch.value = null;
        $tablePager.resetSearch({
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            search: {}
        });
        await getDataList();
    });
    addSubjectBtn.addEventListener('click',() => {
        addForm.reset();
        const selector = addDrawer.querySelector('.categorySelector');
        selector.options = getCategoryOptions();
        selector.value = null;
        addDrawer.open = true;
    })
    refreshNumberBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('请先选择科目');
            return false;
        }
        await Pe.utils.withMessage(async () => {
            const res = await $tablePager.fetch('index.php/course/master/member/refresh',{ids});
            await getDataList();
            $tablePager.clearSelectedKeys();
            Pe.utils.success(res?.msg || '刷新成功');
        })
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
        const values = addForm.getValues();
        values.cssequence = Number(values.cssequence || 0);
        await Pe.utils.withMessage(async () => {
            await $tablePager.add(values);
            $tablePager.setSearch({page: 1});
            await getDataList();
            addDrawer.open = false;
        })
    })
    editDrawer.addEventListener('pe-confirm',async() => {
        const res = await editForm.validate();
        if(!res.valid)return;
        const values = editForm.getValues();
        values.csid = Number(values.csid);
        values.cssequence = Number(values.cssequence || 0);
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(values);
            await getDataList();
            editDrawer.open = false;
        })
    })
})
{/block}
</script>
