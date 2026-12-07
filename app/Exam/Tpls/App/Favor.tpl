{extends file="LayOut"}

{block name="appTitle"}习题收藏{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="ExerciseMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="习题收藏"></pe-breadcrumb>
                </pe-card>

                <pe-card title="习题收藏">
                    <pe-dynamic id="favorList" class="fv-wrap">
                        <div class="fv-ssr">
                            {if $favors}
                                {foreach $favors as $item}
                                    <article class="fv-card" data-favorid="{$item.favorid}">
                                        <div class="fv-head">
                                            <div class="fv-head-left">
                                                <span class="fv-no">#{$item.id}</span>
                                                <span class="fv-tag {$item.tagClass}">{$item.typeName}</span>
                                                <span class="fv-time">难度 {$item.levelName} · 收藏于 {$item.timeText}</span>
                                            </div>
                                            <button type="button" class="fv-unfavor" data-action="unfavor" data-id="{$item.id}">取消收藏</button>
                                        </div>
                                        {if $item.hasParent}
                                            <div class="fv-material">
                                                <div class="fv-material-label">材料</div>
                                                <div class="fv-material-text">{$item.parentHtml|nofilter}</div>
                                            </div>
                                        {/if}
                                        <div class="fv-question">{$item.contentHtml|nofilter}</div>
                                        {if $item.isChoice}
                                            <div class="fv-options">
                                                {foreach $item.options as $option}
                                                    <div class="fv-option{if $option.correct} correct{/if}">
                                                        <span class="fv-option-letter">{$option.letter}</span>
                                                        <span class="fv-option-text">{$option.text}</span>
                                                        {if $option.correct}<span class="fv-option-badge">正确答案</span>{/if}
                                                    </div>
                                                {/foreach}
                                            </div>
                                        {/if}
                                        <div class="fv-answer">
                                            正确答案：<b>{$item.answer}</b>
                                            {if $item.hasExplain}<span class="fv-explain"><strong>解析：</strong>{$item.explainHtml|nofilter}</span>{/if}
                                        </div>
                                    </article>
                                {/foreach}
                            {else}
                                <div class="fv-empty">还没有收藏的试题，在练习或阅卷时点「收藏」即可加入这里</div>
                            {/if}
                        </div>
                    </pe-dynamic>

                    <pe-pagination id="favorPager" current="1" page-size="{$limit}" total="{$total}" style="margin-top: 10px;"></pe-pagination>
                </pe-card>
            </main>
        </div>
    </div>
{/block}
<script type="module">
    {block name="appScript"}
    {literal}
    import DynamicPager from './resources/components/model/dynamicpager.js';
    import peRequest from './resources/components/core/pe-request.js';

    Pe.dom.ready(async function () {
        layOutInit();

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 练习中心 / 习题收藏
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
                    { label: '习题收藏' }
                ];
            });
        }

        const list = document.getElementById('favorList');
        const pager = document.getElementById('favorPager');
        if (!list || !pager) return;

        // 与服务端直出一致的卡片结构，供翻页复用
        const render = (data) => {
            const rows = data ?? [];
            if (!rows.length) {
                return html`<div class="fv-empty">还没有收藏的试题，在练习或阅卷时点「收藏」即可加入这里</div>`;
            }
            return html`
                ${rows.map((item) => html`
                    <article class="fv-card" data-favorid="${item.favorid}">
                        <div class="fv-head">
                            <div class="fv-head-left">
                                <span class="fv-no">#${item.id}</span>
                                <span class="fv-tag ${item.tagClass}">${item.typeName}</span>
                                <span class="fv-time">难度 ${item.levelName} · 收藏于 ${item.timeText}</span>
                            </div>
                            <button type="button" class="fv-unfavor" data-action="unfavor" data-id="${item.id}">取消收藏</button>
                        </div>
                        ${item.hasParent ? html`
                            <div class="fv-material">
                                <div class="fv-material-label">材料</div>
                                <div class="fv-material-text" .innerHTML=${item.parentHtml}></div>
                            </div>` : html``}
                        <div class="fv-question" .innerHTML=${item.contentHtml}></div>
                        ${item.isChoice ? html`
                            <div class="fv-options">
                                ${item.options.map((option) => html`
                                    <div class="fv-option ${option.correct ? 'correct' : ''}">
                                        <span class="fv-option-letter">${option.letter}</span>
                                        <span class="fv-option-text">${option.text}</span>
                                        ${option.correct ? html`<span class="fv-option-badge">正确答案</span>` : html``}
                                    </div>`)}
                            </div>` : html``}
                        <div class="fv-answer">
                            正确答案：<b>${item.answer}</b>
                            ${item.hasExplain ? html`<span class="fv-explain"><strong>解析：</strong><span .innerHTML=${item.explainHtml}></span></span>` : html``}
                        </div>
                    </article>`)}
            `;
        };

        const dynamicPager = new DynamicPager(list, pager, {
            dataList: 'index.php/exam/app/favor/data'
        }, render);

        dynamicPager.setSearch({ page: 1, limit: 10 });

        const load = async (silent) => {
            if (!silent) Pe.utils.showLoading('正在加载……');
            try {
                await dynamicPager.getDataList();
                const ssr = list.querySelector('.fv-ssr');
                if (ssr) ssr.remove();
            } catch (e) {
                Pe.utils.error(e.message || '收藏加载失败，请稍后重试');
            } finally {
                if (!silent) Pe.utils.hideLoading();
            }
        };

        await load(true);

        pager.addEventListener('pe-change', async (event) => {
            dynamicPager.setSearch({ page: event.detail.current, limit: event.detail.pageSize });
            await load();
        });

        // 取消收藏：直出卡片与异步卡片都走同一个事件代理
        list.addEventListener('click', async (event) => {
            const btn = event.target.closest('[data-action="unfavor"]');
            if (!btn) return;
            const questionId = Number(btn.dataset.id) || 0;
            if (!questionId) return;
            const ok = await Pe.utils.confirm({
                title: '取消收藏',
                content: '确定将该题移出收藏吗？',
                okText: '取消收藏',
                okType: 'danger'
            });
            if (!ok) return;
            try {
                await peRequest.post('index.php/exam/app/favor/unfavor', { questionId });
                Pe.utils.success('已取消收藏');
                await load(true);
            } catch (e) {
                Pe.utils.error(e.message || '操作失败，请稍后重试');
            }
        });
    });
    {/literal}
    {/block}
</script>
