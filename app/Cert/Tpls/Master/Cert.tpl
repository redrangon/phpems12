{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="证书管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="keywordInput" placeholder="凭证名称" style="width:220px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addBtn" type="primary">添加凭证</pe-button>
            <pe-button id="delBtn" type="danger">删除选中数据</pe-button>
        </div>
        <pe-table id="certTable" selectable row-key="ceid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="certPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="certDrawer" title="添加凭证" placement="right" width="800px">
        <pe-form id="certForm">
            <pe-input label="凭证名称" label-position="left" label-width="110px" name="cetitle"
                      placeholder="请输入凭证名称" rules="required" required></pe-input>
            <pe-input label="有效期（天）" label-position="left" label-width="110px" name="cedays"
                      type="number" placeholder="例如 365，用于计算领取后的到期时间"></pe-input>
            <pe-input label="创建时间" label-position="left" label-width="110px" name="cetime"
                      type="date" placeholder="选择生效时间"></pe-input>
            <pe-thumb label="缩略图" label-position="left" label-width="110px" name="cethumb"
                      placeholder="上传缩略图"></pe-thumb>
            <pe-thumb label="证书模板" label-position="left" label-width="110px" name="cetpl"
                      placeholder="上传证书模板图"></pe-thumb>
            <pe-textarea label="版面指令" label-position="left" label-width="110px" name="cetags" rows="8"
                         placeholder="每行一条：txt,x,y,内容,字号 / img,x,y,路径,宽,高 / qrcode,x,y,内容,宽,高。可用变量 {username} {certsn} {ceqtime} {cetitle}，留空则使用默认版式"></pe-textarea>
            <pe-textarea label="简介" label-position="left" label-width="110px" name="cedescribe" rows="3"
                         placeholder="请输入凭证简介"></pe-textarea>
            <pe-editor label="凭证内容" label-position="left" label-width="110px" name="cetext"
                       height="240px" placeholder="请输入凭证内容"></pe-editor>
        </pe-form>
    </pe-drawer>
{/block}

<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('cert');
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '证书'},
        {label: '证书管理'}
    ];
    const keywordInput = document.getElementById('keywordInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addBtn = document.getElementById('addBtn');
    const delBtn = document.getElementById('delBtn');
    const certTable = document.getElementById('certTable');
    const certPager = document.getElementById('certPager');
    const certDrawer = document.getElementById('certDrawer');
    const certForm = document.getElementById('certForm');
    let editingId = null;
    let $tablePager = null;

    const openMember = (row) => {
        location.href = 'index.php/cert/master/member?ceId=' + row.ceid;
    };
    const openEdit = (row) => {
        editingId = row.ceid;
        certDrawer.title = '编辑凭证';
        certForm.reset();
        certForm.setValues({
            cetitle: row.cetitle ?? '',
            cedays: row.cedays === null || row.cedays === undefined ? '' : String(row.cedays),
            cetime: (row.cetime || '').slice(0,10),
            cethumb: row.cethumb ?? '',
            cetpl: row.cetpl ?? '',
            cetags: row.cetags ?? '',
            cedescribe: row.cedescribe ?? '',
            cetext: row.cetext ?? '',
        });
        certDrawer.open = true;
    };
    const openAdd = () => {
        editingId = null;
        certDrawer.title = '添加凭证';
        certForm.reset();
        certForm.setValues({
            cetitle: '', cedays: '', cetime: '', cethumb: '', cetpl: '',
            cetags: '', cedescribe: '', cetext: '',
        });
        certDrawer.open = true;
    };
    const removeRows = async (ids) => {
        if(!ids || ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: '确定删除选中的 ' + ids.length + ' 个凭证吗？该操作会同时删除这些凭证下的人员记录。',
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            $tablePager.clearSelectedKeys();
            await getDataList();
        });
    };

    const columns = [
        {key: 'ceid', title: 'ID', width: '70px'},
        {
            key: 'cethumb', title: '缩略图', width: '100px',
            render: (value) => value
                ? html`<img src="${value}" alt="" style="height:40px;width:60px;object-fit:cover;border-radius:4px;" />`
                : html`<span style="color:#c0c4cc;">-</span>`
        },
        {key: 'cetitle', title: '凭证名称'},
        {
            key: 'cedays', title: '有效期（天）', width: '110px',
            render: (value) => (value === null || value === undefined || value === '') ? '-' : value
        },
        {
            key: 'cetime', title: '创建时间', width: '170px',
            render: (value) => value || '-'
        },
        {
            key: 'op', title: '操作', width: '220px',
            render: (value, row) => html`
                <span style="display:inline-flex;gap:6px;">
                    <pe-button size="sm" type="primary" @click=${() => openMember(row)}>人员</pe-button>
                    <pe-button size="sm" @click=${() => openEdit(row)}>编辑</pe-button>
                    <pe-button size="sm" type="danger" @click=${() => removeRows([row.ceid])}>删除</pe-button>
                </span>
            `
        },
    ];

    $tablePager = new TablePager(certTable,certPager,{
        dataList: 'index.php/cert/master/cert/data',
        add: 'index.php/cert/master/cert/add',
        modify: 'index.php/cert/master/cert/modify',
        delete: 'index.php/cert/master/cert/delete',
    },columns);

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
        const keyword = (keywordInput.value || '').trim();
        if(keyword)search.keyword = keyword;
        return {page: 1, limit: $tablePager.getSearch().limit ?? 20, search};
    };
    const doSearch = async () => {
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    };

    $tablePager.resetSearch({page: 1, limit: 20, search: {}});
    await getDataList();

    certPager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({page: e.detail.current, limit: e.detail.pageSize});
        await getDataList();
    });
    searchBtn.addEventListener('click',doSearch);
    keywordInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')doSearch();
    });
    resetBtn.addEventListener('click',async () => {
        keywordInput.value = '';
        $tablePager.resetSearch({page: 1, limit: $tablePager.getSearch().limit ?? 20, search: {}});
        await getDataList();
    });
    addBtn.addEventListener('click',openAdd);
    delBtn.addEventListener('click',async () => {
        await removeRows($tablePager.getSelectedKeys());
    });

    certDrawer.addEventListener('pe-confirm',async () => {
        const res = await certForm.validate();
        if(!res.valid)return;
        const values = certForm.getValues();
        if(values.cedays !== '' && values.cedays !== null && values.cedays !== undefined){
            values.cedays = Number(values.cedays);
        }
        await Pe.utils.withMessage(async () => {
            if(editingId){
                values.ceid = editingId;
                await $tablePager.modify(values);
            }else{
                await $tablePager.add(values);
                $tablePager.setSearch({page: 1});
            }
            certDrawer.close();
            await getDataList();
        });
    });
});
{/block}
</script>
