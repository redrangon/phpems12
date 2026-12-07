{extends file="LayOut"}

{block name="appTitle"}阅卷详情{if $record.exam} - {$record.exam}{/if}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {if $formal}{include file="FormalMenu"}{else}{include file="ExerciseMenu"}{/if}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="考试记录"></pe-breadcrumb>
                </pe-card>

                {if $error}
                    <pe-card title="阅卷详情">
                        <pe-alert type="warning" title="无法查看该记录">{$error}</pe-alert>
                        <div class="rd-error-actions">
                            <a class="nav-btn back" href="index.php/exam/app/history">返回考试记录</a>
                        </div>
                    </pe-card>
                {else}
                    <div class="rd-paper" id="paperRoot" data-total="{$paper.totalNumber}">
                        {* 试卷概览：标题、考生信息、总得分与通过状态 *}
                        <div class="rd-summary">
                            <div class="rd-summary-left">
                                <div class="rd-title">
                                    {$record.exam}
                                    <span class="type-badge badge-{$record.typeClass}">{$record.typeName}</span>
                                </div>
                                <div class="rd-meta">
                                    <span class="rd-meta-item"><span class="rd-meta-label">考生</span>{$record.name}</span>
                                    <span class="rd-meta-item"><span class="rd-meta-label">准考证号</span>{$record.passport}</span>
                                    <span class="rd-meta-item"><span class="rd-meta-label">考试时间</span>{$record.startText}</span>
                                    <span class="rd-meta-item"><span class="rd-meta-label">用时</span>{$record.timeText}</span>
                                    <span class="rd-meta-item"><span class="rd-meta-label">题目</span>{$paper.totalNumber} 题，已答 {$paper.answeredNumber} 题</span>
                                    <span class="rd-meta-item"><span class="rd-meta-label">及格线</span>{$record.passMark}</span>
                                </div>
                            </div>
                            <div class="rd-summary-right">
                                <div class="rd-score score-{$record.statusClass}">{$record.score}<span class="rd-score-unit">/ {$record.totalScore}</span></div>
                                <div class="rd-status status-{$record.statusClass}">{$record.statusName}</div>
                            </div>
                        </div>

                        {* 答题卡：按题型分组，点题号直接跳到该题 *}
                        <div class="rd-navcard">
                            <div class="rd-navcard-head">
                                <div class="rd-navcard-title">答题卡</div>
                                <div class="rd-legend">
                                    <span class="rd-legend-item"><i class="rd-legend-dot correct"></i>正确</span>
                                    <span class="rd-legend-item"><i class="rd-legend-dot wrong"></i>错误</span>
                                    <span class="rd-legend-item"><i class="rd-legend-dot partial"></i>部分正确</span>
                                    <span class="rd-legend-item"><i class="rd-legend-dot blank"></i>未作答</span>
                                </div>
                            </div>
                            {foreach $paper.groups as $group}
                                <div class="rd-navgroup">
                                    <div class="rd-navgroup-title">{$group.title}<span class="rd-navgroup-count">{$group.count} 题</span></div>
                                    <div class="rd-dots">
                                        {foreach $group.dots as $dot}
                                            <button type="button" class="rd-dot {$dot.status}{if $dot.index == 0} active{/if}" data-index="{$dot.index}">{$dot.no}</button>
                                        {/foreach}
                                    </div>
                                </div>
                            {/foreach}
                        </div>

                        {* 逐题卡片：一次只显示当前一题，上一题 / 下一题切换 *}
                        {foreach $paper.questions as $q}
                            <div class="rd-q {$q.status}{if $q.index != 0} hidden{/if}" data-index="{$q.index}">
                                <div class="rd-q-head">
                                    <div class="rd-q-head-left">
                                        <span class="rd-q-no">{$q.no}</span>
                                        <span class="rd-q-type {$q.tagClass}">{$q.typeName}</span>
                                   </div>
                                    <div class="rd-q-head-right">
                                        <span class="rd-badge {$q.status}">{$q.statusName}</span>
                                        <span class="rd-q-score{if $q.isZero} zero{/if}">{$q.score}/{$q.fullScore}</span>
                                        <button type="button" class="flag-btn favor-btn" data-action="favor" data-qid="{$q.id}">
                                            <pe-icon name="star" size="14"></pe-icon><span class="favor-text">收藏</span>
                                        </button>
                                    </div>
                                </div>

                                {if $q.points}
                                    <div class="rd-points">
                                        {foreach $q.points as $point}
                                            <span class="rd-point">{$point}</span>
                                        {/foreach}
                                    </div>
                                {/if}

                                {if $q.hasMaterial}
                                    <div class="rd-material">
                                        <div class="rd-material-label">材料</div>
                                        <div class="rd-material-text">{$q.materialHtml|nofilter}</div>
                                    </div>
                                {/if}

                                {if $q.isParent}
                                    <div class="rd-material-tip">材料内容已并入题干。</div>
                                {/if}

                                <div class="rd-q-body">{$q.contentHtml|nofilter}</div>

                                {if $q.choice}
                                    <ul class="rd-options">
                                        {foreach $q.options as $option}
                                            <li class="rd-option {$option.state}">
                                                <span class="rd-option-letter">{$option.letter}</span>
                                                <span class="rd-option-text">{$option.text}</span>
                                                {if $option.badge}
                                                    <span class="rd-option-badge">{if $option.mark}{$option.mark}&nbsp;{/if}{$option.badge}</span>
                                                {/if}
                                            </li>
                                        {/foreach}
                                    </ul>
                                {else}
                                    <div class="rd-answers">
                                        <div class="rd-answer-row">
                                            <span class="rd-answer-label">你的答案</span>
                                            <span class="rd-answer-text">{if $q.userAnswer}{$q.userAnswer}{else}<em>未作答</em>{/if}</span>
                                        </div>
                                        <div class="rd-answer-row">
                                            <span class="rd-answer-label">正确答案</span>
                                            <span class="rd-answer-text right">{$q.correctAnswer}</span>
                                        </div>
                                    </div>
                                {/if}

                                <div class="rd-analysis">
                                    <div class="rd-analysis-label">解析</div>
                                    <div class="rd-analysis-text">{if $q.hasExplain}{$q.explainHtml|nofilter}{else}该题暂无解析{/if}</div>
                                </div>

                                <div class="rd-q-nav">
                                    <button type="button" class="nav-btn prev" data-action="prev"{if $q.isFirst} disabled{/if}>← 上一题</button>
                                    <a class="nav-btn back" href="index.php/exam/app/history">返回考试记录</a>
                                    <button type="button" class="nav-btn next" data-action="next"{if $q.isLast} disabled{/if}>下一题 →</button>
                                </div>
                            </div>
                        {/foreach}

                        {if !$paper.totalNumber}
                            <pe-card>
                                <pe-alert type="info" title="暂无答卷明细">这条记录没有保存答题明细，可能答题过程中途退出。</pe-alert>
                            </pe-card>
                        {/if}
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

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 考试记录 / 阅卷详情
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
                    { label: '考试记录', href: 'index.php/exam/app/history' },
                    { label: '阅卷详情' }
                ];
            });
        }

        const root = document.getElementById('paperRoot');
        if (!root) return;

        const cards = [...root.querySelectorAll('.rd-q')];
        const dots = [...root.querySelectorAll('.rd-dot')];
        const total = cards.length;
        let current = 0;

        const show = (index) => {
            current = Math.min(Math.max(index, 0), total - 1);
            cards.forEach((card, i) => card.classList.toggle('hidden', i !== current));
            dots.forEach((dot, i) => dot.classList.toggle('active', i === current));
            const card = cards[current];
            if (card) {
                const top = card.getBoundingClientRect().top + window.scrollY - 20;
                window.scrollTo({ top, behavior: 'smooth' });
            }
        };

        cards.forEach((card, index) => {
            const prev = card.querySelector('[data-action="prev"]');
            const next = card.querySelector('[data-action="next"]');
            if (prev) prev.addEventListener('click', () => show(index - 1));
            if (next) next.addEventListener('click', () => show(index + 1));
        });
        dots.forEach((dot) => dot.addEventListener('click', () => show(Number(dot.dataset.index))));

        // 收藏 / 取消收藏：阅卷页没有考试会话，接口按登录态校验
        root.addEventListener('click', async (event) => {
            const btn = event.target.closest('[data-action="favor"]');
            if (!btn) return;
            const questionId = Number(btn.dataset.qid) || 0;
            if (!questionId) return;
            const favored = btn.classList.contains('favored');
            try {
                await peRequest.post('index.php/exam/app/favor/' + (favored ? 'unfavor' : 'favor'), { questionId });
                btn.classList.toggle('favored', !favored);
                const text = btn.querySelector('.favor-text');
                if (text) text.textContent = favored ? '收藏' : '已收藏';
                Pe.utils.success(favored ? '已取消收藏' : '收藏成功');
            } catch (e) {
                Pe.utils.error(e.message || '操作失败，请稍后重试');
            }
        });

        show(0);
    });
    {/literal}
    {/block}
</script>
