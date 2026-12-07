{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="人员管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-input id="nameSearch" placeholder="姓名" clearable style="width:150px;"></pe-input>
            <pe-input id="passportSearch" placeholder="身份证号" clearable style="width:180px;"></pe-input>
            <pe-select id="sexSearch" placeholder="全部性别" clearable style="width:120px;"></pe-select>
            <pe-select id="eduSearch" placeholder="全部学历" clearable style="width:140px;"></pe-select>
            <pe-input id="unitSearch" placeholder="单位全称" clearable style="width:180px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addBtn" type="primary">新增人员</pe-button>
            <pe-button id="delBtn" type="danger">批量删除</pe-button>
        </div>
        <pe-table id="memberTable" selectable row-key="mid"></pe-table>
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
    <pe-drawer id="memberDrawer" title="新增人员" placement="right" width="640px">
        <pe-form id="memberForm">
            <pe-input
                    label="姓名"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入姓名"
                    name="mname"
                    rules="required"
                    required
            ></pe-input>
            <pe-input
                    label="身份证号"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入身份证号"
                    name="mpassport"
                    rules="required"
                    required
            ></pe-input>
            <pe-select
                    label="性别"
                    label-position="left"
                    label-width="110px"
                    placeholder="请选择性别"
                    name="msex"
                    class="sexSelector"
            ></pe-select>
            <pe-input
                    label="出生日期"
                    label-position="left"
                    label-width="110px"
                    type="date"
                    placeholder="请选择日期"
                    name="mbirthday"
            ></pe-input>
            <pe-input
                    label="手机号"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入手机号"
                    name="mphone"
            ></pe-input>
            <pe-input
                    label="地址"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入地址"
                    name="maddress"
            ></pe-input>
            <pe-select
                    label="学历"
                    label-position="left"
                    label-width="110px"
                    placeholder="请选择学历"
                    name="medu"
                    class="eduSelector"
            ></pe-select>
            <pe-select
                    label="政治面貌"
                    label-position="left"
                    label-width="110px"
                    placeholder="请选择政治面貌"
                    name="mpolitic"
                    class="politicSelector"
            ></pe-select>
            <pe-input
                    label="单位全称"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入单位全称"
                    name="munit"
            ></pe-input>
            <pe-input
                    label="公司名称"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入公司名称"
                    name="mcompany"
            ></pe-input>
            <pe-input
                    label="小队名称"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入小队名称"
                    name="mteam"
            ></pe-input>
            <pe-input
                    label="职务"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入职务"
                    name="mjob"
            ></pe-input>
            <pe-input
                    label="职称/技能"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入职称或技能名称"
                    name="mjobtitle"
            ></pe-input>
            <pe-input
                    label="参加工作时间"
                    label-position="left"
                    label-width="110px"
                    type="date"
                    placeholder="请选择日期"
                    name="mjobtime"
            ></pe-input>
            <pe-thumb
                    label="照片"
                    label-position="left"
                    label-width="110px"
                    placeholder="请上传照片"
                    name="mphoto"
                    scope="private"
            ></pe-thumb>
            <input type="hidden" name="mphotoKey"/>
            <pe-thumb
                    label="身份证照片"
                    label-position="left"
                    label-width="110px"
                    placeholder="请上传身份证照片"
                    name="mpassportimg"
                    scope="private"
            ></pe-thumb>
            <input type="hidden" name="mpassportimgKey"/>
            <pe-textarea
                    label="其他情况"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入其他有关情况陈述"
                    name="mtext"
                    rows="3"
            ></pe-textarea>
            <pe-textarea
                    label="工作经历"
                    label-position="left"
                    label-width="110px"
                    placeholder="请输入工作经历"
                    name="mresume"
                    rows="4"
            ></pe-textarea>
            <input type="hidden" name="mid"/>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('member');
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '人员', href: 'index.php/member/master'},
        {label: '人员管理'}
    ];
    const nameSearch = document.getElementById('nameSearch');
    const passportSearch = document.getElementById('passportSearch');
    const sexSearch = document.getElementById('sexSearch');
    const eduSearch = document.getElementById('eduSearch');
    const unitSearch = document.getElementById('unitSearch');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addBtn = document.getElementById('addBtn');
    const delBtn = document.getElementById('delBtn');
    const memberTable = document.getElementById('memberTable');
    const memberPager = document.getElementById('memberPager');
    const memberDrawer = document.getElementById('memberDrawer');
    const memberForm = document.getElementById('memberForm');

    // 私有附件：上传/删除后同步 key 隐藏字段，随表单一起提交
    ['mphoto', 'mpassportimg'].forEach((name) => {
        const thumb = memberForm.querySelector(`pe-thumb[name="${name}"]`);
        const keyInput = memberForm.querySelector(`input[name="${name}Key"]`);
        if (!thumb || !keyInput) return;
        thumb.addEventListener('pe-change', (e) => {
            keyInput.value = e.detail.key ?? '';
        });
    });

    const sexOptions = [
        {label: '男', value: '男'},
        {label: '女', value: '女'},
    ];
    const eduOptions = [
        {label: '高中及以下', value: '高中及以下'},
        {label: '中专', value: '中专'},
        {label: '大专', value: '大专'},
        {label: '本科', value: '本科'},
        {label: '硕士', value: '硕士'},
        {label: '博士', value: '博士'},
    ];
    const politicOptions = [
        {label: '群众', value: '群众'},
        {label: '中共党员', value: '中共党员'},
        {label: '中共预备党员', value: '中共预备党员'},
        {label: '共青团员', value: '共青团员'},
        {label: '民主党派', value: '民主党派'},
    ];
    sexSearch.options = sexOptions;
    eduSearch.options = eduOptions;
    memberDrawer.querySelector('.sexSelector').options = sexOptions;
    memberDrawer.querySelector('.eduSelector').options = eduOptions;
    memberDrawer.querySelector('.politicSelector').options = politicOptions;

    const fmt = (v) => (v && v !== '0000-00-00') ? v : '—';
    const esc = (v) => Pe.utils.escape(v ?? '');
    const columns = [
        { key: 'mid', title: '编号', width: '80px'},
        {
            key: 'mphoto',
            title: '照片',
            width: '90px',
            render: (value,row) => (row.mphotourl || value)
                ? html`<img src="${row.mphotourl || value}" style="width:40px;height:40px;object-fit:cover;border-radius:50%;display:block;"/>`
                : html`<span style="color:var(--pe-text-color-secondary,#909399)">无</span>`
        },
        { key: 'mname', title: '姓名', width: '120px'},
        { key: 'mpassport', title: '身份证号', width: '190px'},
        { key: 'msex', title: '性别', width: '80px', render: (value) => value || '—'},
        { key: 'medu', title: '学历', width: '110px', render: (value) => value || '—'},
        { key: 'munit', title: '单位全称', width: '220px', render: (value) => value || '—'},
        { key: 'mjob', title: '职务', width: '130px', render: (value) => value || '—'},
        { key: 'mphone', title: '手机号', width: '140px', render: (value) => value || '—'},
        { key: 'mtime', title: '添加时间', width: '170px', render: (value) => fmt(value)},
        {
            title: '操作',
            width: '170px',
            render: (value,row) => {
                const showEdit = () => {
                    memberDrawer.title = '修改人员';
                    memberForm.reset();
                    memberDrawer.open = true;
                    memberForm.setValues({
                        mid: row.mid,
                        mname: row.mname ?? '',
                        mpassport: row.mpassport ?? '',
                        msex: row.msex ?? null,
                        mbirthday: row.mbirthday ?? '',
                        mphone: row.mphone ?? '',
                        maddress: row.maddress ?? '',
                        medu: row.medu ?? null,
                        mpolitic: row.mpolitic ?? null,
                        munit: row.munit ?? '',
                        mcompany: row.mcompany ?? '',
                        mteam: row.mteam ?? '',
                        mjob: row.mjob ?? '',
                        mjobtitle: row.mjobtitle ?? '',
                        mjobtime: row.mjobtime ?? '',
                        mphoto: row.mphoto ?? '',
                        mphotoKey: row.mphotokey ?? '',
                        mpassportimg: row.mpassportimg ?? '',
                        mpassportimgKey: row.mpassportimgkey ?? '',
                        mtext: row.mtext ?? '',
                        mresume: row.mresume ?? '',
                    });
                    memberForm.querySelector('pe-thumb[name="mphoto"]').preview = row.mphotourl || '';
                    memberForm.querySelector('pe-thumb[name="mpassportimg"]').preview = row.mpassportimgurl || '';
                };
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${row.mname || row.mpassport}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await tablePager.delete([row.mid]);
                        await getDataList();
                    })
                };
                return html`
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const tablePager = new TablePager(memberTable,memberPager,{
        dataList:'index.php/member/master/member/data',
        add:'index.php/member/master/member/add',
        modify:'index.php/member/master/member/modify',
        delete:'index.php/member/master/member/delete',
    },columns);

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        try{
            await tablePager.getDataList();
        }finally{
            Pe.utils.hideLoading();
        }
    };
    const buildSearch = () => {
        const search = {};
        const name = String(nameSearch.value ?? '').trim();
        const passport = String(passportSearch.value ?? '').trim();
        const unit = String(unitSearch.value ?? '').trim();
        if(name)search.mname = name;
        if(passport)search.mpassport = passport;
        if(unit)search.munit = unit;
        if(sexSearch.value)search.msex = sexSearch.value;
        if(eduSearch.value)search.medu = eduSearch.value;
        return {
            page: 1,
            limit: tablePager.getSearch().limit ?? 20,
            search
        };
    };
    const doSearch = async () => {
        tablePager.resetSearch(buildSearch());
        await getDataList();
    };

    tablePager.resetSearch({page: 1, limit: 20, search: {}});
    await getDataList();

    memberPager.addEventListener('pe-change',async (e) => {
        tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    searchBtn.addEventListener('click',doSearch);
    [nameSearch,passportSearch,unitSearch].forEach((el) => {
        el.addEventListener('keydown',(e) => {
            if(e.key === 'Enter')doSearch();
        });
    });
    resetBtn.addEventListener('click',async () => {
        nameSearch.value = '';
        passportSearch.value = '';
        unitSearch.value = '';
        sexSearch.value = null;
        eduSearch.value = null;
        tablePager.resetSearch({
            page: 1,
            limit: tablePager.getSearch().limit ?? 20,
            search: {}
        });
        await getDataList();
    });

    addBtn.addEventListener('click',() => {
        memberDrawer.title = '新增人员';
        memberForm.reset();
        memberDrawer.open = true;
    });

    memberDrawer.addEventListener('pe-confirm',async () => {
        const res = await memberForm.validate();
        if(!res.valid)return;
        const values = memberForm.getValues();
        const mid = Number(values.mid || 0);
        delete values.mid;
        if(mid > 0)values.mid = mid;
        await Pe.utils.withMessage(async () => {
            if(mid > 0)
            {
                await tablePager.modify(values);
            }
            else
            {
                await tablePager.add(values);
                tablePager.setSearch({page: 1});
            }
            await getDataList();
            memberDrawer.open = false;
        })
    });

    delBtn.addEventListener('click',async () => {
        const ids = tablePager.getSelectedKeys();
        if(ids.length < 1)
        {
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 条记录吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await tablePager.delete(ids);
            await getDataList();
            tablePager.clearSelectedKeys();
        })
    });
})
{/block}
</script>
