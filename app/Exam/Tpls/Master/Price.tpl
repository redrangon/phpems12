{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"考场管理","href":"index.php/exam/master/basic"},{"label":"价格管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="{$basic.basic}" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-button id="addPriceBtn" type="primary">增加价格</pe-button>
            <pe-button id="delPriceBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="priceTable" selectable row-key="epid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="pricePager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="add-drawer" title="增加价格" placement="right" width="480px">
        <pe-form id="add-form">
            <pe-input
                    label="有效天数"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入有效天数"
                    type="number"
                    name="epdays"
                    rules="required"
                    required
            ></pe-input>
            <pe-input
                    label="金额"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入金额"
                    type="number"
                    name="epamount"
                    rules="required"
                    required
            ></pe-input>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改价格" placement="right" width="480px">
        <pe-form id="edit-form">
            <pe-input
                    label="有效天数"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入有效天数"
                    type="number"
                    name="epdays"
                    rules="required"
                    required
            ></pe-input>
            <pe-input
                    label="金额"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入金额"
                    type="number"
                    name="epamount"
                    rules="required"
                    required
            ></pe-input>
            <input type="hidden" name="epid"/>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('basic');
    const basicId = Number(new URLSearchParams(location.search).get('basicId') ?? 0);
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const priceTable = document.getElementById('priceTable');
    const pricePager = document.getElementById('pricePager');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const addPriceBtn = document.getElementById('addPriceBtn');
    const delPriceBtn = document.getElementById('delPriceBtn');
    if(!basicId){
        Pe.utils.error('缺少考场参数，请从考场管理页进入');
        return;
    }
    const columns = [
        { key: 'epid', title: '编号', width: '80px'},
        { key: 'epdays', title: '有效天数'},
        { key: 'epamount', title: '金额', width: '180px'},
        {
            title: '操作',
            width: '100px',
            render: (value,row) => {
                const showEdit = async () => {
                    editForm.setValues({
                        epid: row.epid,
                        epdays: row.epdays,
                        epamount: row.epamount
                    });
                    editDrawer.open = true;
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除该价格吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.epid]);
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
    const $tablePager = new TablePager(priceTable,pricePager,{
        dataList:'index.php/exam/master/price/data',
        add:'index.php/exam/master/price/add',
        modify:'index.php/exam/master/price/modify',
        delete:'index.php/exam/master/price/delete',
    },columns);

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };
    const buildSearch = (extra = {}) => ({
        page: 1,
        limit: $tablePager.getSearch().limit ?? 20,
        basicId,
        search: {},
        ...extra
    });
    $tablePager.resetSearch(buildSearch());
    await getDataList();
    pricePager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    addPriceBtn.addEventListener('click',() => {
        addForm.reset();
        addDrawer.open = true;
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
            await getDataList();
            $tablePager.clearSelectedKeys();
        })
    })
    addDrawer.addEventListener('pe-confirm',async() => {
        const res = await addForm.validate();
        if(!res.valid)return;
        const values = addForm.getValues();
        values.epbasicid = basicId;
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
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(values);
            await getDataList();
            editDrawer.open = false;
        })
    })
})
{/block}
</script>
