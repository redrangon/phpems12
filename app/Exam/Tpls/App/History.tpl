{extends file="LayOut"}

{block name="appTitle"}考试记录 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {if $formal}{include file="FormalMenu"}{else}{include file="ExerciseMenu"}{/if}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="考试记录"></pe-breadcrumb>
                </pe-card>

                {if $basic.intime == 0}
                    <pe-card>
                        <pe-alert type="warning" title="当前考场不在开放时间内">本考场暂未开放，开放后即可参加考试。</pe-alert>
                    </pe-card>
                {/if}

                <pe-card title="考试记录 · {$basic.basic}">
                    <div class="stat-row">
                        <div class="stat-item">
                            <div class="stat-value">{$summary.count}</div>
                            <div class="stat-label">考试场次</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$summary.pass}</div>
                            <div class="stat-label">通过次数</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$summary.max}</div>
                            <div class="stat-label">最高分</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$summary.rateText}</div>
                            <div class="stat-label">平均正确率</div>
                        </div>
                    </div>

                    {if !$formal}
                        <div class="history-filter" id="historyFilter">
                            {foreach $types as $type}
                                <button type="button" class="filter-btn{if $type.type == $examType} active{/if}" data-type="{$type.type}">{$type.label}</button>
                            {/foreach}
                        </div>
                    {/if}

                    <pe-dynamic id="historyList" class="history-list">
                        {if $total > 0}
                            {* 首屏服务端直出，翻页或切换类型后改走异步渲染 *}
                            <div class="history-ssr seocontent">
                                {foreach $records as $r}
                                    <div class="history-card" data-ehid="{$r.ehid}">
                                        <div class="history-card-header">
                                            <div class="history-card-title">
                                                {$r.exam}
                                                <span class="type-badge badge-{$r.typeClass}">{$r.typeName}</span>
                                            </div>
                                            <div class="history-score">
                                                <span class="score-value score-{$r.statusClass}">{$r.score}</span>
                                                <span class="score-unit">/ {$r.totalScore}</span>
                                            </div>
                                        </div>
                                        <div class="history-meta">
                                            <div class="history-meta-item">
                                                <div class="history-meta-label">考试时间</div>
                                                <div class="history-meta-value">{$r.startText}</div>
                                            </div>
                                            <div class="history-meta-item">
                                                <div class="history-meta-label">答题时长</div>
                                                <div class="history-meta-value">{$r.timeText}</div>
                                            </div>
                                            <div class="history-meta-item">
                                                <div class="history-meta-label">正确率</div>
                                                <div class="history-meta-value">{if $r.totalNumber > 0}{$r.rateText}（{$r.rightNumber}/{$r.totalNumber} 题）{else}—{/if}</div>
                                            </div>
                                            <div class="history-meta-item">
                                                <div class="history-meta-label">状态</div>
                                                <div><span class="history-status status-{$r.statusClass}">{$r.statusName}</span></div>
                                            </div>
                                        </div>
                                        <div class="history-actions">
                                            <a class="action-btn detail" href="index.php/exam/app/history/result?ehId={$r.ehid}">
                                                <pe-icon name="list" size="14"></pe-icon><span>{if $r.analysisable}详细{else}成绩单{/if}</span>
                                            </a>
                                            {if $r.analysisable}
                                                <a class="action-btn analysis" href="index.php/exam/app/history/detail?ehId={$r.ehid}">
                                                    <pe-icon name="search" size="14"></pe-icon><span>解析</span>
                                                </a>
                                            {/if}
                                            {if $r.retakeable}
                                                <button type="button" class="action-btn retake" data-action="retake" data-basicid="{$basicId}">
                                                    <pe-icon name="refresh" size="14"></pe-icon><span>重做</span>
                                                </button>
                                            {/if}
                                            {if $r.wrongable}
                                                <span class="action-btn disabled" title="即将开放">
                                                    <pe-icon name="warning" size="14"></pe-icon><span>错题</span>
                                                </span>
                                            {/if}
                                            {if $r.deletable}
                                                <button type="button" class="action-btn wrong" data-action="delete" data-ehid="{$r.ehid}">
                                                    <pe-icon name="clear" size="14"></pe-icon><span>删除</span>
                                                </button>
                                            {/if}
                                        </div>
                                    </div>
                                {/foreach}
                            </div>
                        {else}
                            <div class="state-tip">{if $formal}本考场暂无正式考试记录{else}本考场暂无考试记录，先去练习中心练一练吧{/if}</div>
                        {/if}
                    </pe-dynamic>

                    <pe-pagination id="historyPager" style="margin-top: 10px;"></pe-pagination>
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

        const historyList = document.getElementById('historyList');
        const historyPager = document.getElementById('historyPager');
        const historyFilter = document.getElementById('historyFilter');
        const pageCrumb = document.getElementById('pageCrumb');
        const basicId = Number(pageCrumb.dataset.basicid) || 0;

        // 与服务端直出保持一致的记录卡片
        const formalMode = !historyFilter;
        const historyRender = (data) => {
            const rows = data ?? [];
            if (!rows.length) {
                return html`<div class="state-tip">${formalMode ? '本考场暂无正式考试记录' : '本考场暂无考试记录，先去练习中心练一练吧'}</div>`;
            }
            return html`
                ${rows.map((item) => html`
                <div class="history-card" data-ehid="${item.ehid}">
                    <div class="history-card-header">
                        <div class="history-card-title">
                            ${item.exam}
                            <span class="type-badge badge-${item.typeClass}">${item.typeName}</span>
                        </div>
                        <div class="history-score">
                            <span class="score-value score-${item.statusClass}">${item.score}</span>
                            <span class="score-unit">/ ${item.totalScore}</span>
                        </div>
                    </div>
                    <div class="history-meta">
                        <div class="history-meta-item">
                            <div class="history-meta-label">考试时间</div>
                            <div class="history-meta-value">${item.startText}</div>
                        </div>
                        <div class="history-meta-item">
                            <div class="history-meta-label">答题时长</div>
                            <div class="history-meta-value">${item.timeText}</div>
                        </div>
                        <div class="history-meta-item">
                            <div class="history-meta-label">正确率</div>
                            <div class="history-meta-value">${Number(item.totalNumber) > 0
                                ? `${item.rateText}（${item.rightNumber}/${item.totalNumber} 题）`
                                : '—'}</div>
                        </div>
                        <div class="history-meta-item">
                            <div class="history-meta-label">状态</div>
                            <div><span class="history-status status-${item.statusClass}">${item.statusName}</span></div>
                        </div>
                    </div>
                    <div class="history-actions">
                        <a class="action-btn detail" href="index.php/exam/app/history/result?ehId=${item.ehid}">
                            <pe-icon name="list" size="14"></pe-icon><span>${item.analysisable ? '详细' : '成绩单'}</span>
                        </a>
                        ${item.analysisable ? html`
                            <a class="action-btn analysis" href="index.php/exam/app/history/detail?ehId=${item.ehid}">
                                <pe-icon name="search" size="14"></pe-icon><span>解析</span>
                            </a>` : html``}
                        ${item.retakeable ? html`
                            <button type="button" class="action-btn retake" data-action="retake" data-retake="${item.ehid}">
                                <pe-icon name="refresh" size="14"></pe-icon><span>重做</span>
                            </button>` : html``}
                        ${item.wrongable ? html`
                            <span class="action-btn disabled" title="即将开放">
                                <pe-icon name="warning" size="14"></pe-icon><span>错题</span>
                            </span>` : html``}
                        ${item.deletable ? html`
                            <button type="button" class="action-btn wrong" data-action="delete" data-ehid="${item.ehid}">
                                <pe-icon name="clear" size="14"></pe-icon><span>删除</span>
                            </button>` : html``}
                    </div>
                </div>
                `)}
            `;
        };

        const $dynamicPager = new DynamicPager(historyList, historyPager, {
            dataList: 'index.php/exam/app/history/data'
        }, historyRender);

        let examType = historyFilter ? (Number(historyFilter.querySelector('.filter-btn.active')?.dataset.type) || 0) : 2;

        const getDataList = async () => {
            Pe.utils.showLoading('正在加载……');
            try {
                await $dynamicPager.getDataList();
                // 异步数据接管后移除首屏直出内容，避免与渲染结果重复
                const ssr = historyList.querySelector('.history-ssr');
                if (ssr) ssr.remove();
            } finally {
                Pe.utils.hideLoading();
            }
        };

        $dynamicPager.setSearch({ examType, page: 1, limit: 10 });

        // 首屏直出内容由异步渲染接管（翻页、切换类型共用一条数据链路）
        await getDataList();

        // 翻页
        historyPager.addEventListener('pe-change', async (event) => {
            $dynamicPager.setSearch({ page: event.detail.current, limit: event.detail.pageSize });
            await getDataList();
        });

        // 切换考试类型（正式考试模式不显示类型筛选）
        historyFilter?.querySelectorAll('.filter-btn').forEach((btn) => {
            btn.addEventListener('click', async () => {
                examType = Number(btn.dataset.type) || 0;
                historyFilter.querySelectorAll('.filter-btn').forEach((item) => item.classList.remove('active'));
                btn.classList.add('active');
                $dynamicPager.setSearch({ examType, page: 1 });
                await getDataList();
                historyPager.current = 1;
            });
        });

        // 重做 / 删除：统一在列表容器上做事件代理，直出卡片与异步卡片都生效
        historyList.addEventListener('click', async (event) => {
            const btn = event.target.closest('[data-action]');
            if (!btn) return;
            const action = btn.dataset.action;
            if (action === 'retake') {
                await retake(btn.dataset.retake);
            }
            if (action === 'delete') {
                await remove(btn.dataset.ehid);
            }
        });

        // 重做：按当前考场模式重新建一场答题会话（非正式考场即为模拟考试）
        const retake = async (ehId) => {
            try {
                const data = await peRequest.post('index.php/exam/app/session/retest', {ehId:ehId??0});
                window.location.href = 'index.php/exam/app/paper?sessionId='+data.sessionid;
            } catch (e) {
                Pe.utils.error(e.message || '进入考试失败，请稍后重试');
            }
        };

        const remove = async (ehId) => {
            if (!ehId) return;
            const confirmed = await Pe.utils.confirm({
                title: '删除考试记录',
                content: '删除后该场成绩与阅卷明细都会清空，且不可恢复，确定删除吗？',
                okText: '删除',
                okType: 'danger'
            });
            if (!confirmed) return;
            try {
                await peRequest.post('index.php/exam/app/history/delete', { ehId: Number(ehId) });
                Pe.utils.success('已删除该场记录');
                await getDataList();
            } catch (e) {
                Pe.utils.error(e.message || '删除失败，请稍后重试');
            }
        };

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 考试记录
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
                    href: 'index.php/exam/app/basic?basicId=' + basicId
                },
                { label: pageCrumb.dataset.center || '考试记录' }
            ];
        });
    });
    {/literal}
    {/block}
</script>
