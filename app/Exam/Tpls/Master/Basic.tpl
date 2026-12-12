{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"考场管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="考场管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordInput" placeholder="输入考场名称" style="width:180px;"></pe-input>
            <pe-select id="subjectSearch" clearable filterable placeholder="全部科目" style="width:160px;"></pe-select>
            <pe-tree-select id="categorySearch" clearable placeholder="全部分类" style="width:180px;"></pe-tree-select>
            <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
                <pe-button id="searchBtn" type="primary">查询</pe-button>
                <pe-button id="resetBtn">重置</pe-button>
                <pe-button id="addBasicBtn" type="primary">增加考场</pe-button>
                <pe-button id="refreshNumberBtn">刷新人数</pe-button>
                <pe-button id="delBasicBtn" type="danger">删除所选</pe-button>
            </div>
        </div>
        <pe-table id="basicTable" selectable row-key="basicid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="basicPager"
                    current="1"
                    page-size="20"
                    total="40"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-modal id="setting-modal" title="考场设置" width="980px">
        <pe-form id="setting-form">
            <pe-checkbox-tree
                    id="setting-point-tree"
                    label="考试范围"
                    label-position="left"
                    label-width="120px"
                    name="basicpoint"
                    default-expand-all
                    rules="required"
                    required
            ></pe-checkbox-tree>
            <pe-radio-group
                    label="配比设定"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.rulemodel"
                    required
            >
                <pe-radio value="0">考试范围约束题型配比</pe-radio>
                <pe-radio value="1">考试范围不约束题型配比</pe-radio>
            </pe-radio-group>
            <pe-radio-group
                    label="考场模式"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.model"
                    required
            >
                <pe-radio value="0">全功能模式【显示试题库】</pe-radio>
                <pe-radio value="1">练习模式【不显示试题库】</pe-radio>
                <pe-radio value="2">考试模式</pe-radio>
            </pe-radio-group>
            <pe-radio-group
                    label="试题排序"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.changesequence"
                    required
            >
                <pe-radio value="0">正式考试不打乱试题排序</pe-radio>
                <pe-radio value="1">正式考试打乱试题排序</pe-radio>
            </pe-radio-group>
            <pe-tree-select
                    class="paperSelector"
                    label="模拟试卷"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.auto"
                    rules="required"
                    multiple
                    required
            ></pe-tree-select>
            <pe-radio-group
                    label="模拟试卷模板"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.autotemplate"
                    required
            >
                <pe-radio value="0">整页显示</pe-radio>
                <pe-radio value="1">一页一题</pe-radio>
            </pe-radio-group>
            <pe-tree-select
                    class="paperSelector"
                    label="正式试卷"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.self"
                    rules="required"
                    multiple
                    required
            ></pe-tree-select>
            <pe-radio-group
                    label="正式试卷模板"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.selftemplate"
                    required
            >
                <pe-radio value="0">整页显示</pe-radio>
                <pe-radio value="1">一页一题</pe-radio>
            </pe-radio-group>
            <pe-input
                    label="正式考试开始时间"
                    label-position="left"
                    label-width="120px"
                    placeholder="正式考试开始时间"
                    type="datetime-local"
                    name="basicexam.opentime"
            ></pe-input>
            <pe-input
                    label="正式考试结束时间"
                    label-position="left"
                    label-width="120px"
                    placeholder="正式考试开始时间"
                    type="datetime-local"
                    name="basicexam.closetime"
            ></pe-input>
            <pe-radio-group
                    label="未答完题禁止交卷"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.fullsubmit"
                    required
            >
                <pe-radio value="0">关闭</pe-radio>
                <pe-radio value="1">开启</pe-radio>
            </pe-radio-group>
            <pe-radio-group
                    label="正式考试抽卷规则"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.selectrule"
                    required
            >
                <pe-radio value="0">系统随机抽卷</pe-radio>
                <pe-radio value="1">用户手动选卷</pe-radio>
            </pe-radio-group>
            <pe-input
                    label="开考限制"
                    label-position="left"
                    label-width="120px"
                    placeholder="正式考试开始时间"
                    size="10"
                    type="number"
                    name="basicexam.unjointime"
                    rules="required"
                    help="填写分钟数，开考经过设定分钟时间后禁止抽卷，不限请填写0"
                    required
            ></pe-input>
            <pe-input
                    label="限考次数"
                    label-position="left"
                    label-width="120px"
                    placeholder="限考次数"
                    size="10"
                    type="number"
                    name="basicexam.examnumber"
                    rules="required"
                    help="正式考试最多考试次数，不限请填写0"
                    required
            ></pe-input>
            <pe-input
                    label="切屏次数"
                    label-position="left"
                    label-width="120px"
                    placeholder="切屏次数"
                    size="10"
                    type="number"
                    name="basicexam.screennumber"
                    rules="required"
                    help="考试时允许的切屏次数，不限请填写0"
                    required
            ></pe-input>
            <pe-radio-group
                    label="交卷后"
                    label-position="left"
                    label-width="120px"
                    name="basicexam.notviewscore"
                    required
            >
                <pe-radio value="0">直接显示分数</pe-radio>
                <pe-radio value="1">暂不显示分数</pe-radio>
            </pe-radio-group>
            <input type="hidden" name="basicid" />
        </pe-form>
    </pe-modal>
    <pe-drawer id="add-drawer" title="添加考场" placement="right" width="840px">
        <pe-form id="add-form">
            <pe-input
                    label="考场名称"
                    label-position="left"
                    label-width="80px"
                    placeholder="请输入考场名称"
                    name="basic"
                    rules="required"
                    required
            ></pe-input>
            <pe-tree-select
                    class="categorySelector"
                    label="考试分类"
                    label-position="left"
                    label-width="80px"
                    name="basiccatid"
                    rules="required"
                    required
            ></pe-tree-select>
            <pe-select
                    class="subjectSelector"
                    clearable
                    label="考试科目"
                    label-position="left"
                    label-width="80px"
                    name="basicsubjectid"
                    rules="required"
                    required
            ></pe-select>
            <pe-thumb
                    label="缩略图"
                    label-position="left"
                    label-width="80px"
                    placeholder="请上传缩略图"
                    name="basicthumb"
                    rules="required"
                    required
            ></pe-thumb>
            <pe-radio-group
                    label="人脸对比"
                    label-position="left"
                    label-width="80px"
                    name="basicfacetime"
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
                    label-position="left"
                    label="简介"
                    label-width="80px"
                    placeholder="请选择"
                    name="basicdescribe"
                    rows="6"
            ></pe-textarea>
            <pe-editor
                    label-position="left"
                    label="详细介绍"
                    label-width="80px"
                    placeholder="填写详细介绍"
                    name="basictext"
            ></pe-editor>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改考场" placement="right" width="840px">
        <pe-form id="edit-form">
            <pe-input
                    label="考场名称"
                    label-position="left"
                    label-width="80px"
                    placeholder="请输入考场名称"
                    name="basic"
                    rules="required"
                    required
            ></pe-input>
            <pe-tree-select
                    class="categorySelector"
                    label="考试分类"
                    label-position="left"
                    label-width="80px"
                    name="basiccatid"
                    rules="required"
                    required
            ></pe-tree-select>
            <pe-select
                    class="subjectSelector"
                    label="考试科目"
                    clearable
                    label-position="left"
                    label-width="80px"
                    name="basicsubjectid"
                    rules="required"
                    required
            ></pe-select>
            <pe-thumb
                    label="缩略图"
                    label-position="left"
                    label-width="80px"
                    placeholder="请上传缩略图"
                    name="basicthumb"
                    rules="required"
                    required
            ></pe-thumb>
            <pe-radio-group
                    label="人脸对比"
                    label-position="left"
                    label-width="80px"
                    placeholder="人脸对比时间"
                    name="basicfacetime"
                    required
            >
                <pe-radio label="不验证" value="0"></pe-radio>
                <pe-radio label="5分钟" value="5"></pe-radio>
                <pe-radio label="10分钟" value="10"></pe-radio>
                <pe-radio label="20分钟" value="20"></pe-radio>
                <pe-radio label="30分钟" value="30"></pe-radio>
                <pe-radio label="60分钟" value="60"></pe-radio>
            </pe-radio-group>
            <pe-textarea
                    label-position="left"
                    label="简介"
                    label-width="80px"
                    placeholder="填写考场简介"
                    name="basicdescribe"
                    rows="6"
            ></pe-textarea>
            <pe-editor
                    label-position="left"
                    label="详细介绍"
                    label-width="80px"
                    placeholder="填写详细介绍"
                    name="basictext"
            ></pe-editor>
            <input type="hidden" name="basicid" />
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
        const basicTable = document.getElementById('basicTable');
        const basicPager = document.getElementById('basicPager');
        const addForm = document.getElementById('add-form');
        const editForm = document.getElementById('edit-form');
        const settingForm = document.getElementById('setting-form');
        const settingModal = document.getElementById('setting-modal');
        const settingPointsTree = document.getElementById('setting-point-tree');
        const addBasicBtn = document.getElementById('addBasicBtn');
        const refreshNumberBtn = document.getElementById('refreshNumberBtn');
        const delBasicBtn = document.getElementById('delBasicBtn');
        const keywordInput = document.getElementById('keywordInput');
        const subjectSearch = document.getElementById('subjectSearch');
        const categorySearch = document.getElementById('categorySearch');
        const searchBtn = document.getElementById('searchBtn');
        const resetBtn = document.getElementById('resetBtn');
        const store = {
            subjects:[],
            categories:[]
        };
        const columns = [
            { key: 'basic', title: '考场名称'},
            { key: 'basicnumber', title: '人数', width: '60px'},
            { key: 'category', title: '分类', width: '150px'},
            { key: 'subject', title: '科目', width: '150px'},
            {
                title: '操作',
                width: '370px',
                render: (value,row) => {
                    const showEdit = async () => {
                        const categorySelector = editDrawer.querySelector('.categorySelector');
                        editDrawer.querySelector('.subjectSelector').options = store.subjects;
                        categorySelector.options = store.categories;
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

                    const showSetting = async() => {
                        settingModal.open = true;
                        const result = await $tablePager.fetch('index.php/exam/master/basic/item',{basicid:row.basicid});
                        settingForm.setValues({basicexam:result.basicexam,basicid:row.basicid});
                        settingPointsTree.data = result.points??[];
                        const paperClassNodes = document.querySelectorAll('.paperSelector');
                        paperClassNodes.forEach(element => {
                            element.options = result.papers??[];
                        });
                        settingPointsTree.value = Object.keys(result.basicpoint??{ }).flatMap(key =>
                            Array.isArray(result.basicpoint[key]) ? result.basicpoint[key] : []
                        );
                    }
                    return html`
                    <pe-button type="primary" size="sm" @click=${showSetting}>设置</pe-button>
                    <a href="index.php/exam/master/price?basicId=${row.basicid}"><pe-button type="primary" size="sm">价格</pe-button></a>
                    <a href="index.php/exam/master/session?basicId=${row.basicid}"><pe-button type="primary" size="sm">监考</pe-button></a>
                    <a href="index.php/exam/master/decide?basicId=${row.basicid}"><pe-button type="primary" size="sm">批卷</pe-button></a>
                    <a href="index.php/exam/master/member?basicId=${row.basicid}"><pe-button type="primary" size="sm">成员</pe-button></a>
                    <a href="index.php/exam/master/history?basicId=${row.basicid}"><pe-button type="primary" size="sm">成绩</pe-button></a>
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
                },
            },
        ];
        const $tablePager = new TablePager(basicTable,basicPager,{
            data:'index.php/exam/master/basic/item',
            dataList:'index.php/exam/master/basic/data',
            add:'index.php/exam/master/basic/add',
            modify:'index.php/exam/master/basic/modify',
            delete:'index.php/exam/master/basic/delete',
        },columns);

        const getDataList = async() => {
            Pe.utils.showLoading('正在加载……');
            await $tablePager.getDataList();
            Pe.utils.hideLoading();
        };
        const toTreeOptions = (nodes) => (nodes ?? []).map(node => {
            const item = { label: node.title ?? node.label ?? '', value: node.id ?? node.value };
            const children = toTreeOptions(node.children);
            if (children.length > 0) item.children = children;
            return item;
        });
        store.subjects = Object.entries((await $tablePager.fetch('index.php/exam/master/subject/all'))??{}).map(([value, label]) => ({label,value}));
        store.categories = toTreeOptions(await $tablePager.fetch('index.php/exam/master/category/tree'));
        subjectSearch.options = store.subjects;
        categorySearch.options = store.categories;
        const buildSearch = (extra = { }) => ({
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            parentid: $tablePager.getSearch().parentid ?? 0,
            search: {
                //
            },
            ...extra
        });
        $tablePager.resetSearch(buildSearch());
        await getDataList();
        const doSearch = async () => {
            const search = { };
            const keyword = String(keywordInput.value ?? '').trim();
            if(keyword)search.keyword = keyword;
            const subjectId = subjectSearch.value;
            if(subjectId !== '' && subjectId !== null && subjectId !== undefined)search.basicsubjectid = subjectId;
            const categoryId = Array.isArray(categorySearch.value) ? categorySearch.value[0] : categorySearch.value;
            if(categoryId !== '' && categoryId !== null && categoryId !== undefined)search.basiccatid = categoryId;
            $tablePager.resetSearch(buildSearch({search}));
            await getDataList();
        };
        searchBtn.addEventListener('click',doSearch);
        keywordInput.addEventListener('keydown',(e) => {
            if(e.key === 'Enter')doSearch();
        });
        resetBtn.addEventListener('click',async () => {
            keywordInput.value = '';
            subjectSearch.value = '';
            categorySearch.value = [];
            $tablePager.resetSearch(buildSearch());
            await getDataList();
        });
        basicPager.addEventListener('pe-change',async (e) => {
            $tablePager.setSearch({
                page: e.detail.current,
                limit: e.detail.pageSize,
            });
            await getDataList();
        });
        addBasicBtn.addEventListener('click',() => {
            addForm.reset();
            addDrawer.querySelector('.subjectSelector').options = store.subjects;
            addDrawer.querySelector('.categorySelector').options = store.categories;
            addDrawer.open = true;
        })
        delBasicBtn.addEventListener('click',async () => {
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
        refreshNumberBtn.addEventListener('click',async () => {
            const ids = $tablePager.getSelectedKeys();
            if(ids.length < 1){
                Pe.utils.error('请先选择考场');
                return false;
            }
            await Pe.utils.withMessage(async () => {
                const res = await $tablePager.fetch('index.php/exam/master/member/refresh',{ids});
                await $tablePager.getDataList();
                $tablePager.clearSelectedKeys();
                Pe.utils.success(res?.msg || '刷新成功');
            });
        })
        addDrawer.addEventListener('pe-confirm',async(e) => {
            const res = await addForm.validate();
            if(!res.valid)return;
            await Pe.utils.withMessage(async () => {
                const values = addForm.getValues();
                const search = $tablePager.getSearch();
                values.catparent = search.parentid??0;
                await $tablePager.add(values);
                await getDataList();
                addDrawer.open = false;
            })
        })
        editDrawer.addEventListener('pe-confirm',async(e) => {
            const res = await editForm.validate();
            if(!res.valid)return;
            await Pe.utils.withMessage(async () => {
                const values = editForm.getValues();
                await $tablePager.modify(values);
                await getDataList();
                editDrawer.open = false;
            })
        })
        settingModal.addEventListener('pe-confirm',async(e) => {
            const res = await settingForm.validate();
            if(!res.valid)return;
            await Pe.utils.withMessage(async () => {
                const values = settingForm.getValues();
                settingModal.open = false;
                await $tablePager.modify(values);
            })
        })
    })
    {/block}
</script>