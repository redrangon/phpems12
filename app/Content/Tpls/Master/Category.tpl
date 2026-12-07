{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"首页","href":"#"},{"label":"列表页","href":"#"},{"label":"详情页"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="分类管理" hoverable>
        <div style="padding:0 0 10px 0">
            <pe-button id="parentCategoryBtn" type="primary" disabled>上级目录</pe-button>
            <pe-button id="addCategoryBtn" type="primary">增加分类</pe-button>
            <pe-button id="delCategoryBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="categoryTable" selectable row-key="catid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="categoryPager"
                    current="1"
                    page-size="20"
                    total="40"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="add-drawer" title="添加分类" placement="right" width="800px">
        <pe-form id="add-form">
            <pe-input
                    label="分类名称"
                    label-position="left"
                    label-width="80px"
                    placeholder="请输入分类名称"
                    name="catname"
                    rules="required"
                    required
            ></pe-input>
            <pe-thumb
                    label="缩略图"
                    label-position="left"
                    label-width="80px"
                    placeholder="请上传缩略图"
                    name="catthumb"
                    rules="required"
                    required
            ></pe-thumb>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="80px"
                    placeholder="请输入排序"
                    name="catlite"
            ></pe-input>
            <pe-textarea
                    label-position="left"
                    label="简介"
                    label-width="80px"
                    placeholder="请选择"
                    name="catdes"
                    rows="6"
            ></pe-textarea>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改分类" placement="right" width="800px">
        <pe-form id="edit-form">
            <pe-input
                    label="分类名称"
                    label-position="left"
                    label-width="80px"
                    placeholder="请输入分类名称"
                    name="catname"
                    rules="required"
                    required
            ></pe-input>
            <pe-thumb
                    label="缩略图"
                    label-position="left"
                    label-width="80px"
                    placeholder="请上传缩略图"
                    name="catthumb"
                    rules="required"
                    required
            ></pe-thumb>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="80px"
                    placeholder="请输入排序"
                    name="catlite"
            ></pe-input>
            <pe-textarea
                    label-position="left"
                    label="简介"
                    label-width="80px"
                    placeholder="请选择"
                    name="catdes"
                    rows="6"
            ></pe-textarea>
            <input type="hidden" name="catid" />
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
    {block name="masterScript"}
    import TablePager from './resources/components/model/tablepager.js'
    Pe.dom.ready(async function(){
        layOutInit('category');
        const addDrawer = document.getElementById('add-drawer');
        const editDrawer = document.getElementById('edit-drawer');
        const categoryTable = document.getElementById('categoryTable');
        const categoryPager = document.getElementById('categoryPager');
        const addForm = document.getElementById('add-form');
        const editForm = document.getElementById('edit-form');
        const addCategoryBtn = document.getElementById('addCategoryBtn');
        const delCategoryBtn = document.getElementById('delCategoryBtn');
        const parentCategoryBtn = document.getElementById('parentCategoryBtn');
        const store = {
            parentId:0
        };
        const columns = [
            { key: 'catlite', title: '排序', width: '60px', render: (value,row) => {
                    const sortCategory = async function(e){
                        if(Number(e.detail.value) !== Number(value))
                        {
                            await $tablePager.modify({
                                catid: row.catid,
                                catlite: e.detail.value,
                            });
                            await $tablePager.getDataList();
                        }
                    }
                    return html`<pe-input .value=${value} @pe-blur=${sortCategory}></pe-input>`;
                }},
            { key: 'catname', title: '分类名称', width: '180px' },
            { key: 'catdes', title: '简介'},
            {
                title: '操作',
                width: '150px',
                render: (value,row) => {
                    const showEdit = () => {
                        editDrawer.open = true;
                        editForm.setValues(row);
                    }
                    const showDel = async() => {
                        const ok = await Pe.utils.confirm({
                            title: '操作确认',
                            content: `确定要删除吗？`,
                        });

                        if(!ok)return;
                        await Pe.utils.withMessage(async () => {
                            await $tablePager.delete([row.catid]);
                            await $tablePager.getDataList();
                        })
                    }

                    const showChildren = async() => {
                        $tablePager.setSearch({parentid:row.catid});
                        await getDataList();
                        store.parentId = row.catparent??0;
                        parentCategoryBtn.disabled = false;
                    }
                    return html`
                    <pe-button type="primary" size="sm" @click=${showChildren}>子分类</pe-button>
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
                },
            },
        ];
        const $tablePager = new TablePager(categoryTable,categoryPager,{
            data:'index.php/content/master/category/item',
            dataList:'index.php/content/master/category/data',
            add:'index.php/content/master/category/add',
            modify:'index.php/content/master/category/modify',
            delete:'index.php/content/master/category/delete',
        },columns);

        const getDataList = async() => {
            Pe.utils.showLoading('正在加载……');
            await $tablePager.getDataList();
            Pe.utils.hideLoading();
        };
        await getDataList();
        categoryPager.addEventListener('pe-change',async (e) => {
            $tablePager.setSearch({
                page: e.detail.current,
                limit: e.detail.pageSize,
            });
            await getDataList();
        });
        addCategoryBtn.addEventListener('click',() => {
            addForm.reset();
            addDrawer.open = true;
        })
        parentCategoryBtn.addEventListener('click',async () => {
            Pe.utils.showLoading();
            const search = $tablePager.getSearch();
            const parentid = search.parentid??0;
            if(parentid > 0)
            {
                const category = await $tablePager.getData({catid:parentid});
                $tablePager.setSearch({
                    parentid:category.catparent
                });
                store.parentId = category.catparent??0;
                if(store.parentId <= 0)parentCategoryBtn.disabled = true;
                await $tablePager.getDataList();
            }
            Pe.utils.hideLoading();
        })
        delCategoryBtn.addEventListener('click',async () => {
            const ids = $tablePager.getSelectedKeys();
            if(ids.length < 1){
                Pe.utils.error('未选择任何数据');
                return false;
            }
            const ok = await Pe.utils.confirm({
                title: '操作确认',
                content: `确定要删除吗？`,
            });
            if(!ok)return;
            await $tablePager.delete(ids);
            await getDataList();
            $tablePager.clearSelectedKeys();
        })
        addDrawer.addEventListener('pe-confirm',async(e) => {
            const res = await addForm.validate();
            if(!res.valid)return;
            const values = addForm.getValues();
            const search = $tablePager.getSearch();
            values.catparent = search.parentid??0;
            await $tablePager.add(values);
            await getDataList();
            addDrawer.open = false;
        })
        editDrawer.addEventListener('pe-confirm',async(e) => {
            const res = await editForm.validate();
            if(!res.valid)return;
            const values = editForm.getValues();
            await $tablePager.modify(values);
            await getDataList();
            editDrawer.open = false;
        })
    })
    {/block}
</script>