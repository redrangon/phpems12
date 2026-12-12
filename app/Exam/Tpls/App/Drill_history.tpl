{extends file="LayOut"}

{block name="appTitle"}复习记录 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="ExerciseMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="复习记录"></pe-breadcrumb>
                </pe-card>

                <pe-card title="复习记录">
                    <div class="drill-tabs">
                        <a class="drill-tab" href="{$backUrl}">今日复习</a>
                        <a class="drill-tab active" href="index.php/exam/app/drill/history">复习记录</a>
                    </div>

                    {if $logs}
                        <div class="drill-log-list">
                            {foreach $logs as $log}
                                <article class="drill-log">
                                    <div class="drill-log-head">
                                        <span class="drill-log-result{if $log.isCorrect} right{else} wrong{/if}">{$log.resultText}</span>
                                        <span class="drill-log-point">{$log.pointName}</span>
                                        <span class="drill-log-time">{$log.timeText}</span>
                                    </div>
                                    <div class="drill-log-question">{$log.content|escape}</div>
                                    <div class="drill-log-meta">
                                        <span>阶段 {$log.stageBefore} → {$log.stageAfter}</span>
                                        <span>下次复习：{$log.nextTimeText}</span>
                                        {if $log.answer}<span>答案：{$log.answer|escape}</span>{/if}
                                    </div>
                                </article>
                            {/foreach}
                        </div>
                        <div class="drill-log-total">共 {$total} 条复习记录</div>
                    {else}
                        <div class="drill-empty">
                            <p>还没有复习记录。</p>
                            <p class="drill-empty-tip">完成一次到期复习后，这里会记录答对/答错和下一次复习时间。</p>
                        </div>
                    {/if}
                </pe-card>
            </main>
        </div>
    </div>
{/block}

<script type="module">
    {block name="appScript"}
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
                    { label: '复习记录' }
                ];
            });
        }
    });
    {/block}
</script>
