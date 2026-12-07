{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="价格方案" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-button id="backSubjectBtn">返回科目</pe-button>
            <pe-button id="addPriceBtn" type="primary">增加价格</pe-button>
            <pe-button id="delPriceBtn" type="danger">删除所选</pe-button>
            <span id="totalTip" style="color:var(--pe-text-color-secondary,#909399);padding-left:8px;"></span>
        </div>
        <pe-table id="priceTable" selectable row-key="cpid"></pe-table>
    </pe-card>
    <pe-drawer id="add-drawer" title="增加价格" placement="right" width="560px">
        <pe-form id="add-form">
            <pe-input
                    label="有效天数"
                    label-position="left"
                    label-width="90px"
                    type="number"
                    placeholder="请输入有效天数"
                    name="cpdays"
                    rules="required"
                    required
            ></pe-input>
            <pe-input
                    label="价格"
                    label-position="left"
                    label-width="90px"
                    type="number"
                    placeholder="请输入价格（元）"
                    name="cpamount"
                    rules="required"
                    required
            ></pe-input>
            <input type="hidden" name="cpcsid"/>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改价格" placement="right" width="560px">
        <pe-form id="edit-form">
            <pe-input
                    label="有效天数"
                    label-position="left"
                    label-width="90px"
                    type="number"
                    placeholder="请输入有效天数"
                    name="cpdays"
                    rules="required"
                    required
            ></pe-input>
            <pe-input
                    label="价格"
                    label-position="left"
                    label-width="90px"
                    type="number"
                    placeholder="请输入价格（元）"
                    name="cpamount"
                    rules="required"
                    required
            ></pe-input>
            <input type="hidden" name="cpid"/>
            <input type="hidden" name="cpcsid"/>
        </pe-form>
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
            {label: '价格方案'}
        ];
        return;
    }
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const priceTable = document.getElementById('priceTable');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const addPriceBtn = document.getElementById('addPriceBtn');
    const delPriceBtn = document.getElementById('delPriceBtn');
    const backSubjectBtn = document.getElementById('backSubjectBtn');
    const totalTip = document.getElementById('totalTip');
    const columns = [
        { key: 'cpid', title: '编号', width: '100px'},
        {
            key: 'cpdays',
            title: '有效天数',
            width: '160px',
            render: (value) => html`${value ?? 0} 天`
        },
        {
            key: 'cpamount',
            title: '价格',
            width: '160px',
            render: (value) => html`<span style="color:var(--pe-color-danger,#f56c6c);font-weight:600;">¥${value ?? 0}</span>`
        },
        {
            title: '操作',
            width: '200px',
            render: (value,row) => {
                const showEdit = async () => {
                    editForm.reset();
                    editDrawer.open = true;
                    editForm.setValues({
                        cpid: row.cpid,
                        cpcsid: csId,
                        cpdays: row.cpdays ?? 0,
                        cpamount: row.cpamount ?? 0
                    });
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${row.cpdays} 天 / ¥${row.cpamount}】这条价格吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.cpid]);
                        await loadData();
                    })
                }
                return html`
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const $tablePager = new TablePager(priceTable,null,{
        add:'index.php/course/master/price/add',
        modify:'index.php/course/master/price/modify',
        delete:'index.php/course/master/price/delete',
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
        {label: '价格方案'}
    ];
    const loadData = async() => {
        Pe.utils.showLoading('正在加载……');
        const rows = await $tablePager.fetch('index.php/course/master/price/data',{csId}) ?? [];
        priceTable.data = rows;
        totalTip.innerText = `共 ${rows.length} 条价格方案`;
        Pe.utils.hideLoading();
    };
    await loadData();
    backSubjectBtn.addEventListener('click',() => {
        location.href = 'index.php/course/master/subject';
    });
    addPriceBtn.addEventListener('click',() => {
        addForm.reset();
        addDrawer.open = true;
        addForm.setValues({
            cpcsid: csId,
            cpdays: 30,
            cpamount: 0
        });
    })
    delPriceBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 条价格吗？`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await loadData();
            $tablePager.clearSelectedKeys();
        })
    })
    addDrawer.addEventListener('pe-confirm',async() => {
        const res = await addForm.validate();
        if(!res.valid)return;
        const values = addForm.getValues();
        values.cpcsid = csId;
        values.cpdays = Number(values.cpdays || 0);
        values.cpamount = Number(values.cpamount || 0);
        if(values.cpdays < 1){
            Pe.utils.error('有效天数必须大于 0');
            return;
        }
        await Pe.utils.withMessage(async () => {
            await $tablePager.add(values);
            await loadData();
            addDrawer.open = false;
        })
    })
    editDrawer.addEventListener('pe-confirm',async() => {
        const res = await editForm.validate();
        if(!res.valid)return;
        const values = editForm.getValues();
        values.cpid = Number(values.cpid);
        values.cpcsid = csId;
        values.cpdays = Number(values.cpdays || 0);
        values.cpamount = Number(values.cpamount || 0);
        if(values.cpdays < 1){
            Pe.utils.error('有效天数必须大于 0');
            return;
        }
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(values);
            await loadData();
            editDrawer.open = false;
        })
    })
})
{/block}
</script>
