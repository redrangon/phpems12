{extends file="LayOut"}

{block name="appTitle"}试题库 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}
    {* 题型/章节数据挂在页面根节点上（对应桌面端 #qbRoot），JS 从这里读 data-types / data-sections *}
    <div class="qb-root" id="qbRoot" data-types="{$typesJson}" data-sections="{$sectionsJson}">
    <pe-card title="试题库" class="qb-head">
        <p>输入关键字可直接查询，章节、知识点、题型、难度、形式等条件在「筛选」里设置。</p>
        <div class="qb-searchbar">
            <input class="qb-keyword" id="qbKeyword" type="search" placeholder="输入题干关键字" />
            <button class="qb-btn primary" type="button" id="qbSearch">查询</button>
            <button class="qb-btn qb-filter-btn" type="button" id="qbFilterBtn">
                <pe-icon name="filter" size="16"></pe-icon>
                <span>筛选</span>
                <i class="qb-filter-count" id="qbFilterCount" hidden>0</i>
            </button>
        </div>
        <div class="qb-chips" id="qbChips" hidden></div>
    </pe-card>

    <div class="qb-list" id="qbList" data-page="1" data-total="0"></div>
    <button class="load-more" type="button" id="loadMore">加载更多</button>

    {* 筛选面板：底部弹层，内容由 JS 按章节/知识点数据生成 *}
    <div class="filter-sheet" id="filterSheet" aria-hidden="true">
        <div class="filter-mask" id="filterMask"></div>
        <div class="filter-panel" role="dialog" aria-label="筛选条件">
            <div class="filter-head">
                <b>筛选条件</b>
                <button class="filter-close" type="button" id="filterClose" aria-label="关闭">×</button>
            </div>
            <div class="filter-body" id="filterBody"></div>
            <div class="filter-foot">
                <button class="qb-btn" type="button" id="filterReset">重置</button>
                <button class="qb-btn primary" type="button" id="filterApply">确定</button>
            </div>
        </div>
    </div>

    <div class="detail-sheet" id="detailSheet" aria-hidden="true">
        <div class="sheet-head">
            <h2>试题详情</h2>
            <button class="sheet-close" type="button" id="detailClose">收起</button>
        </div>
        <div class="detail-body" id="detailBody"></div>
    </div>
    </div>
{/block}


<script type="module">
    {block name="appScript"}
    {literal}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();const list = document.getElementById('qbList');
        const loadMore = document.getElementById('loadMore');
        const sheet = document.getElementById('detailSheet');
        const sheetBody = document.getElementById('detailBody');
        if (!list || !loadMore) return;

        const root = document.getElementById('qbRoot');
        let typeList = [];
        try { typeList = JSON.parse(root?.dataset.types || '[]') || []; } catch (error) { typeList = []; }
        if (!Array.isArray(typeList)) typeList = [];
        const typeMap = {};
        typeList.forEach(function (item) { typeMap[Number(item.id)] = item.name; });

        let page = 0;
        let total = 0;
        let loading = false;

        const typeOf = function (value) {
            return typeMap[Number(value)] || ('题型 ' + value);
        };
        const plain = function (value) {
            return String(value == null ? '' : value).replace(/<[^>]*>/g, '').trim();
        };
        const escapeHtml = function (value) {
            const div = document.createElement('div');
            div.textContent = value == null ? '' : String(value);
            return div.innerHTML;
        };
        const parseOptions = function (raw) {
            let items = raw;
            if (typeof items === 'string') {
                try { items = JSON.parse(items); } catch (error) { items = []; }
            }
            if (!Array.isArray(items)) return [];
            return items.map(function (line, index) {
                const text = String(line || '').trim();
                if (!text) return null;
                const match = text.match(/^([A-Za-z])\s*[.、．:：)]\s*(.*)$/u);
                return match
                    ? {letter: match[1].toUpperCase(), text: match[2].trim()}
                    : {letter: String.fromCharCode(65 + index), text: text};
            }).filter(Boolean);
        };

        // ---------- 筛选：底部弹层 + 条件 chips ----------
        const keywordEl = document.getElementById('qbKeyword');
        const chipsEl = document.getElementById('qbChips');
        const filterCountEl = document.getElementById('qbFilterCount');
        const filterSheet = document.getElementById('filterSheet');
        const filterBody = document.getElementById('filterBody');

        let sectionData = { sections: [], points: {} };
        try { sectionData = JSON.parse(root?.dataset.sections || '{}') || sectionData; } catch (error) { sectionData = { sections: [], points: {} }; }
        const sectionList = (sectionData.sections || []).map(function (item) {
            return { value: Number(item.sectionid), label: String(item.section || '') };
        }).filter(function (item) { return item.value > 0; });
        const pointsOfSection = function (sectionId) {
            return (sectionData.points?.[sectionId] || []).map(function (item) {
                return { value: Number(item.pointid), label: String(item.point || '') };
            }).filter(function (item) { return item.value > 0; });
        };
        const pointMap = {};
        Object.keys(sectionData.points || {}).forEach(function (key) {
            pointsOfSection(key).forEach(function (point) { pointMap[point.value] = point.label; });
        });

        const typeOptions = typeList.map(function (item) { return {value: Number(item.id), label: String(item.name || '')}; })
            .filter(function (item) { return item.value > 0; });
        const levelOptions = [{value: 1, label: '简单'}, {value: 2, label: '中等'}, {value: 3, label: '困难'}];
        // 形式对应接口的 questionisparent：1=普通题、2=题帽题（接口内部再 -1 查库）
        const formOptions = [{value: 1, label: '普通题'}, {value: 2, label: '题帽题'}];

        // 已生效的筛选条件：章节/知识点多选，题型/难度/形式单选（与 data 接口口径一致）
        const filter = { sections: [], points: [], questiontype: 0, questionlevel: 0, questionisparent: 0 };
        let draft = null;

        const labelOfOptions = function (options, value) {
            const hit = options.filter(function (item) { return item.value === Number(value); })[0];
            return hit ? hit.label : String(value);
        };

        const buildCheckboxGroup = function (title, items, selected, onChange, withAll) {
            const wrap = document.createElement('div');
            wrap.className = 'filter-group';
            const head = document.createElement('div');
            head.className = 'filter-group-title';
            const text = document.createElement('span');
            text.textContent = title;
            head.appendChild(text);
            const grid = document.createElement('div');
            grid.className = 'filter-grid';
            if (withAll) {
                const allBtn = document.createElement('button');
                allBtn.type = 'button';
                allBtn.className = 'filter-all';
                allBtn.textContent = '全选';
                allBtn.addEventListener('click', function () {
                    const allChecked = Array.from(grid.querySelectorAll('input')).every(function (input) { return input.checked; });
                    grid.querySelectorAll('input').forEach(function (input) { input.checked = !allChecked; });
                    onChange(Array.from(grid.querySelectorAll('input:checked')).map(function (input) { return Number(input.value); }));
                });
                head.appendChild(allBtn);
            }
            items.forEach(function (item) {
                const label = document.createElement('label');
                label.className = 'filter-item';
                const input = document.createElement('input');
                input.type = 'checkbox';
                input.value = String(item.value);
                input.checked = selected.indexOf(item.value) !== -1;
                input.addEventListener('change', function () {
                    onChange(Array.from(grid.querySelectorAll('input:checked')).map(function (input) { return Number(input.value); }));
                });
                const caption = document.createElement('span');
                caption.textContent = item.label;
                label.appendChild(input);
                label.appendChild(caption);
                grid.appendChild(label);
            });
            wrap.appendChild(head);
            wrap.appendChild(grid);
            return wrap;
        };

        const buildRadioGroup = function (title, items, value, onChange) {
            const wrap = document.createElement('div');
            wrap.className = 'filter-group';
            const head = document.createElement('div');
            head.className = 'filter-group-title';
            head.textContent = title;
            const grid = document.createElement('div');
            grid.className = 'filter-grid';
            [{value: 0, label: '不限'}].concat(items).forEach(function (item) {
                const label = document.createElement('label');
                label.className = 'filter-item';
                const input = document.createElement('input');
                input.type = 'radio';
                input.name = 'filter-' + title;
                input.value = String(item.value);
                input.checked = Number(value) === item.value;
                input.addEventListener('change', function () { onChange(item.value); });
                const caption = document.createElement('span');
                caption.textContent = item.label;
                label.appendChild(input);
                label.appendChild(caption);
                grid.appendChild(label);
            });
            wrap.appendChild(head);
            wrap.appendChild(grid);
            return wrap;
        };

        // 知识点按章节分组；章节未选时展示全部章节，选了章节只展示对应章节的知识点
        const renderPointGroups = function () {
            const host = document.getElementById('filterPoints');
            if (!host || !draft) return;
            host.innerHTML = '';
            const groups = draft.sections.length
                ? sectionList.filter(function (item) { return draft.sections.indexOf(item.value) !== -1; })
                : sectionList;
            let shown = 0;
            groups.forEach(function (section) {
                const points = pointsOfSection(section.value);
                if (!points.length) return;
                shown++;
                const pointIds = points.map(function (point) { return point.value; });
                host.appendChild(buildCheckboxGroup(section.label + ' · 知识点', points, draft.points, function (values) {
                    // 只替换本组范围内的选择，避免把其他章节的知识点勾选冲掉
                    draft.points = draft.points.filter(function (id) { return pointIds.indexOf(id) === -1; }).concat(values);
                }, true));
            });
            if (!shown) host.innerHTML = '<div class="filter-empty">该考场暂无知识点。</div>';
        };

        const buildFilterBody = function () {
            filterBody.innerHTML = '';
            filterBody.appendChild(buildCheckboxGroup('章节', sectionList, draft.sections, function (values) {
                draft.sections = values;
                // 章节收敛后，剔除不在可见章节里的知识点
                const valid = [];
                (values.length ? sectionList.filter(function (item) { return values.indexOf(item.value) !== -1; }) : sectionList)
                    .forEach(function (section) { pointsOfSection(section.value).forEach(function (point) { valid.push(point.value); }); });
                draft.points = draft.points.filter(function (id) { return valid.indexOf(id) !== -1; });
                renderPointGroups();
            }, false));
            const pointHost = document.createElement('div');
            pointHost.id = 'filterPoints';
            filterBody.appendChild(pointHost);
            filterBody.appendChild(buildRadioGroup('题型', typeOptions, draft.questiontype, function (value) { draft.questiontype = value; }));
            filterBody.appendChild(buildRadioGroup('难度', levelOptions, draft.questionlevel, function (value) { draft.questionlevel = value; }));
            filterBody.appendChild(buildRadioGroup('形式', formOptions, draft.questionisparent, function (value) { draft.questionisparent = value; }));
            renderPointGroups();
        };

        const closeFilter = function () {
            filterSheet.classList.remove('open');
            filterSheet.setAttribute('aria-hidden', 'true');
            document.body.classList.remove('filter-open');
        };

        const openFilter = function () {
            // 与详情弹层互斥，避免两层遮罩叠加
            sheet.classList.remove('open');
            sheet.setAttribute('aria-hidden', 'true');
            draft = {
                sections: filter.sections.slice(),
                points: filter.points.slice(),
                questiontype: filter.questiontype,
                questionlevel: filter.questionlevel,
                questionisparent: filter.questionisparent
            };
            buildFilterBody();
            filterSheet.classList.add('open');
            filterSheet.setAttribute('aria-hidden', 'false');
            document.body.classList.add('filter-open');
        };

        const applyFilter = function () {
            filter.sections = draft.sections.slice();
            filter.points = draft.points.slice();
            filter.questiontype = draft.questiontype;
            filter.questionlevel = draft.questionlevel;
            filter.questionisparent = draft.questionisparent;
            closeFilter();
            renderChips();
            load(true);
        };

        const resetFilterDraft = function () {
            draft = {sections: [], points: [], questiontype: 0, questionlevel: 0, questionisparent: 0};
            buildFilterBody();
        };

        const clearCondition = function (key) {
            if (key === 'sections') filter.sections = [];
            else if (key === 'points') filter.points = [];
            else filter[key] = 0;
        };

        const chipTexts = function () {
            const chips = [];
            if (filter.sections.length) {
                chips.push({key: 'sections', text: '章节：' + filter.sections.map(function (id) { return labelOfOptions(sectionList, id); }).join('、')});
            }
            if (filter.points.length) {
                chips.push({key: 'points', text: '知识点：' + filter.points.map(function (id) { return pointMap[id] || String(id); }).join('、')});
            }
            if (filter.questiontype) chips.push({key: 'questiontype', text: '题型：' + labelOfOptions(typeOptions, filter.questiontype)});
            if (filter.questionlevel) chips.push({key: 'questionlevel', text: '难度：' + labelOfOptions(levelOptions, filter.questionlevel)});
            if (filter.questionisparent) chips.push({key: 'questionisparent', text: '形式：' + labelOfOptions(formOptions, filter.questionisparent)});
            return chips;
        };

        const renderChips = function () {
            const items = chipTexts();
            chipsEl.innerHTML = '';
            chipsEl.hidden = !items.length;
            items.forEach(function (item) {
                const chip = document.createElement('span');
                chip.className = 'qb-chip';
                const caption = document.createElement('span');
                caption.textContent = item.text;
                const close = document.createElement('button');
                close.type = 'button';
                close.className = 'qb-chip-close';
                close.setAttribute('aria-label', '移除' + item.text);
                close.textContent = '×';
                close.addEventListener('click', function () {
                    clearCondition(item.key);
                    renderChips();
                    load(true);
                });
                chip.appendChild(caption);
                chip.appendChild(close);
                chipsEl.appendChild(chip);
            });
            filterCountEl.hidden = !items.length;
            filterCountEl.textContent = String(items.length);
        };

        const updateLoadMore = function () {            const loaded = list.querySelectorAll('.qb-card').length;
            loadMore.classList.toggle('show', loaded < total);
            loadMore.disabled = false;
            loadMore.textContent = '加载更多';
        };

        const buildCard = function (question) {
            const card = document.createElement('pe-card');
            card.className = 'qb-card';
            card.setAttribute('thin', '');
            card.dataset.id = question.questionid;
            card.innerHTML =
                '<div class="qb-card-top">' +
                    '<div class="qb-tags"><span class="qb-tag type"></span><span class="qb-tag level"></span></div>' +
                    '<span class="qb-id">#' + question.questionid + '</span>' +
                '</div>' +
                '<div class="qb-text"></div>' +
                '<button class="qb-more" type="button">查看答案与解析 →</button>';
            card.querySelector('.qb-tag.type').textContent = typeOf(question.questiontype);
            card.querySelector('.qb-tag.level').textContent = question.levelName + (Number(question.questionisparent) === 1 ? ' · 题帽题' : '');
            card.querySelector('.qb-text').textContent = plain(question.question);
            card.querySelector('.qb-more').addEventListener('click', function () {
                showDetail(question.questionid);
            });
            return card;
        };

        const search = function () {
            const result = {keyword: keywordEl.value.trim()};
            // 与桌面端保持一致：sections / points 同时提交时，接口以 points 为准
            if (filter.sections.length) result.sections = filter.sections.slice();
            if (filter.points.length) result.points = filter.points.slice();
            if (filter.questiontype) result.questiontype = filter.questiontype;
            if (filter.questionlevel) result.questionlevel = filter.questionlevel;
            if (filter.questionisparent) result.questionisparent = filter.questionisparent;
            return result;
        };

        const load = async function (reset) {
            if (loading) return;
            loading = true;
            if (reset) {
                page = 0;
                total = 0;
                list.innerHTML = '';
            }
            page++;
            loadMore.disabled = true;
            loadMore.textContent = '加载中…';
            try {
                const result = await Phone.request('index.php/exam/phone/question/data', {
                    page: page,
                    limit: 20,
                    search: search()
                });
                const rows = (result && result.data) ? result.data : [];
                total = Number(result && result.total) || rows.length;
                rows.forEach(function (row) { list.appendChild(buildCard(row)); });
                if (!rows.length && page === 1) {
                    list.innerHTML = '<pe-card thin class="empty-card"><div class="empty-tip">没有找到符合条件的试题。</div></pe-card>';
                }
                updateLoadMore();
            } catch (error) {
                page = Math.max(0, page - 1);
                if (page === 0) list.innerHTML = '<pe-card thin class="empty-card"><div class="empty-tip">试题库加载失败，请稍后重试。</div></pe-card>';
                Phone.fail(error);
                updateLoadMore();
            } finally {
                loading = false;
            }
        };

        const showDetail = async function (questionId) {
            sheet.classList.add('open');
            sheet.setAttribute('aria-hidden', 'false');
            sheetBody.innerHTML = '<div class="detail-loading">正在加载…</div>';
            try {
                const detail = await Phone.request('index.php/exam/phone/question/detail', {questionid: questionId});
                sheetBody.innerHTML = renderDetail(detail);
            } catch (error) {
                sheetBody.innerHTML = '<div class="empty-tip">' + escapeHtml(error && error.message ? error.message : '试题详情加载失败。') + '</div>';
                Phone.fail(error);
            }
        };

        const renderDetail = function (detail) {
            if (!detail) return '<div class="empty-tip">未找到试题。</div>';
            const children = Array.isArray(detail.data) ? detail.data : [];
            const isParent = Number(detail.questionisparent) === 1 || children.length > 0;
            if (isParent) {
                return '<div class="detail-material">' + escapeHtml(plain(detail.question)) + '</div>' +
                    children.map(function (child, index) {
                        const options = parseOptions(child.questionhtml);
                        return '<div class="detail-child">' +
                            '<h3>第 ' + (index + 1) + ' 题 · ' + escapeHtml(typeOf(child.questiontype)) + '</h3>' +
                            '<div>' + escapeHtml(plain(child.question)) + '</div>' +
                            renderOptions(options, String(child.questionanswer || '')) +
                            renderAnswer(child.questionanswer, child.questiondescribe, options.length > 0) +
                            '</div>';
                    }).join('');
            }
            const options = parseOptions(detail.questionhtml);
            return '<div class="qb-tags"><span class="qb-tag">' + escapeHtml(typeOf(detail.questiontype)) + '</span>' +
                '<span class="qb-tag level">' + escapeHtml(detail.levelName) + '</span></div>' +
                '<div class="qb-detail-text">' + escapeHtml(plain(detail.question)) + '</div>' +
                renderOptions(options, String(detail.questionanswer || '')) +
                renderAnswer(detail.questionanswer, detail.questiondescribe, options.length > 0);
        };

        const renderOptions = function (options, answer) {
            if (!options.length) return '';
            const letters = String(answer).replace(/[^A-Za-z]/g, '').toUpperCase();
            return '<div class="detail-options">' + options.map(function (option) {
                return '<div class="detail-option ' + (letters.indexOf(option.letter) !== -1 ? 'correct' : '') + '">' +
                    '<b>' + escapeHtml(option.letter) + '.</b> ' + escapeHtml(option.text) + '</div>';
            }).join('') + '</div>';
        };

        const renderAnswer = function (answer, describe, objective) {
            const text = String(answer == null ? '' : answer).trim();
            const explain = plain(describe);
            return '<div class="detail-answer"><b>' + (objective ? '正确答案' : '参考答案') + '：</b>' +
                escapeHtml(text || '—') +
                (explain ? '<div class="detail-explain"><b>解析：</b>' + escapeHtml(explain) + '</div>' : '') +
                '</div>';
        };

        document.getElementById('qbSearch').addEventListener('click', function () { load(true); });
        document.getElementById('qbFilterBtn').addEventListener('click', openFilter);
        document.getElementById('filterClose').addEventListener('click', closeFilter);
        document.getElementById('filterMask').addEventListener('click', closeFilter);
        document.getElementById('filterReset').addEventListener('click', resetFilterDraft);
        document.getElementById('filterApply').addEventListener('click', applyFilter);
        document.getElementById('qbKeyword').addEventListener('keydown', function (event) {
            if (event.key === 'Enter') { event.preventDefault(); load(true); }
        });
        loadMore.addEventListener('click', function () { load(false); });
        document.getElementById('detailClose').addEventListener('click', function () {
            sheet.classList.remove('open');
            sheet.setAttribute('aria-hidden', 'true');
        });

        renderChips();
        load(true);
    });
    {/literal}
    {/block}
</script>

