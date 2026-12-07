{extends file="LayOut"}

{block name="appTitle"}成绩单{if $record.exam} - {$record.exam}{/if}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {if $formal}{include file="FormalMenu"}{else}{include file="ExerciseMenu"}{/if}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="成绩单"></pe-breadcrumb>
                </pe-card>

                {if $error}
                    <pe-card title="成绩单">
                        <pe-alert type="warning" title="无法查看该成绩">{$error}</pe-alert>
                        <div class="hr-actions" style="margin-top: 18px;">
                            <a class="nav-btn back" href="index.php/exam/app/history">返回考试记录</a>
                        </div>
                    </pe-card>
                {else}
                    <div class="hr-wrap">
                        {* 成绩概览：试卷名、通过情况、分数与关键指标 *}
                        <div class="hr-card">
                            <div class="hr-head">
                                <div>
                                    <div class="hr-exam">
                                        {$record.exam}
                                        <pe-badge value="{$record.typeName}"></pe-badge>
                                    </div>
                                    {if $pending}
                                        <div class="hr-verdict pending">等待评卷，分数以老师批阅结果为准</div>
                                    {/if}
                                    {if $passed}
                                        <div class="hr-verdict pass">恭喜您通过考试</div>
                                    {/if}
                                    {if $failed}
                                        <div class="hr-verdict fail">很遗憾，您没有通过考试</div>
                                    {/if}
                                    <div class="hr-meta">
                                        <span>总分：<b>{$record.totalScore}</b> 分</span>
                                        <span>合格分数线：<b>{$record.passMark}</b> 分</span>
                                        <span>答卷耗时：<b>{$record.timeText}</b></span>
                                        <span>考试时间：<b>{$record.startText}</b></span>
                                    </div>
                                </div>
                                <div class="hr-score">
                                    <div class="hr-score-value {$record.statusClass}">{$record.score}</div>
                                    <div class="hr-score-unit">得分 / {$record.totalScore}</div>
                                </div>
                            </div>
                        </div>

                        {if $pending}
                            <div class="hr-card">
                                <pe-alert type="info" title="答卷已提交">本试卷包含主观题，请等待教师评卷后查看最终成绩。</pe-alert>
                            </div>
                        {else}
                            <div class="hr-card">
                                <h3 class="hr-section-title">试卷分析</h3>
                                {if $typeRows}
                                    <div class="hr-table-wrap">
                                        <table class="hr-table">
                                            <thead>
                                                <tr>
                                                    <th>题型</th>
                                                    <th>总题数</th>
                                                    <th>答对题数</th>
                                                    <th>总分</th>
                                                    <th>得分</th>
                                                    <th>正确率</th>
                                                </tr>
                                            </thead>
                                            <tbody>
                                                {foreach $typeRows as $row}
                                                    <tr>
                                                        <td>{$row.name}</td>
                                                        <td>{$row.total}</td>
                                                        <td>{$row.right}</td>
                                                        <td>{$row.totalScore}</td>
                                                        <td>{$row.rightScore}</td>
                                                        <td class="rate-cell">{$row.rate}</td>
                                                    </tr>
                                                {/foreach}
                                            </tbody>
                                        </table>
                                    </div>
                                {else}
                                    <div class="hr-empty">本次答卷暂无可统计的题型数据</div>
                                {/if}

                                <h3 class="hr-section-title" style="margin-top: 26px;">知识点掌握</h3>
                                {if $pointRows}
                                    <div class="hr-table-wrap">
                                        <table class="hr-table">
                                            <thead>
                                                <tr>
                                                    <th>知识点</th>
                                                    <th>总题数</th>
                                                    <th>答对题数</th>
                                                    <th>正确率</th>
                                                </tr>
                                            </thead>
                                            <tbody>
                                                {foreach $pointRows as $row}
                                                    <tr>
                                                        <td>{$row.name}</td>
                                                        <td>{$row.total}</td>
                                                        <td>{$row.right}</td>
                                                        <td class="rate-cell">{$row.rate}</td>
                                                    </tr>
                                                {/foreach}
                                            </tbody>
                                        </table>
                                    </div>
                                {else}
                                    <div class="hr-empty">本次答卷暂无可统计的知识点数据</div>
                                {/if}
                            </div>
                        {/if}

                        <div class="hr-actions">
                            {if !$formal}
                                <a class="nav-btn next" href="index.php/exam/app/history/detail?ehId={$ehid}">查看试卷解析</a>
                            {/if}
                            <a class="nav-btn back" href="index.php/exam/app/history">返回考试记录</a>
                        </div>
                    </div>
                {/if}
            </main>
        </div>
    </div>
{/block}
<script type="module">
    {block name="appScript"}
    {literal}
    import peRequest from './resources/components/core/pe-request.js';

    Pe.dom.ready(async function () {
        layOutInit();

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 考试记录 / 成绩单
        const pageCrumb = document.getElementById('pageCrumb');
        if (!pageCrumb) return;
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
                { label: '考试记录', href: 'index.php/exam/app/history' },
                { label: '成绩单' }
            ];
        });
    });
    {/literal}
    {/block}
</script>
