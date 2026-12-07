{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="学员管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-button id="backSubjectBtn">返回科目</pe-button>
            <pe-input id="userSearchInput" placeholder="按用户名搜索" clearable style="width:200px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <span style="flex:1;"></span>
            <pe-button id="refreshBtn">刷新学员数</pe-button>
            <pe-button id="addMemberBtn" type="primary">增加学员</pe-button>
            <pe-button id="delMemberBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="memberTable" selectable row-key="cmid"></pe-table>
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

    <pe-drawer id="add-drawer" title="增加学员" placement="right" width="760px">
        <pe-form id="add-form">
            <pe-radio-group
                    id="modeGroup"
                    label="添加方式"
                    label-position="left"
                    label-width="90px"
                    name="mode"
                    value="users"
            >
                <pe-radio value="users" label="从用户列表选择"></pe-radio>
                <pe-radio value="passport" label="手动输入通行证"></pe-radio>
            </pe-radio-group>
            <pe-input
                    label="到期时间"
                    label-position="left"
                    label-width="90px"
                    name="endTime"
                    type="date"
                    rules="required"
                    required
            ></pe-input>
            <div id="userPickPane">
                <div style="display:flex;gap:8px;align-items:center;margin-bottom:8px;">
                    <pe-input id="pickKeyword" placeholder="输入用户名搜索" clearable style="flex:1;"></pe-input>
                    <pe-button id="pickSearchBtn" type="primary">搜索</pe-button>
                </div>
                <pe-table id="pickTable" selectable row-key="userpassport"></pe-table>
                <div style="padding-top:8px;display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;">
                    <span id="pickTip" style="color:var(--pe-text-color-secondary,#909399);">已选择 0 人</span>
                    <pe-pagination id="pickPager" current="1" page-size="10" total="0" show-total></pe-pagination>
                </div>
            </div>
            <div id="passportPane" style="display:none;">
                <pe-textarea
                        label="通行证"
                        label-position="left"
                        label-width="90px"
                        name="passports"
                        rows="6"
                        placeholder="可直接填写用户通行证，多个用逗号或换行分隔"
                ></pe-textarea>
            </div>
        </pe-form>
    </pe-drawer>

    <pe-drawer id="edit-drawer" title="修改到期时间" placement="right" width="480px">
        <pe-form id="edit-form">
            <pe-input
                    label="到期时间"
                    label-position="left"
                    label-width="90px"
                    name="cmendtime"
                    type="date"
                    rules="required"
                    required
            ></pe-input>
            <input type="hidden" name="cmId"/>
        </pe-form>
    </pe-drawer>

    <pe-drawer id="progress-drawer" title="学习进度" placement="right" width="860px">
        <pe-table id="progressTable"></pe-table>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('subject');
    const urlParams = new URLSearchParams(location.search);
    const csId = Number(urlParams.get('csId') ?? 0);
    const mainCard = document.getElementById('mainCard');
    const pageCrumb = document.getElementById('pageCrumb');
    if(!csId){
        mainCard.innerHTML = '<div style="padding:40px;text-align:center;color:var(--pe-text-color-secondary,#909399)">缺少科目ID，请从科目管理进入。<p style="margin-top:16px"><a href="index.php/course/master/subject">返回科目管理</a></p></div>';
        pageCrumb.items = [
            {label: '课程', href: 'index.php/course/master'},
            {label: '科目管理', href: 'index.php/course/master/subject'},
            {label: '学员管理'}
        ];
        return;
    }
    const memberTable = document.getElementById('memberTable');
    const memberPager = document.getElementById('memberPager');
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const progressDrawer = document.getElementById('progress-drawer');
    const progressTable = document.getElementById('progressTable');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const modeGroup = document.getElementById('modeGroup');
    const userPickPane = document.getElementById('userPickPane');
    const passportPane = document.getElementById('passportPane');
    const pickTable = document.getElementById('pickTable');
    const pickPager = document.getElementById('pickPager');
    const pickKeyword = document.getElementById('pickKeyword');
    const pickSearchBtn = document.getElementById('pickSearchBtn');
    const pickTip = document.getElementById('pickTip');
    const userSearchInput = document.getElementById('userSearchInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const refreshBtn = document.getElementById('refreshBtn');
    const addMemberBtn = document.getElementById('addMemberBtn');
    const delMemberBtn = document.getElementById('delMemberBtn');
    const backSubjectBtn = document.getElementById('backSubjectBtn');
    const columns = [
        { key: 'cmid', title: '编号', width: '90px'},
        { key: 'cmpassport', title: '通行证', width: '220px'},
        { key: 'mname', title: '姓名', width: '120px'},
        { key: 'cmstarttime', title: '开通时间', width: '130px'},
        { key: 'cmendtime', title: '到期时间', width: '130px'},
        {
            title: '操作',
            width: '260px',
            render: (value,row) => {
                const showEdit = () => {
                    editForm.reset();
                    editDrawer.open = true;
                    editForm.setValues({
                        cmId: row.cmid,
                        cmendtime: row.cmendtime ?? ''
                    });
                }
                const showProgress = async () => {
                    progressTable.data = [];
                    progressDrawer.open = true;
                    await Pe.utils.withMessage(async () => {
                        const rows = await $tablePager.fetch('index.php/course/master/member/progress',{
                            passport: row.cmpassport,
                            csId: csId
                        }) ?? [];
                        progressTable.data = rows;
                    });
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${row.cmpassport}】的学员记录吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.cmid]);
                        await getDataList();
                    })
                }
                return html`
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改到期</pe-button>
                    <pe-button size="sm" @click=${showProgress}>学习进度</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const $tablePager = new TablePager(memberTable,memberPager,{
        dataList:'index.php/course/master/member/data',
        delete:'index.php/course/master/member/delete',
    },columns);

    let subjectTitle = `科目${csId}`;
    try{
        const subject = await $tablePager.fetch('index.php/course/master/subject/item',{csid: csId});
        if(subject?.cstitle)subjectTitle = subject.cstitle;
    }catch(e){}
    pageCrumb.items = [
        {label: '课程', href: 'index.php/course/master'},
        {label: '科目管理', href: 'index.php/course/master/subject'},
        {label: subjectTitle, href: 'index.php/course/master/subject'},
        {label: '学员管理'}
    ];

    const buildSearch = () => {
        const keyword = String(userSearchInput.value ?? '').trim();
        const search = {};
        if(keyword)search.username = keyword;
        return {
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            csId: csId,
            search: search
        };
    };
    const getDataList = async () => {
        Pe.utils.showLoading('正在加载……');
        try{
            await $tablePager.getDataList();
        }finally{
            Pe.utils.hideLoading();
        }
    };
    $tablePager.resetSearch({
        page: 1,
        limit: 20,
        csId: csId,
        search: {}
    });
    await getDataList();
    memberPager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    searchBtn.addEventListener('click',async () => {
        $tablePager.resetSearch(buildSearch());
        await getDataList();
    });
    userSearchInput.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')searchBtn.click();
    });
    resetBtn.addEventListener('click',async () => {
        userSearchInput.value = '';
        $tablePager.resetSearch({
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            csId: csId,
            search: {}
        });
        await getDataList();
    });
    backSubjectBtn.addEventListener('click',() => {
        location.href = 'index.php/course/master/subject';
    });
    refreshBtn.addEventListener('click',async () => {
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/course/master/member/refresh',{csId: csId});
            Pe.utils.success('学员数已刷新');
        })
    });

    // ==================== 候选用户列表 ====================
    const pickColumns = [
        { key: 'userid', title: 'ID', width: '70px'},
        { key: 'username', title: '用户名', width: '150px'},
        { key: 'userpassport', title: '通行证', width: '200px'},
        { key: 'useremail', title: '邮箱'},
        { key: 'usertruename', title: '姓名', width: '110px'},
    ];
    const $pickPager = new TablePager(pickTable,pickPager,{
        dataList:'index.php/user/master/user/data',
    },pickColumns);
    $pickPager.resetSearch({
        page: 1,
        limit: 10,
        search: {}
    });
    const updatePickTip = () => {
        const count = ($pickPager.getSelectedKeys() ?? []).length;
        pickTip.innerText = `已选择 ${count} 人`;
    };
    const loadPick = async () => {
        Pe.utils.showLoading('正在加载用户……');
        try{
            await $pickPager.getDataList();
            updatePickTip();
        }finally{
            Pe.utils.hideLoading();
        }
    };
    let pickLoaded = false;
    pickPager.addEventListener('pe-change',async (e) => {
        $pickPager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await loadPick();
    });
    pickTable.addEventListener('pe-select',updatePickTip);
    pickSearchBtn.addEventListener('click',async () => {
        const keyword = String(pickKeyword.value ?? '').trim();
        const search = {};
        if(keyword)search.username = keyword;
        $pickPager.resetSearch({
            page: 1,
            limit: $pickPager.getSearch().limit ?? 10,
            search: search
        });
        await loadPick();
    });
    pickKeyword.addEventListener('keydown',(e) => {
        if(e.key === 'Enter')pickSearchBtn.click();
    });

    // ==================== 添加方式切换 ====================
    const applyMode = () => {
        const mode = modeGroup.value === 'passport' ? 'passport' : 'users';
        userPickPane.style.display = mode === 'users' ? '' : 'none';
        passportPane.style.display = mode === 'passport' ? '' : 'none';
    };
    modeGroup.addEventListener('pe-change',applyMode);

    addMemberBtn.addEventListener('click',async () => {
        addForm.reset();
        addForm.setValues({
            mode: 'users',
            endTime: ''
        });
        applyMode();
        addDrawer.open = true;
        if(!pickLoaded){
            pickLoaded = true;
            await loadPick();
        }
    });

    const parsePassports = (text) => {
        const result = [];
        String(text ?? '').split(/[\s,，;；]+/).forEach((item) => {
            const passport = item.trim();
            if(passport && !result.includes(passport))result.push(passport);
        });
        return result;
    };

    addDrawer.addEventListener('pe-confirm',async () => {
        const res = await addForm.validate();
        if(!res.valid)return;
        const values = addForm.getValues();
        const endTime = String(values.endTime ?? '').trim();
        if(!endTime){
            Pe.utils.error('请选择到期时间');
            return;
        }
        let mids = [];
        if(modeGroup.value === 'passport'){
            mids = parsePassports(values.passports);
            if(mids.length < 1){
                Pe.utils.error('请输入通行证');
                return;
            }
        }else{
            mids = ($pickPager.getSelectedKeys() ?? []).filter((item) => item !== undefined && item !== null && item !== '');
            if(mids.length < 1){
                Pe.utils.error('请从用户列表中选择用户');
                return;
            }
        }
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/course/master/member/addbypassport',{
                mids: mids,
                csId: csId,
                endTime: endTime
            });
            addDrawer.open = false;
            $pickPager.clearSelectedKeys();
            pickLoaded = false;
            $tablePager.setSearch({page: 1});
            await getDataList();
        })
    });
    addDrawer.addEventListener('pe-close',() => {
        addForm.reset();
        updatePickTip();
    });

    editDrawer.addEventListener('pe-confirm',async () => {
        const res = await editForm.validate();
        if(!res.valid)return;
        const values = editForm.getValues();
        const cmId = Number(values.cmId ?? 0);
        const cmendtime = String(values.cmendtime ?? '').trim();
        if(!cmId){
            Pe.utils.error('参数错误');
            return;
        }
        if(!cmendtime){
            Pe.utils.error('请选择到期时间');
            return;
        }
        await Pe.utils.withMessage(async () => {
            await $tablePager.fetch('index.php/course/master/member/modify',{
                cmId: cmId,
                cmendtime: cmendtime
            });
            editDrawer.open = false;
            await getDataList();
        })
    });

    delMemberBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 条学员记录吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await getDataList();
            $tablePager.clearSelectedKeys();
        })
    });

    progressTable.columns = [
        { key: 'coursetitle', title: '课件', width: '260px'},
        { key: 'logtime', title: '开始时间', width: '170px'},
        { key: 'logendtime', title: '完成时间', width: '170px'},
        {
            key: 'logprogress',
            title: '进度',
            width: '100px',
            render: (value) => html`${value ?? 0}%`
        },
        {
            key: 'logstatus',
            title: '状态',
            width: '110px',
            render: (value) => Number(value) === 1
                ? html`<pe-tag type="success">已完成</pe-tag>`
                : html`<pe-tag>进行中</pe-tag>`
        },
    ];
    progressDrawer.addEventListener('pe-close',() => {
        progressTable.data = [];
    });
})
{/block}
</script>
