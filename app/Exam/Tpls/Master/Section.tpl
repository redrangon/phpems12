{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"考试","href":"index.php/exam/master"},{"label":"科目管理","href":"index.php/exam/master/subject"},{"label":"章节管理"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card hoverable>
        <div slot="header" class="section-head">
            <div class="section-head-left">
                <span class="section-head-title">章节管理</span>
                <span id="subjectName" style="font-size:13px;color:var(--pe-text-color-secondary,#909399);">科目：加载中……</span>
            </div>
            <div class="section-head-actions">
                <pe-button id="importBtn" size="sm">批量导入</pe-button>
                <pe-button id="exportBtn" size="sm">导出 JSON</pe-button>
                <pe-button id="refreshBtn" size="sm" disabled>更新缓存</pe-button>
                <pe-button id="promptBtn" size="sm" type="primary">AI 提示词</pe-button>
            </div>
        </div>
        <div class="section-toolbar">
            <pe-input id="keywordInput" placeholder="输入章节名称" style="width:220px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="resetBtn">重置</pe-button>
            <span class="section-toolbar-gap"></span>
            <pe-button id="addSectionBtn" type="primary">增加章节</pe-button>
            <pe-button id="delSectionBtn" type="danger" disabled>删除所选</pe-button>
        </div>
        <div class="section-table-wrap">
            <pe-table id="sectionTable" selectable row-key="sectionid"></pe-table>
        </div>
        <div style="padding:10px 0;">
            <pe-pagination
                    id="sectionPager"
                    current="1"
                    page-size="20"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>
    <pe-drawer id="add-drawer" title="增加章节" placement="right" width="640px">
        <pe-form id="add-form">
            <pe-input
                    label="章节名称"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入章节名称"
                    name="section"
                    rules="required"
                    required
            ></pe-input>
            <pe-textarea
                    label="章节简介"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入章节简介"
                    name="sectiondescribe"
                    rows="4"
            ></pe-textarea>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="90px"
                    placeholder="数字越小越靠前"
                    name="sectionsequence"
            ></pe-input>
        </pe-form>
    </pe-drawer>
    <pe-drawer id="edit-drawer" title="修改章节" placement="right" width="640px">
        <pe-form id="edit-form">
            <pe-input
                    label="章节名称"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入章节名称"
                    name="section"
                    rules="required"
                    required
            ></pe-input>
            <pe-textarea
                    label="章节简介"
                    label-position="left"
                    label-width="90px"
                    placeholder="请输入章节简介"
                    name="sectiondescribe"
                    rows="4"
            ></pe-textarea>
            <pe-input
                    label="排序"
                    label-position="left"
                    label-width="90px"
                    placeholder="数字越小越靠前"
                    name="sectionsequence"
            ></pe-input>
            <input type="hidden" name="sectionid"/>
        </pe-form>
    </pe-drawer>
    <pe-modal id="importModal" title="批量导入章节与知识点" width="640px">
        <div class="import-note">
            <p>1. 仅支持 <code>.json</code> 文件，单个文件不超过 2MB；单次最多 300 个章节 / 3000 个知识点。</p>
            <p>2. <code>children</code> 既可以写知识点名称数组，也可以直接用「导出 JSON」的对象数组（只取 <code>point</code> 名称，<code>pointid</code> 忽略）。</p>
            <p>3. 导入的章节会接在现有章节后面排序，新知识点的题量缓存会自动重建。</p>
            <p>4. 没有现成文件？<a href="javascript:;" id="downloadSample">下载示例 JSON</a>。</p>
        </div>
        <pe-upload id="importUpload" accept=".json" max-size="2"></pe-upload>
        <div id="importPreview" class="import-preview" hidden></div>
        <div slot="footer" class="import-actions">
            <pe-button id="importCancel">取消</pe-button>
            <pe-button id="importSubmit" type="primary" disabled>开始导入</pe-button>
        </div>
    </pe-modal>
    <pe-modal id="promptModal" title="AI 提示词" width="780px">
        <div class="prompt-note">
            把下面的提示词发给 AI，让它输出 JSON；保存成 <code>.json</code> 后用「批量导入」导入到当前科目
            <b id="promptSubject">—</b>。
        </div>
        <pre id="promptText" class="prompt-text"></pre>
        <div class="prompt-note">
            导出的 JSON 会在 <code>children</code> 里额外带 <code>pointid</code>，那是给后续「AI 生成试题」标注所属知识点用的；导入时只认知识点名称。
        </div>
        <div slot="footer" class="prompt-actions">
            <pe-button id="copyPrompt">复制提示词</pe-button>
            <pe-button id="closePrompt" type="primary">关闭</pe-button>
        </div>
    </pe-modal>
{/block}
<script type="module">
{block name="masterScript"}
import TablePager from './resources/components/model/tablepager.js'
import request from './resources/components/core/pe-request.js'
Pe.dom.ready(async function(){
    layOutInit('subject');
    const subjectId = Number(new URLSearchParams(location.search).get('subjectId') ?? 0);
    const addDrawer = document.getElementById('add-drawer');
    const editDrawer = document.getElementById('edit-drawer');
    const sectionTable = document.getElementById('sectionTable');
    const sectionPager = document.getElementById('sectionPager');
    const addForm = document.getElementById('add-form');
    const editForm = document.getElementById('edit-form');
    const keywordInput = document.getElementById('keywordInput');
    const searchBtn = document.getElementById('searchBtn');
    const resetBtn = document.getElementById('resetBtn');
    const addSectionBtn = document.getElementById('addSectionBtn');
    const delSectionBtn = document.getElementById('delSectionBtn');
    const importBtn = document.getElementById('importBtn');
    const exportBtn = document.getElementById('exportBtn');
    const refreshBtn = document.getElementById('refreshBtn');
    const promptBtn = document.getElementById('promptBtn');
    const subjectName = document.getElementById('subjectName');
    const importModal = document.getElementById('importModal');
    const importUpload = document.getElementById('importUpload');
    const importPreview = document.getElementById('importPreview');
    const importSubmit = document.getElementById('importSubmit');
    const importCancel = document.getElementById('importCancel');
    const downloadSample = document.getElementById('downloadSample');
    const promptModal = document.getElementById('promptModal');
    const promptText = document.getElementById('promptText');
    const promptSubject = document.getElementById('promptSubject');
    const copyPrompt = document.getElementById('copyPrompt');
    const closePrompt = document.getElementById('closePrompt');
    if(!subjectId){
        Pe.utils.error('缺少科目参数，请从科目管理页进入');
        return;
    }
    let subjectLabel = '';
    let importFile = null;

    const normalizeSequence = (values) => {
        if(values.sectionsequence === '' || values.sectionsequence === undefined) delete values.sectionsequence;
        return values;
    };
    const refreshRowCache = async (row) => {
        const ok = await Pe.utils.confirm({
            title: '更新缓存',
            content: `将重算【${row.section}】下知识点的题型数量与题目索引，确定继续吗？`,
        });
        if(!ok)return;
        Pe.utils.showLoading('正在刷新缓存……');
        try{
            const res = await request.post('index.php/exam/master/section/refresh', {ids: [row.sectionid]}, {raw: true});
            Pe.utils.success(res?.msg || '缓存已更新');
        }catch(e){
            Pe.utils.error(e.message || '刷新失败');
        }finally{
            Pe.utils.hideLoading();
        }
    };
    const columns = [
        { key: 'sectionid', title: '编号', width: '70px'},
        { key: 'section', title: '章节名称', width: '180px'},
        {
            key: 'sectiondescribe',
            title: '章节简介',
            render: (value) => {
                if(!value) return html`<span style="color:var(--pe-text-color-secondary,#909399)">未填写</span>`;
                return value;
            }
        },
        {
            key: 'pointcount',
            title: '知识点',
            width: '70px',
            render: (value,row) => {
                const number = Number(value ?? 0);
                const color = number > 0 ? 'var(--pe-color-primary,#02756e)' : 'var(--pe-text-color-secondary,#909399)';
                return html`<a style="color:${color};text-decoration:none" href="index.php/exam/master/point?sectionId=${row.sectionid}&subjectId=${subjectId}">${number}</a>`;
            }
        },
        { key: 'sectionsequence', title: '排序', width: '60px', render: (value,row) => {
                const sortSection = async function(e){
                    if(Number(e.detail.value) !== Number(value))
                    {
                        await $tablePager.modify({
                            sectionid: row.sectionid,
                            sectionsequence: e.detail.value,
                        });
                        await $tablePager.getDataList();
                    }
                }
                return html`<pe-input .value=${value ?? 0} @pe-blur=${sortSection}></pe-input>`;
            }},
        {
            title: '操作',
            width: '300px',
            render: (value,row) => {
                const showEdit = async () => {
                    editForm.setValues({
                        sectionid: row.sectionid,
                        section: row.section,
                        sectiondescribe: row.sectiondescribe,
                        sectionsequence: row.sectionsequence
                    });
                    editDrawer.open = true;
                }
                const showDel = async () => {
                    const ok = await Pe.utils.confirm({
                        title: '操作确认',
                        content: `确定要删除【${row.section}】吗？章节下还有知识点时将无法删除。`,
                    });
                    if(!ok)return;
                    await Pe.utils.withMessage(async () => {
                        await $tablePager.delete([row.sectionid]);
                        await getDataList();
                    })
                }
                return html`
                    <a href="index.php/exam/master/point?sectionId=${row.sectionid}&subjectId=${subjectId}"><pe-button type="primary" size="sm">下属知识点</pe-button></a>
                    <pe-button size="sm" @click=${() => refreshRowCache(row)}>更新缓存</pe-button>
                    <pe-button type="primary" size="sm" @click=${showEdit}>修改</pe-button>
                    <pe-button type="danger" size="sm" @click=${showDel}>删除</pe-button>
                `;
            },
        },
    ];
    const $tablePager = new TablePager(sectionTable,sectionPager,{
        dataList:'index.php/exam/master/section/data',
        add:'index.php/exam/master/section/add',
        modify:'index.php/exam/master/section/modify',
        delete:'index.php/exam/master/section/delete',
    },columns);

    const getDataList = async() => {
        Pe.utils.showLoading('正在加载……');
        await $tablePager.getDataList();
        Pe.utils.hideLoading();
    };
    const buildSearch = (extra = {}) => ({
        page: 1,
        limit: $tablePager.getSearch().limit ?? 20,
        subjectid: subjectId,
        search: {},
        ...extra
    });
    try{
        const subject = await $tablePager.fetch('index.php/exam/master/subject/subject',{subjectid: subjectId});
        subjectLabel = subject?.subject ? String(subject.subject) : '';
        subjectName.textContent = subjectLabel ? `科目：${subjectLabel}` : `科目ID：${subjectId}`;
    }catch(e){
        subjectName.textContent = `科目ID：${subjectId}`;
    }
    $tablePager.resetSearch(buildSearch());
    await getDataList();
    sectionPager.addEventListener('pe-change',async (e) => {
        $tablePager.setSearch({
            page: e.detail.current,
            limit: e.detail.pageSize,
        });
        await getDataList();
    });
    sectionTable.addEventListener('pe-select',(e) => {
        const keys = e.detail?.selectedKeys ?? [];
        refreshBtn.disabled = keys.length < 1;
        delSectionBtn.disabled = keys.length < 1;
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
    addSectionBtn.addEventListener('click',() => {
        addForm.reset();
        addDrawer.open = true;
    })

    // ===== 刷新缓存（批量） =====
    refreshBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('请先勾选要刷新缓存的章节');
            return;
        }
        const ok = await Pe.utils.confirm({
            title: '刷新缓存',
            content: `将重算选中 ${ids.length} 个章节下知识点的题型数量与题目索引，章节较多时可能短暂卡顿，确定继续吗？`,
        });
        if(!ok)return;
        Pe.utils.showLoading('正在刷新缓存……');
        try{
            const res = await request.post('index.php/exam/master/section/refresh', {ids}, {raw: true});
            Pe.utils.success(res?.msg || '缓存已更新');
        }catch(e){
            Pe.utils.error(e.message || '刷新失败');
        }finally{
            Pe.utils.hideLoading();
        }
    })

    // ===== 导出 JSON =====
    const pad = (n) => String(n).padStart(2,'0');
    const todayText = () => {
        const d = new Date();
        return `${d.getFullYear()}${pad(d.getMonth()+1)}${pad(d.getDate())}`;
    };
    const downloadJson = (data, filename) => {
        const blob = new Blob([JSON.stringify(data,null,2)],{type:'application/json;charset=utf-8'});
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = filename;
        document.body.appendChild(a);
        a.click();
        a.remove();
        setTimeout(() => URL.revokeObjectURL(url), 1000);
    };
    exportBtn.addEventListener('click',async () => {
        Pe.utils.showLoading('正在生成导出文件……');
        try{
            const data = await request.post('index.php/exam/master/section/export', {subjectId});
            const list = Array.isArray(data) ? data : (Array.isArray(data?.data) ? data.data : []);
            if(list.length < 1){
                Pe.utils.error('当前科目还没有章节可以导出');
                return;
            }
            const label = (subjectLabel || `subject${subjectId}`).replace(/[\\/:*?"<>|]/g,'');
            downloadJson(list, `section-${label}-${todayText()}.json`);
        }catch(e){
            Pe.utils.error(e.message || '导出失败');
        }finally{
            Pe.utils.hideLoading();
        }
    })

    // ===== 批量导入 =====
    const readFileText = (file) => new Promise((resolve,reject) => {
        const reader = new FileReader();
        reader.onload = () => resolve(String(reader.result ?? ''));
        reader.onerror = () => reject(new Error('文件读取失败'));
        reader.readAsText(file,'utf-8');
    });
    const parseImportData = (text) => {
        let json;
        try{
            json = JSON.parse(text);
        }catch(e){
            throw new Error('不是合法的 JSON：' + e.message);
        }
        if(!Array.isArray(json))throw new Error('JSON 顶层必须是章节数组');
        if(json.length < 1)throw new Error('JSON 里没有章节数据');
        let points = 0;
        const names = [];
        json.forEach((item,index) => {
            if(!item || typeof item !== 'object' || Array.isArray(item))throw new Error(`第 ${index+1} 项不是章节对象`);
            const name = String(item.section ?? '').trim();
            if(!name)throw new Error(`第 ${index+1} 项缺少章节名称`);
            if(item.children !== undefined && !Array.isArray(item.children))throw new Error(`章节「${name}」的 children 必须是数组`);
            (item.children ?? []).forEach((child) => {
                const pointName = typeof child === 'string' ? child.trim() : String(child?.point ?? '').trim();
                if(pointName)points++;
            });
            names.push(name);
        });
        return {sections: json.length, points, names};
    };
    const setPreview = (nodes, isError = false) => {
        importPreview.replaceChildren(...nodes);
        importPreview.className = isError ? 'import-preview error' : 'import-preview';
        importPreview.hidden = false;
    };
    const textNode = (text, className) => {
        const div = document.createElement('div');
        if(className)div.className = className;
        div.textContent = text;
        return div;
    };
    importBtn.addEventListener('click',() => {
        importFile = null;
        importUpload.fileList = [];
        importPreview.hidden = true;
        importPreview.replaceChildren();
        importSubmit.disabled = true;
        importModal.open = true;
    });
    importCancel.addEventListener('click',() => {
        importModal.open = false;
    });
    importUpload.addEventListener('pe-change',async (e) => {
        const file = e.detail?.fileList?.[0] ?? null;
        importFile = file;
        importSubmit.disabled = !file;
        if(!file){
            importPreview.hidden = true;
            return;
        }
        try{
            const info = parseImportData(await readFileText(file));
            const nodes = [
                textNode(`已选择：${file.name}`,'import-preview-title'),
                textNode(`共 ${info.sections} 个章节、${info.points} 个知识点`),
                textNode(`前 ${Math.min(3,info.names.length)} 章：${info.names.slice(0,3).join('、')}`,'import-preview-list'),
            ];
            setPreview(nodes);
        }catch(err){
            importFile = null;
            importSubmit.disabled = true;
            setPreview([textNode(err.message || '文件内容有误','import-preview-title')],true);
        }
    });
    importSubmit.addEventListener('click',async () => {
        if(!importFile)return;
        const form = new FormData();
        form.append('subjectid', String(subjectId));
        form.append('file', importFile, importFile.name);
        Pe.utils.showLoading('正在导入，请稍候……');
        try{
            const res = await request.post('index.php/exam/master/section/import', form, {raw: true});
            Pe.utils.success(res?.msg || '导入成功');
            importModal.open = false;
            $tablePager.setSearch({page: 1});
            await getDataList();
        }catch(e){
            Pe.utils.error(e.message || '导入失败');
        }finally{
            Pe.utils.hideLoading();
        }
    });
    downloadSample.addEventListener('click',() => {
        downloadJson([
            {section: '植物细胞的结构', children: ['细胞壁','细胞膜','细胞质','细胞核']},
            {section: '植物组织的类型', children: ['分生组织','保护组织','输导组织']},
        ], 'section-import-sample.json');
    });

    // ===== AI 提示词 =====
    const buildPrompt = (subject) => `# 任务
请以「${subject}」科目为基础，输出一份 JSON 数组，只给可保存为 .json 的内容，不要任何解释文字。

# 输出格式（字段名不可更改，不要增加其他字段）
[
  {
    "section": "章节名称",
    "children": ["知识点一", "知识点二"]
  }
]

# 内容要求
1. 章节 8-12 个，按知识递进顺序排列；每章 5-10 个知识点。
2. 章节名、知识点名简洁、去重，不加编号前缀（不要「第一章」「1.」）。
3. 只输出 JSON，不要 Markdown 代码块、不要注释、不要多余字段。
4. 字符串一律用双引号，确保可被 json_decode 直接解析。`;
    promptBtn.addEventListener('click',() => {
        const label = subjectLabel || `科目 ${subjectId}`;
        promptSubject.textContent = label;
        promptText.textContent = buildPrompt(label);
        promptModal.open = true;
    });
    closePrompt.addEventListener('click',() => {
        promptModal.open = false;
    });
    copyPrompt.addEventListener('click',async () => {
        const text = promptText.textContent || '';
        let copied = false;
        try{
            if(navigator.clipboard && window.isSecureContext){
                await navigator.clipboard.writeText(text);
                copied = true;
            }
        }catch(e){
            copied = false;
        }
        if(!copied){
            const area = document.createElement('textarea');
            area.value = text;
            area.style.position = 'fixed';
            area.style.top = '-1000px';
            document.body.appendChild(area);
            area.select();
            try{
                copied = document.execCommand('copy');
            }catch(e){
                copied = false;
            }
            area.remove();
        }
        copied ? Pe.utils.success('提示词已复制') : Pe.utils.error('复制失败，请手动选中复制');
    });

    delSectionBtn.addEventListener('click',async () => {
        const ids = $tablePager.getSelectedKeys();
        if(ids.length < 1){
            Pe.utils.error('未选择任何数据');
            return false;
        }
        const ok = await Pe.utils.confirm({
            title: '操作确认',
            content: `确定要删除选中的 ${ids.length} 个章节吗？只有空章节可以删除。`,
        });
        if(!ok)return;
        await Pe.utils.withMessage(async () => {
            await $tablePager.delete(ids);
            await getDataList();
            $tablePager.clearSelectedKeys();
            refreshBtn.disabled = true;
            delSectionBtn.disabled = true;
        })
    })
    addDrawer.addEventListener('pe-confirm',async() => {
        const res = await addForm.validate();
        if(!res.valid)return;
        const values = normalizeSequence(addForm.getValues());
        values.sectionsubjectid = subjectId;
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
        const values = normalizeSequence(editForm.getValues());
        await Pe.utils.withMessage(async () => {
            await $tablePager.modify(values);
            await getDataList();
            editDrawer.open = false;
        })
    })
})
{/block}
</script>
