{extends file="LayOut"}

{block name="appTitle"}试题库{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="ExerciseMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="试题库"></pe-breadcrumb>
                </pe-card>

                <pe-card title="试题库">
                    <div class="qb-toolbar" id="qbRoot" data-types="{$typesJson}" data-sections="{$sectionsJson}">
                        <pe-input id="qbKeyword" placeholder="输入题干关键字" style="width: 200px;" clearable></pe-input>
                        <pe-select id="qbSection" placeholder="全部章节" style="width: 180px;" multiple clearable filterable></pe-select>
                        <pe-select id="qbPoint" placeholder="全部知识点" style="width: 240px;" multiple clearable filterable></pe-select>
                        <pe-select id="qbType" placeholder="全部题型" style="width: 150px;" clearable></pe-select>
                        <pe-select id="qbLevel" placeholder="全部难度" style="width: 130px;" clearable></pe-select>
                        <pe-select id="qbForm" placeholder="全部形式" style="width: 130px;" clearable></pe-select>
                        <pe-button id="qbSearch" type="primary">查询</pe-button>
                        <pe-button id="qbReset">重置</pe-button>
                    </div>

                    <pe-table id="qbTable" class="qb-table" row-key="questionid"></pe-table>
                    <pe-pagination id="qbPager" current="1" page-size="20" total="0" style="margin-top: 12px;"></pe-pagination>
                </pe-card>

                <pe-modal id="qbModal" title="试题详情"></pe-modal>
            </main>
        </div>
    </div>
{/block}
<script type="module">
    {block name="appScript"}
    {literal}
    import TablePager from './resources/components/model/tablepager.js';
    import peRequest from './resources/components/core/pe-request.js';

    Pe.dom.ready(async function () {
        layOutInit();

        const root = document.getElementById('qbRoot');
        const table = document.getElementById('qbTable');
        const pager = document.getElementById('qbPager');
        const modal = document.getElementById('qbModal');
        if (!root || !table || !pager) return;

        // 详情弹窗只读预览：底部「确定」直接关闭，避免点击后无反应
        if (modal) modal.addEventListener('pe-confirm', () => { modal.open = false; });

        // 题型名称映射由服务端注入，避免列表里出现题型 id
        let typeMap = {};
        try { typeMap = JSON.parse(root.dataset.types || '[]').reduce((map, item) => { map[item.id] = item.name; return map; }, {}); } catch (e) { typeMap = {}; }

        const typeOf = (value) => typeMap[Number(value)] ?? `题型 ${value}`;
        const plain = (value) => String(value ?? '').replace(/<[^>]*>/g, '').trim();

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 练习中心 / 试题库
        const pageCrumb = document.getElementById('pageCrumb');
        if (pageCrumb) {
            await Pe.utils.withMessage(async () => {
                const catId = Number(pageCrumb.dataset.catid) || 0;
                const breadCrumb = catId ? await peRequest.post('index.php/exam/app/category/bread', { catId }) : [];
                pageCrumb.items = [
                    { label: '首页', href: 'index.php' },
                    { label: '考试', href: 'index.php/exam/app' },
                    ...(breadCrumb ?? []).map(item => ({
                        label: item.title,
                        href: 'index.php/exam/app?catId=' + item.id
                    })),
                    {
                        label: pageCrumb.dataset.title || '考场详情',
                        href: 'index.php/exam/app/basic?basicId=' + (Number(pageCrumb.dataset.basicid) || 0)
                    },
                    { label: '练习中心', href: 'index.php/exam/app/exercise/page' },
                    { label: '试题库' }
                ];
            });
        }

        // 选项来源：题型取页面注入的数据，难度/形式为固定枚举
        const typeSelect = document.getElementById('qbType');
        const levelSelect = document.getElementById('qbLevel');
        const formSelect = document.getElementById('qbForm');
        typeSelect.options = (JSON.parse(root.dataset.types || '[]')).map(item => ({ label: item.name, value: item.id }));
        levelSelect.options = [
            { label: '简单', value: 1 },
            { label: '中等', value: 2 },
            { label: '困难', value: 3 }
        ];
        formSelect.options = [
            { label: '普通题', value: 0 },
            { label: '题帽题', value: 1 }
        ];

        // 章节 / 知识点：章节决定知识点的可选范围，接口按 sections / points 两个字段过滤
        const sectionSelect = document.getElementById('qbSection');
        const pointSelect = document.getElementById('qbPoint');
        let sectionData = { sections: [], points: {} };
        try { sectionData = JSON.parse(root.dataset.sections || '{}') || sectionData; } catch (e) { sectionData = { sections: [], points: {} }; }

        const sectionList = (sectionData.sections || []).map(item => ({
            label: String(item.section ?? ''),
            value: Number(item.sectionid)
        })).filter(item => item.value > 0);

        const pointsOfSection = (sectionId) => (sectionData.points?.[sectionId] || [])
            .map(item => ({ label: String(item.point ?? ''), value: Number(item.pointid) }))
            .filter(item => item.value > 0);

        const asArray = (value) => Array.isArray(value) ? value : (value === '' || value === null || value === undefined ? [] : [value]);
        const selectedSections = () => asArray(sectionSelect.value).map(Number).filter(id => id > 0);
        const selectedPoints = () => asArray(pointSelect.value).map(Number).filter(id => id > 0);

        // 未选章节时按章节分组展示全部知识点；选了章节则只保留对应章节的知识点
        const buildPointOptions = () => {
            const chosen = selectedSections();
            const groups = (chosen.length ? sectionList.filter(item => chosen.includes(item.value)) : sectionList)
                .map(item => ({ group: item.label, children: pointsOfSection(item.value) }))
                .filter(item => item.children.length > 0);
            pointSelect.options = groups;
            const valid = new Set(groups.flatMap(item => item.children.map(child => child.value)));
            const kept = selectedPoints().filter(id => valid.has(id));
            if (kept.length !== selectedPoints().length) pointSelect.value = kept;
        };

        sectionSelect.options = sectionList.map(item => ({ label: item.label, value: item.value }));
        buildPointOptions();
        sectionSelect.addEventListener('pe-change', () => buildPointOptions());

        const showDetail = async (questionId) => {
            Pe.utils.showLoading('正在加载……');
            try {
                const detail = await peRequest.post('index.php/exam/app/question/detail', { questionid: questionId });
                const html = renderDetail(detail);
                modal.title = `试题详情 #${questionId}`;
                modal.innerHTML = `<div class="qb-detail">${html}</div>`;
                modal.open = true;
            } catch (e) {
                Pe.utils.error(e.message || '试题详情加载失败');
            } finally {
                Pe.utils.hideLoading();
            }
        };

        // 详情内容：题干 + 选项 + 答案 + 解析；题帽题按「题帽材料 > 子题题干 > 子题选项 > 子题答案」展示
        const renderDetail = (detail) => {
            if (!detail) return '<div class="qb-empty">未找到试题</div>';
            const children = Array.isArray(detail.data) ? detail.data : [];
            const isParent = Number(detail.questionisparent) === 1 || children.length > 0;
            const head = isParent
                ? `<div class="qb-detail-head">
                    <span class="fv-tag tag-multiple">题帽题</span>
                    <span class="fv-tag tag-fill">难度 ${detail.levelName}</span>
                    ${children.length ? `<span class="fv-tag tag-single">共 ${children.length} 小题</span>` : ''}
                </div>`
                : `<div class="qb-detail-head">
                    <span class="fv-tag tag-single">${typeOf(detail.questiontype)}</span>
                    <span class="fv-tag tag-fill">难度 ${detail.levelName}</span>
                </div>`;
            if (isParent) {
                return `
                    ${head}
                    <div class="qb-detail-question qb-detail-material">${escapeHtml(plain(detail.question))}</div>
                    <div class="qb-detail-children">
                        ${children.map((child, index) => renderChild(child, index)).join('')}
                    </div>
                `;
            }
            const options = parseOptions(detail.questionhtml);
            const answer = String(detail.questionanswer ?? '').trim();
            const letters = answer.replace(/[^A-Za-z]/g, '').toUpperCase();
            return `
                ${head}
                <div class="qb-detail-question">${escapeHtml(plain(detail.question))}</div>
                ${renderOptions(options, letters)}
                ${renderAnswer(answer, detail.questiondescribe, options.length > 0)}
            `;
        };

        // 子题：题干 > 选项（客观题）> 答案与解析
        const renderChild = (child, index) => {
            const options = parseOptions(child.questionhtml);
            const answer = String(child.questionanswer ?? '').trim();
            const letters = answer.replace(/[^A-Za-z]/g, '').toUpperCase();
            return `
                <div class="qb-detail-child">
                    <div class="qb-detail-child-title">第 ${index + 1} 题 · ${typeOf(child.questiontype)}</div>
                    <div class="qb-detail-question">${escapeHtml(plain(child.question))}</div>
                    ${renderOptions(options, letters)}
                    ${renderAnswer(answer, child.questiondescribe, options.length > 0)}
                </div>
            `;
        };

        const renderOptions = (options, letters) => options.length
            ? `<div class="qb-detail-options">${options.map(option => `
                <div class="qb-detail-option${letters.includes(option.value) ? ' correct' : ''}">
                    <b>${option.value}.</b> ${escapeHtml(option.text)}
                </div>`).join('')}</div>`
            : '';

        const renderAnswer = (answer, describe, objective) => `
            <div class="qb-detail-answer">
                <b>${objective ? '正确答案' : '参考答案'}：</b>${escapeHtml(answer || '—')}
                ${describe ? `<div style="margin-top:6px;"><b>解析：</b>${escapeHtml(plain(describe))}</div>` : ''}
            </div>
        `;

        // 选项字符串 “A. xxx” 拆字母与正文；兼容对象结构
        const parseOptions = (html) => {
            let source = html ?? [];
            if (typeof source === 'string') {
                try { source = JSON.parse(source); } catch (e) { source = []; }
            }
            if (!Array.isArray(source)) source = [];
            return source.map((line, index) => {
                const text = plain(line);
                const match = text.match(/^([A-Za-z])\s*[.、．:：)]?\s*(.*)$/);
                return match && match[1] && match[2]
                    ? { value: match[1].toUpperCase(), text: match[2] }
                    : { value: String.fromCharCode(65 + index), text };
            }).filter(item => item.text !== '');
        };

        const escapeHtml = (text) => String(text ?? '')
            .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;').replace(/'/g, '&#39;');

        // 列表列定义：与后台试题列表保持同样的字段口径
        const columns = [
            { key: 'questionid', title: 'ID', width: '80px' },
            { key: 'question', title: '题干', render: (value) => {
                const text = plain(value);
                return html`<span title="${text}">${text.length > 46 ? `${text.slice(0, 46)}……` : text}</span>`;
            }},
            { key: 'questiontype', title: '题型', width: '110px', render: (value) => html`${typeOf(value)}` },
            { key: 'questionlevel', title: '难度', width: '90px', render: (value, row) => html`${row.levelName}` },
            { key: 'questionisparent', title: '形式', width: '90px', render: (value) => html`${Number(value) === 1 ? '题帽题' : '普通题'}` },
            { title: '操作', width: '100px', render: (value, row) => {
                const id = Number(row.questionid) || 0;
                return html`<pe-button size="sm" @click=${() => showDetail(id)}>查看</pe-button>`;
            }}
        ];

        const tablePager = new TablePager(table, pager, {
            dataList: 'index.php/exam/app/question/data'
        }, columns);

        // basic/data 的筛选参数统一放在 search 字段里
        const buildSearch = () => {
            const search = {};
            const keyword = String(document.getElementById('qbKeyword').value ?? '').trim();
            if (keyword) search.keyword = keyword;
            const questiontype = Number(typeSelect.value);
            if (questiontype) search.questiontype = questiontype;
            const questionlevel = Number(levelSelect.value);
            if (questionlevel) search.questionlevel = questionlevel;
            if (formSelect.value !== '' && formSelect.value !== undefined && formSelect.value !== null) {
                // 后台接口的 questionisparent 以 1 起始，这里做一次换算
                search.questionisparent = Number(formSelect.value) === 1 ? 2 : 1;
            }
            // 章节 / 知识点同时提交时，接口以 points 为准，两者语义并不冲突
            const sections = selectedSections();
            if (sections.length) search.sections = sections;
            const points = selectedPoints();
            if (points.length) search.points = points;
            return { search };
        };

        const load = async () => {
            Pe.utils.showLoading('正在加载……');
            try {
                await tablePager.getDataList();
            } catch (e) {
                Pe.utils.error(e.message || '试题加载失败');
            } finally {
                Pe.utils.hideLoading();
            }
        };

        tablePager.setSearch({ page: 1, limit: 20, search: {} });
        await load();

        document.getElementById('qbSearch').addEventListener('click', () => {
            tablePager.setSearch({ page: 1, ...buildSearch() });
            load();
        });
        document.getElementById('qbReset').addEventListener('click', () => {
            document.getElementById('qbKeyword').value = '';
            typeSelect.value = '';
            levelSelect.value = '';
            formSelect.value = '';
            sectionSelect.value = [];
            buildPointOptions();
            pointSelect.value = [];
            tablePager.setSearch({ page: 1, search: {} });
            load();
        });
        pager.addEventListener('pe-change', (event) => {
            tablePager.setSearch({ page: event.detail.current, limit: event.detail.pageSize });
            load();
        });
    });
    {/literal}
    {/block}
</script>
