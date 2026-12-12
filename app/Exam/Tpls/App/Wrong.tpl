{extends file="LayOut"}

{block name="appTitle"}错题本{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="ExerciseMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="错题本"></pe-breadcrumb>
                </pe-card>

                <pe-card title="错题本">
                    <div class="wrong-summary">
                        <div class="wrong-summary-item">
                            <span class="wrong-summary-value">{$stats.pending}</span>
                            <span class="wrong-summary-label">待重做</span>
                        </div>
                        <div class="wrong-summary-item">
                            <span class="wrong-summary-value mastered">{$stats.mastered}</span>
                            <span class="wrong-summary-label">已掌握</span>
                        </div>
                        <div class="wrong-summary-tip">最近一次答对进入「已掌握」；强化训练按连续答对 5 次判定掌握。</div>
                        <div class="wrong-actions">
                            <a class="wrong-export" href="index.php/exam/app/wrong/export?status={$status}&typeId={$typeId}">导出 Word（最多 100 题）</a>
                        </div>
                    </div>

                    <div class="wrong-tabs">
                        <a class="wrong-tab{if $status == 'pending'} active{/if}"
                           href="index.php/exam/app/wrong/index?status=pending&typeId={$typeId}">待重做</a>
                        <a class="wrong-tab{if $status == 'mastered'} active{/if}"
                           href="index.php/exam/app/wrong/index?status=mastered&typeId={$typeId}">已掌握</a>
                        <span class="wrong-tab-divider"></span>
                        {foreach $types as $type}
                            <a class="wrong-tab{if $type.active} active{/if}"
                               href="index.php/exam/app/wrong/index?status={$status}&typeId={$type.id}">{$type.name}</a>
                        {/foreach}
                    </div>

                    <pe-dynamic id="wrongList" class="wrong-wrap" data-status="{$status}" data-type-id="{$typeId}">
                        <div class="wrong-ssr">
                            {if $wrongs}
                                {foreach $wrongs as $wrong}
                                    <article class="wrong-card" data-answerid="{$wrong.answerid}">
                                        <div class="wrong-head">
                                            <div class="wrong-head-left">
                                                <span class="wrong-no">#{$wrong.id}</span>
                                                <span class="wrong-tag {$wrong.tagClass}">{$wrong.typeName}</span>
                                                <span class="wrong-point">{$wrong.pointName}</span>
                                                <span class="wrong-time">作答 {$wrong.attempts} 次 · {$wrong.timeText}</span>
                                            </div>
                                            <span class="wrong-status{if $wrong.mastered} mastered{/if}">{$wrong.statusText}</span>
                                        </div>
                                        {if $wrong.hasParent}
                                            <div class="wrong-material">
                                                <div class="wrong-material-label">材料</div>
                                                <div class="wrong-material-text">{$wrong.parentHtml|nofilter}</div>
                                            </div>
                                        {/if}
                                        <div class="wrong-question">{$wrong.contentHtml|nofilter}</div>
                                        {if $wrong.isChoice}
                                            <div class="wrong-options">
                                                {foreach $wrong.options as $option}
                                                    <div class="wrong-option{if $option.correct} correct{/if}">
                                                        <span class="wrong-option-letter">{$option.letter}</span>
                                                        <span class="wrong-option-text">{$option.text}</span>
                                                        {if $option.correct}<span class="wrong-option-badge">正确答案</span>{/if}
                                                    </div>
                                                {/foreach}
                                            </div>
                                        {/if}
                                        <div class="wrong-answers">
                                            <div class="wrong-answer-row">
                                                <span class="wrong-answer-label">你的答案</span>
                                                <span class="wrong-answer-value wrong-user-answer">{if $wrong.lastAnswerEmpty}未作答{else}{$wrong.lastAnswer|escape}{/if}</span>
                                             </div>
                                            {if $wrong.showCorrectAnswer}
                                                <div class="wrong-answer-row">
                                                    <span class="wrong-answer-label">正确答案</span>
                                                    <span class="wrong-answer-value">{$wrong.answer|escape}</span>
                                                </div>
                                            {else}
                                                <div class="wrong-answer-tip">{$wrong.answerTip|escape}</div>
                                            {/if}
                                            {if $wrong.hasExplain && $wrong.answerMode != 'mastery'}
                                                <div class="wrong-explain"><strong>解析：</strong>{$wrong.explainHtml|nofilter}</div>
                                            {/if}
                                        </div>
                                        <div class="wrong-foot">
                                            <span>累计答错 {$wrong.wrongCount} 次</span>
                                            <a class="wrong-redo" href="{$wrong.redoUrl}">重做本题</a>
                                        </div>
                                    </article>
                                {/foreach}
                            {else}
                                <div class="wrong-empty">当前没有{if $status == 'mastered'}已掌握{else}待重做{/if}的错题。</div>
                            {/if}
                        </div>
                    </pe-dynamic>

                    <pe-pagination id="wrongPager" current="1" page-size="{$limit}" total="{$total}" style="margin-top: 10px;"></pe-pagination>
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
                    { label: '错题本' }
                ];
            });
        }

        const list = document.getElementById('wrongList');
        const pager = document.getElementById('wrongPager');
        if (!list || !pager) return;
        const status = list.dataset.status || 'pending';
        const typeId = Number(list.dataset.typeId) || 0;

        const render = (data) => {
            const rows = data ?? [];
            if (!rows.length) {
                return html`<div class="wrong-empty">当前没有${status === 'mastered' ? '已掌握' : '待重做'}的错题。</div>`;
            }
            return html`
                ${rows.map((item) => html`
                    <article class="wrong-card" data-answerid="${item.answerid}">
                        <div class="wrong-head">
                            <div class="wrong-head-left">
                                <span class="wrong-no">#${item.id}</span>
                                <span class="wrong-tag ${item.tagClass}">${item.typeName}</span>
                                <span class="wrong-point">${item.pointName}</span>
                                <span class="wrong-time">作答 ${item.attempts} 次 · ${item.timeText}</span>
                            </div>
                            <span class="wrong-status ${item.mastered ? 'mastered' : ''}">${item.statusText}</span>
                        </div>
                        ${item.hasParent ? html`
                            <div class="wrong-material">
                                <div class="wrong-material-label">材料</div>
                                <div class="wrong-material-text" .innerHTML=${item.parentHtml}></div>
                            </div>` : html``}
                        <div class="wrong-question" .innerHTML=${item.contentHtml}></div>
                        ${item.isChoice ? html`
                            <div class="wrong-options">
                                ${item.options.map((option) => html`
                                    <div class="wrong-option ${option.correct ? 'correct' : ''}">
                                        <span class="wrong-option-letter">${option.letter}</span>
                                        <span class="wrong-option-text">${option.text}</span>
                                        ${option.correct ? html`<span class="wrong-option-badge">正确答案</span>` : html``}
                                    </div>`)}
                            </div>` : html``}
                        <div class="wrong-answers">
                            <div class="wrong-answer-row">
                                <span class="wrong-answer-label">你的答案</span>
                                <span class="wrong-answer-value wrong-user-answer">${item.lastAnswerEmpty ? '未作答' : item.lastAnswer}</span>
                            </div>
                            ${item.showCorrectAnswer ? html`
                                <div class="wrong-answer-row">
                                    <span class="wrong-answer-label">正确答案</span>
                                    <span class="wrong-answer-value">${item.answer}</span>
                                </div>` : html`
                                <div class="wrong-answer-tip">${item.answerTip}</div>`}
                            ${item.hasExplain && item.answerMode !== 'mastery' ? html`<div class="wrong-explain"><strong>解析：</strong><span .innerHTML=${item.explainHtml}></span></div>` : html``}
                        </div>
                        <div class="wrong-foot">
                            <span>累计答错 ${item.wrongCount} 次</span>
                            <a class="wrong-redo" href="${item.redoUrl}">重做本题</a>
                        </div>
                    </article>`)}
            `;
        };

        const dynamicPager = new DynamicPager(list, pager, {
            dataList: 'index.php/exam/app/wrong/data'
        }, render);
        dynamicPager.setSearch({ page: 1, limit: 10, status, typeId });

        const load = async (silent) => {
            if (!silent) Pe.utils.showLoading('正在加载……');
            try {
                await dynamicPager.getDataList();
                const ssr = list.querySelector('.wrong-ssr');
                if (ssr) ssr.remove();
            } catch (e) {
                Pe.utils.error(e.message || '错题加载失败，请稍后重试');
            } finally {
                if (!silent) Pe.utils.hideLoading();
            }
        };

        await load(true);

        pager.addEventListener('pe-change', async (event) => {
            dynamicPager.setSearch({ page: event.detail.current, limit: event.detail.pageSize, status, typeId });
            await load();
        });
    });
    {/literal}
    {/block}
</script>
