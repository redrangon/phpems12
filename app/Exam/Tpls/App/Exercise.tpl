{extends file="LayOut"}

{block name="appTitle"}练习中心 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="ExerciseMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="练习中心"></pe-breadcrumb>
                </pe-card>

                {if $basic.intime == 0}
                    <pe-card>
                        <pe-alert type="warning" title="当前考场不在开放时间内">本考场暂未开放，开放后即可开始练习。</pe-alert>
                    </pe-card>
                {/if}

                <pe-card title="练习中心 · {$basic.basic}">
                    <div class="stat-row">
                        <div class="stat-item">
                            <div class="stat-value">{$summary.points}</div>
                            <div class="stat-label">知识点</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$summary.donepoints}</div>
                            <div class="stat-label">已练知识点</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$summary.numbers}</div>
                            <div class="stat-label">可练习题量</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$summary.practiced}</div>
                            <div class="stat-label">已练题量</div>
                        </div>
                    </div>

                    <div class="stat-row answer-stat-row">
                        <div class="stat-item">
                            <div class="stat-value">{$summary.answered}</div>
                            <div class="stat-label">已答题数</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value answer-right">{$summary.right}</div>
                            <div class="stat-label">答对数</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value answer-wrong">{$summary.wrong}</div>
                            <div class="stat-label">答错数</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$summary.accuracyText}</div>
                            <div class="stat-label">正确率</div>
                        </div>
                    </div>
                    <div class="answer-stat-note">已答、对错和正确率按最近一次作答统计；历史无逐题记录的进度仍计入上方的已练题量。</div>

                    {if $sections}
                        <ul class="knowledge-tree" id="knowledgeTree">
                            {foreach $sections as $section}
                                <li class="tree-node" data-type="section">
                                    <div class="tree-node-header expanded" data-toggle>
                                        <span class="tree-toggle"><pe-icon name="arrow-down" size="14"></pe-icon></span>
                                        <span class="tree-node-label">{$section.section}</span>
                                        <span class="tree-count">{$section.points|count} 个知识点 · {$section.total} 题</span>
                                    </div>
                                    <ul class="tree-children expanded">
                                        {foreach $section.points as $point}
                                            <li class="tree-node" data-type="point">
                                                <div class="tree-node-header">
                                                    <span class="tree-toggle leaf"></span>
                                                    <span class="tree-node-label" title="{$point.point}">{$point.point}</span>
                                                    <span class="tree-progress state-{$point.state}" data-pointid="{$point.pointid}">{$point.progress}/{$point.total}</span>
                                                    <button type="button" class="tree-btn" data-pointid="{$point.pointid}" data-point="{$point.point}">练习</button>
                                                </div>
                                            </li>
                                        {/foreach}
                                    </ul>
                                </li>
                            {/foreach}
                        </ul>
                    {else}
                        <div class="state-tip">该考场暂未配置知识点，请联系管理员</div>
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

        const knowledgeTree = document.getElementById('knowledgeTree');
        const pageCrumb = document.getElementById('pageCrumb');

        // 章节展开 / 收起
        if (knowledgeTree) {
            knowledgeTree.querySelectorAll('[data-toggle]').forEach((header) => {
                header.addEventListener('click', () => {
                    const node = header.closest('.tree-node');
                    const children = node?.querySelector(':scope > .tree-children');
                    if (!children) return;
                    children.classList.toggle('collapsed');
                    header.classList.toggle('expanded');
                });
            });

            // 练习：先登记进度，再进入答题页
            knowledgeTree.querySelectorAll('.tree-btn').forEach((btn) => {
                btn.addEventListener('click', async () => {
                    const pointId = Number(btn.dataset.pointid) || 0;
                    if (!pointId) return;
                    btn.disabled = true;
                    try {
                        await peRequest.post('index.php/exam/app/exercise/progress', { pointId });
                        window.location = 'index.php/exam/app/exercise/paper?pointId=' + encodeURIComponent(pointId);
                    } catch (e) {
                        Pe.utils.error(e.message || '登记练习进度失败');
                        btn.disabled = false;
                    }
                });
            });
        }

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 练习中心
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
                { label: pageCrumb.dataset.center || '练习中心' }
            ];
        });
    });
    {/block}
</script>
