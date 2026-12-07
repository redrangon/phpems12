{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pointCrumb"></pe-breadcrumb>
    </pe-card>
    <pe-card title="知识点管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <span id="sectionName" style="font-size:13px;color:var(--pe-text-color-secondary,#909399);margin-right:8px;">章节：加载中……</span>
            <pe-input id="keywordInput" placeholder="输入知识点名称" style="width:220px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addPointBtn" type="primary">增加知识点</pe-button>
            <pe-button id="delPointBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="pointTable" selectable row-key="pointid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="pointPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="add-drawer" title="增加知识点" placement="right" width="640px">
        <pe-form id="add-form">
            <pe-input
                    label="知识点名称"
                    label-position="left"
                    label-width="100px"
                    placeholder="请输入知识点名称"
                    name="point"
                    rules="required"
                    required
            ></pe-input>
            <pe-textarea
                    label="知识点简介"
                    label-position="left"
                    label-width="100px"
                    placeholder="请输入知识点简介"
                    name="pointdescribe"
                    rows="4"
            ></pe-textarea>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="100px"
                    type="number"
                    placeholder="数字越大越靠前"
                    name="pointsequence"
                    value="0"
            ></pe-input>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改知识点" placement="right" width="640px">
        <pe-form id="edit-form">
            <pe-input
                    label="知识点名称"
                    label-position="left"
                    label-width="100px"
                    placeholder="请输入知识点名称"
                    name="point"
                    rules="required"
                    required
            ></pe-input>
            <pe-textarea
                    label="知识点简介"
                    label-position="left"
                    label-width="100px"
                    placeholder="请输入知识点简介"
                    name="pointdescribe"
                    rows="4"
            ></pe-textarea>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="100px"
                    type="number"
                    placeholder="数字越大越靠前"
                    name="pointsequence"
            ></pe-input>
            <input type="hidden" name="pointid"/>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    const params = new URLSearchParams(location.search);
    const sectionId = Number(params.get('sectionId') ?? params.get('sectionid') ?? 0);
    const subjectId = Number(params.get('subjectId') ?? params.get('subjectid') ?? 0);
    layOutInit('subject');
    if(!sectionId){
        Pe.utils.error('缺少章节参数，请从章节管理页进入');
        return;
    }
    const pointCrumb = document.getElementById('pointCrumb');
    const sectionName = document.getElementById('sectionName');
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const pointTable = document.getElementById('pointTable');
    const pointPager = document.getElementById('pointPager');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const keywordInput = document.getElementById('keywordInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addPointBtn = document.getElementById('addPointBtn');
    const delPointBtn = document.getElementById('delPointBtn');
    const muted = (text) => html`<span style="color:var(--pe-text-color-secondary,#909399)">${text}</span>`;
    pointCrumb.items = [
        {label: '考试', href: 'index.php/exam/master'},
        {label: '科目管理', href: 'index.php/exam/master/subject'},
        ...(subjectId ? [{label: '章节管理', href: `index.php/exam/master/section?subjectId=${subjectId}`}] : []),
        {label: '知识点管理'},
    ];
    const normalize = (values) => {
        const data = {...values};
        if(data.pointsequence === '' || data.pointsequence === undefined || data.pointsequence === null) data.pointsequence = 0;
        else data.pointsequence = Number(data.pointsequence);
        return data;
    };
    const columns = [
        { key: 'pointid', title: '编号', width: '80px'},
        { key: 'point', title: '知识点名称', width: '240px'},
        {
            key: 'pointdescribe',
            title: '知识点简介',
            render: (value) => value ? value : muted('未填写')
        },
        { key: 'pointsequence', title: '排序', width: '100px', render: (value,row) => {
                const sortPoint = async function(e){
                    if(Number(e.detail.value) !== Number(value))
                    {
                        await $tablePager.modify({
                            pointid: row.pointid,
                            pointsequence: e.detail.value,
                        });
                        await $tablePager.getDataList();
                    }
                }
                return html`<pe-input .value=${value ?? 0} @pe-blur=${sortPoint}></pe-input>`;
            }},
        {
            title: '操作',
            width: '160px',
            render: (value,row) => {
                const showEdit = () => {
                    editForm.setValues({
                        pointid: row.pointid,
                        point: row.point,
                        pointdescribe: row.pointdescribe ?? '',
                        pointsequence: row.pointsequence
                    });
                    editDrawer.open = true;
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除知识点【${row.point}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.pointid]);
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
    const $tablePager = new TablePager(pointTable,pointPager,{
        dataList:'index.php/exam/master/point/data',
        add:'index.php/exam/master/point/add',
        modify:'index.php/exam/master/point/modify',
        delete:'index.php/exam/master/point/delete',
    },columns);

    const buildSearch = (extra = {}) => ({
        page: 1,
        limit: $tablePager.getSearch().limit ?? 20,
        sectionid: sectionId,
        search: {},
        ...extra
    });
    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };
    if(subjectId){
        const sections = (await $tablePager.fetch('index.php/exam/master/section/all',{subjectid: subjectId})) ?? {};
        sectionName.textContent = sections[sectionId] ? `章节：${sections[sectionId]}` : `章节编号：${sectionId}`;
    }
    else sectionName.textContent = `章节编号：${sectionId}`;
    $tablePager.resetSearch(buildSearch());
    await getDataList();
    pointPager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    const doSearch = async () => {
        const keyword = String(keywordInput.value ?? '').trim();
        $tablePager.resetSearch(buildSearch({search: {keyword}}));
        await getDataList();
    };
    searchBtn.addEventListener('click',doSearch);
    keywordInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')doSearch();
    });
    resetBtn.addEventListener('click',async () => {
        keywordInput.value = '';
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    });
    addPointBtn.addEventListener('click',() => {
        addForm.reset();
        addDrawer.open = true;
    })
    delPointBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 个知识点吗？`,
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
            const data = normalize(addForm.getValues());
            data.pointsectionid = sectionId;
            await $tablePager.add(data);
            $tablePager.setSearch({page: 1});
            await getDataList();
            addDrawer.open = false;
        })
    })
    editDrawer.addEventListener('pe-confirm',async() => {
        const res = await editForm.validate();
        if(!res.valid)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(normalize(editForm.getValues()));
            await getDataList();
            editDrawer.open = false;
        })
    })
})
{/block}
</script>