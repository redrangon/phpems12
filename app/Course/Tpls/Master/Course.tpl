{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card id="mainCard" title="课程管理" hoverable>
        <div style="padding:0 0 10px 0;display:flex;gap:8px;align-items:center;flex-wrap:wrap;">
            <pe-button id="backSubjectBtn">返回科目</pe-button>
            <pe-button id="upDirBtn" style="display:none;">上级目录</pe-button>
            <pe-input id="keywordInput" placeholder="输入课件名称" clearable style="width:220px;"></pe-input>
            <pe-select id="moduleSearch" placeholder="全部类型" clearable style="width:150px;"></pe-select>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <pe-button id="addCourseBtn" type="primary">增加</pe-button>
            <pe-button id="delCourseBtn" type="danger">删除所选</pe-button>
        </div>
        <pe-table id="courseTable" selectable row-key="courseid"></pe-table>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="coursePager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="add-drawer" title="增加课程" placement="right" width="960px">
        <pe-form id="add-form">
            <pe-input
                    label="名称"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入名称"
                    name="coursetitle"
                    rules="required"
                    required
            ></pe-input>
            <pe-select class="moduleSelector"
                    label="类型"
                    label-position="left"
                    label-width="90px"
                    name="coursemodule"
                    rules="required"
                    required
            ></pe-select>
            <pe-thumb
                    label="缩略图"
                    label-position="left"
                    label-width="90px"
                    placeholder="请上传缩略图"
                    name="coursethumb"
            ></pe-thumb>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="90px"
                    type="number"
                    placeholder="数字越大越靠前"
                    name="coursesequence"
            ></pe-input>
            <div id="addCoursePathField" style="display:none;">
                <pe-input
                        label="资源地址"
                        label-position="left"
                        label-width="90px"
                        placeholder="课件或视频地址"
                        name="coursepath"
                ></pe-input>
            </div>
            <pe-textarea
                    label="简介"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入简介"
                    name="coursedescribe"
                    rows="4"
            ></pe-textarea>
            <div id="addTextEditor"></div>
            <input type="hidden" name="coursecsid"/>
            <input type="hidden" name="coursedirid"/>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改课程" placement="right" width="960px">
        <pe-form id="edit-form">
            <pe-input
                    label="名称"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入名称"
                    name="coursetitle"
                    rules="required"
                    required
            ></pe-input>
            <pe-select
                    class="moduleSelector"
                    label="类型"
                    label-position="left"
                    label-width="90px"
                    name="coursemodule"
                    rules="required"
                    required
            ></pe-select>
            <pe-thumb
                    label="缩略图"
                    label-position="left"
                    label-width="90px"
                    placeholder="请上传缩略图"
                    name="coursethumb"
            ></pe-thumb>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="90px"
                    type="number"
                    placeholder="数字越大越靠前"
                    name="coursesequence"
            ></pe-input>
            <div id="editCoursePathField" style="display:none;">
                <pe-input
                        label="资源地址"
                        label-position="left"
                        label-width="90px"
                        placeholder="课件或视频地址"
                        name="coursepath"
                ></pe-input>
            </div>
            <pe-textarea
                    label="简介"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入简介"
                    name="coursedescribe"
                    rows="4"
            ></pe-textarea>
            <div id="editTextEditor"></div>
            <input type="hidden" name="courseid"/>
            <input type="hidden" name="coursecsid"/>
            <input type="hidden" name="coursedirid"/>
        </pe-form>
    </pe-drawer>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
Pe.dom.ready(async function(){
    layOutInit('subject');
    const urlParams = new URLSearchParams(location.search);
    const csid = Number(urlParams.get('csid') ?? 0);
    const dirid = Number(urlParams.get('dirid') ?? 0);
    const mainCard = document.getElementById('mainCard');
    const pageCrumb = document.getElementById('pageCrumb');
    if(!csid){
        mainCard.innerHTML = '<div style="padding:40px;text-align:center;color:var(--pe-text-color-secondary,#909399)">缺少科目ID，请从科目管理进入。<p style="margin-top:16px"><a href="index.php/course/master/subject">返回科目管理</a></p></div>';
        pageCrumb.items = [
            {label: '课程', href: 'index.php/course/master'},
            {label: '科目管理', href: 'index.php/course/master/subject'},
            {label: '课程管理'}
        ];
        return;
    }
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const courseTable = document.getElementById('courseTable');
    const coursePager = document.getElementById('coursePager');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const keywordInput = document.getElementById('keywordInput');
    const moduleSearch = document.getElementById('moduleSearch');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addCourseBtn = document.getElementById('addCourseBtn');
    const delCourseBtn = document.getElementById('delCourseBtn');
    const backSubjectBtn = document.getElementById('backSubjectBtn');
    const upDirBtn = document.getElementById('upDirBtn');
    const addModuleSelector = addDrawer.querySelector('.moduleSelector');
    const editModuleSelector = editDrawer.querySelector('.moduleSelector');
    const addTextEditor = document.getElementById('addTextEditor');
    const editTextEditor = document.getElementById('editTextEditor');
    const addCoursePathField = document.getElementById('addCoursePathField');
    const editCoursePathField = document.getElementById('editCoursePathField');
    const moduleOptions = [
        {
            label: '文件夹', value: 'dir'
        },
        {
            label: '图文', value: 'html'
        },
        {
            label: '视频', value: 'video'
        },
        {
            label: 'MarkDown', value: 'md'
        },
    ];
    const moduleLabels = {
        dir: '文件夹',
        html: '图文',
        video: '视频',
        md: 'MarkDown',
    };
    moduleSearch.options = moduleOptions;
    addModuleSelector.options = moduleOptions;
    editModuleSelector.options = moduleOptions;
    const readCourseText = (container) => {
        const editor = container.querySelector('pe-editor, pe-md-editor');
        return editor?.value ?? '';
    };
    const clearCourseTextEditor = (container) => {
        render(html``, container);
    };
    const renderCourseTextEditor = (container, module, value = '') => {
        if(module === 'html'){
            render(html`
                <pe-editor
                        name="coursetext"
                        label="内容"
                        label-position="left"
                        label-width="90px"
                        placeholder="请输入图文内容"
                        height="320px"
                        .value=${value}
                ></pe-editor>
            `,container);
        }else if(module === 'md'){
            render(html`
                <pe-md-editor
                        name="coursetext"
                        label="内容"
                        label-position="left"
                        label-width="90px"
                        placeholder="请输入 Markdown 内容"
                        height="360px"
                        .value=${value}
                ></pe-md-editor>
            `,container);
        }else{
            clearCourseTextEditor(container);
        }
    };
    const bindModuleEditor = (selector, container) => {
        selector.addEventListener('pe-change', () => {
            const value = readCourseText(container);
            renderCourseTextEditor(container, selector.value, value);
        });
    };
    bindModuleEditor(addModuleSelector, addTextEditor);
    bindModuleEditor(editModuleSelector, editTextEditor);
    const syncCoursePath = (module, container, clearOnHide = false) => {
        const visible = module === 'video';
        container.style.display = visible ? '' : 'none';
        if(!visible && clearOnHide){
            const input = container.querySelector('[name="coursepath"]');
            if(input)input.value = '';
        }
    };
    const bindCoursePath = (selector, container) => {
        selector.addEventListener('pe-change', () => {
            syncCoursePath(selector.value, container, true);
        });
    };
    bindCoursePath(addModuleSelector, addCoursePathField);
    bindCoursePath(editModuleSelector, editCoursePathField);
    const columns = [
        { key: 'courseid', title: '编号', width: '80px'},
        {
            key: 'coursethumb',
            title: '缩略图',
            width: '110px',
            render: (value) => value
                ? html`<img src="${value}" style="width:64px;height:44px;object-fit:cover;border-radius:4px;display:block;"/>`
                : html`<span style="color:var(--pe-text-color-secondary,#909399)">无</span>`
        },
        { key: 'coursetitle', title: '名称'},
        {
            key: 'coursemodule',
            title: '类型',
            width: '100px',
            render: (value) => html`<pe-tag>${moduleLabels[value] ?? value ?? ''}</pe-tag>`
        },
        {
            key: 'coursesequence',
            title: '排序',
            width: '90px',
            render: (value,row) => {
                const sortCourse = async (e) => {
                    if(Number(e.detail.value || 0) !== Number(value || 0))
                    {
                        await $tablePager.modify({
                            courseid: row.courseid,
                            coursemodule: row.coursemodule,
                            coursesequence: Number(e.detail.value || 0),
                        });
                        await getDataList();
                    }
                }
                return html`<pe-input .value=${value ?? 0} @pe-blur=${sortCourse}></pe-input>`;
            }
        },
        { key: 'courseinputtime', title: '创建时间', width: '160px'},
        {
            title: '操作',
            width: '150px',
            render: (value,row) => {
                const enterDir = () => {
                    location.href = `index.php/course/master/course?csid=${csid}&dirid=${row.courseid}`;
                }
                const showEdit = async () => {
                    editForm.reset();
                    renderCourseTextEditor(editTextEditor, row.coursemodule, row.coursetext ?? '');
                    syncCoursePath(row.coursemodule, editCoursePathField);
                    editDrawer.open = true;
                    editForm.setValues({
                        courseid: row.courseid,
                        coursetitle: row.coursetitle,
                        coursemodule: row.coursemodule,
                        coursethumb: row.coursethumb ?? '',
                        coursesequence: row.coursesequence ?? 0,
                        coursepath: row.coursepath ?? '',
                        coursedescribe: row.coursedescribe ?? '',
                        coursetext: row.coursetext ?? '',
                        coursecsid: csid,
                        coursedirid: dirid
                    });
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${row.coursetitle}】吗？`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.courseid]);
                        await getDataList();
                    })
                }
                return html`
                    ${row.coursemodule === 'dir'
                        ? html`<pe-button type="primary" size="sm" @click=${enterDir}>子目录</pe-button>`
                        : html``}
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const $tablePager = new TablePager(courseTable,coursePager,{
        dataList:'index.php/course/master/course/data',
        add:'index.php/course/master/course/add',
        modify:'index.php/course/master/course/modify',
        delete:'index.php/course/master/course/delete',
    },columns);

    let subjectTitle = `科目${csid}`;
    let dirTitle = '';
    try{
        const subject = await $tablePager.fetch('index.php/course/master/subject/item',{csid});
        if(subject?.cstitle)subjectTitle = subject.cstitle;
    }catch(e){}
    if(dirid > 0){
        try{
            const all = await $tablePager.fetch('index.php/course/master/course/all',{csid}) ?? [];
            const dir = all.find(item => Number(item.courseid) === dirid);
            if(dir?.coursetitle)dirTitle = dir.coursetitle;
        }catch(e){}
    }
    const crumbItems = [
        {label: '课程', href: 'index.php/course/master'},
        {label: '科目管理', href: 'index.php/course/master/subject'},
        {label: subjectTitle, href: 'index.php/course/master/subject'},
    ];
    if(dirid > 0)crumbItems.push({label: dirTitle || `目录${dirid}`});
    pageCrumb.items = crumbItems;
    if(dirid > 0)upDirBtn.style.display = '';
    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };
    $tablePager.resetSearch({
        page: 1,
        limit: 20,
        csid: csid,
        dirid: dirid,
        search: {}
    });
    await getDataList();
    coursePager.addEventListener('pe-change',async (e) => {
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
        const module = moduleSearch.value;
        if(module)search.coursemodule = module;
        return {
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            csid: csid,
            dirid: dirid,
            search: {...search,...extra}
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
        moduleSearch.value = null;
        $tablePager.resetSearch({
            page: 1,
            limit: $tablePager.getSearch().limit ?? 20,
            csid: csid,
            dirid: dirid,
            search: {}
        });
        await getDataList();
    });
    backSubjectBtn.addEventListener('click',() => {
        location.href = 'index.php/course/master/subject';
    });
    upDirBtn.addEventListener('click',() => {
        location.href = `index.php/course/master/course?csid=${csid}`;
    });
    addCourseBtn.addEventListener('click',() => {
        addForm.reset();
        renderCourseTextEditor(addTextEditor, 'video', '');
        syncCoursePath('video', addCoursePathField);
        addDrawer.open = true;
        addForm.setValues({
            coursemodule: 'video',
            coursecsid: csid,
            coursedirid: dirid
        });
    })
    delCourseBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 条记录吗？`,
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
        values.coursesequence = Number(values.coursesequence || 0);
        values.coursecsid = csid;
        values.coursedirid = dirid;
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
        values.courseid = Number(values.courseid);
        values.coursesequence = Number(values.coursesequence || 0);
        values.coursecsid = csid;
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(values);
            await getDataList();
            editDrawer.open = false;
        })
    })
})
{/block}
</script>
