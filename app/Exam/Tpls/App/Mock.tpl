{extends file="LayOut"}

{block name="appTitle"}模拟考试 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="ExerciseMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="模拟考试"></pe-breadcrumb>
                </pe-card>

                {if $formal}
                    <pe-card>
                        <pe-alert type="info" title="本考场为正式考试模式">正式考试请在「正式考试」页参加，模拟考试入口不提供抽卷。</pe-alert>
                        <div class="formal-notice-action">
                            <a class="mock-btn primary" href="index.php/exam/app/exam">进入正式考试</a>
                        </div>
                    </pe-card>
                {else}
                    {if $basic.intime == 0}
                        <pe-card>
                            <pe-alert type="warning" title="当前考场不在开放时间内">本考场暂未开放，开放后即可参加模拟考试。</pe-alert>
                        </pe-card>
                    {/if}

                    <pe-card title="考试须知">
                        <ol class="mock-guide">
                            {foreach $guide as $no => $text}
                                <li class="mock-guide-item">
                                    <span class="mock-guide-no">{$no}</span>
                                    <span class="mock-guide-text">{$text}</span>
                                </li>
                            {/foreach}
                        </ol>
                    </pe-card>

                    {if $session}
                        {* 存在未完成的考试会话时，先让考生继续或放弃，避免重复抽卷 *}
                        <pe-card title="未完成的考试">
                            <div class="mock-session">
                                <div class="mock-session-main">
                                    <div class="mock-session-title">
                                        {$session.exam}
                                        <span class="mock-session-badge">进行中</span>
                                    </div>
                                    <div class="mock-session-desc">您于 {$session.startText} 开启了一场未完成的考试{if $session.answered > 0}，已作答 {$session.answered} 题{/if}。</div>
                                </div>
                                <div class="mock-session-actions">
                                    <button type="button" class="mock-btn primary" data-action="recover" data-sessionid="{$session.examsessionid}"{if $basic.intime == 0} disabled{/if}>
                                        <pe-icon name="play" size="14"></pe-icon><span>继续考试</span>
                                    </button>
                                    <button type="button" class="mock-btn danger" data-action="drop" data-sessionid="{$session.examsessionid}">
                                        <pe-icon name="clear" size="14"></pe-icon><span>放弃考试</span>
                                    </button>
                                </div>
                            </div>
                        </pe-card>
                    {elseif $papers}
                        <pe-card title="模拟考试 · {$basic.basic}">
                            <div class="mock-paper-list" id="mockPaperList">
                                {foreach $papers as $paper}
                                    <div class="mock-paper" data-paperid="{$paper.examid}">
                                        <div class="mock-paper-main">
                                            <h3 class="mock-paper-title">{$paper.exam}</h3>
                                            <div class="mock-paper-meta">
                                                <span class="mock-paper-meta-item">试卷总分：<b>{$paper.totalScore}</b> 分</span>
                                                <span class="mock-paper-meta-item">及格分：<b>{$paper.passMark}</b> 分</span>
                                                <span class="mock-paper-meta-item">考试时间：<b>{$paper.totalTime}</b> 分钟</span>
                                                <span class="mock-paper-tag">{$paper.typeName}</span>
                                            </div>
                                        </div>
                                        <div class="mock-paper-action">
                                            {if $canStart}
                                                <button type="button" class="mock-btn primary" data-action="start" data-paperid="{$paper.examid}">
                                                    <pe-icon name="play" size="14"></pe-icon><span>开始考试</span>
                                                </button>
                                            {else}
                                                <span class="mock-btn disabled" title="当前不可参加考试">开始考试</span>
                                            {/if}
                                        </div>
                                    </div>
                                {/foreach}
                            </div>
                        </pe-card>
                    {else}
                        <pe-card>
                            <div class="mock-empty">
                                <pe-icon name="empty" size="40"></pe-icon>
                                <p>暂无模拟考试</p>
                                <p class="mock-empty-tip">本考场还没有配置模拟试卷，请稍后再来。</p>
                            </div>
                        </pe-card>
                    {/if}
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

        const pageCrumb = document.getElementById('pageCrumb');
        const basicId = Number(pageCrumb.dataset.basicid) || 0;

        // 进入答题页（答题页按 sessionId 读取本场试卷）
        const goPaper = (sessionId) => {
            window.location = 'index.php/exam/app/paper?sessionId=' + encodeURIComponent(sessionId);
        };

        // 抽卷后进入答题页（答题页按 sessionId 读取本场试卷）
        const startExam = async (btn) => {
            const paperId = Number(btn.dataset.paperid) || 0;
            if (!paperId) return;
            btn.disabled = true;
            Pe.utils.showLoading('正在抽取试卷……');
            try {
                const res = await peRequest.post('index.php/exam/app/session/draw', { paperId });
                const sessionId = res?.sessionid;
                if (!sessionId) throw new Error('抽卷失败，请稍后重试');
                goPaper(sessionId);
            } catch (e) {
                Pe.utils.error(e.message || '开始考试失败，请稍后重试');
                btn.disabled = false;
            } finally {
                Pe.utils.hideLoading();
            }
        };

        const recoverExam = async (btn) => {
            const sessionId = btn.dataset.sessionid || '';
            if (!sessionId) return;
            btn.disabled = true;
            Pe.utils.showLoading('正在恢复考试……');
            try {
                await peRequest.post('index.php/exam/app/session/recover', { sessionId });
                goPaper(sessionId);
            } catch (e) {
                Pe.utils.error(e.message || '继续考试失败，请稍后重试');
                btn.disabled = false;
            } finally {
                Pe.utils.hideLoading();
            }
        };

        const dropExam = async (btn) => {
            const sessionId = btn.dataset.sessionid || '';
            if (!sessionId) return;
            const confirmed = await Pe.utils.confirm({
                title: '放弃考试',
                content: '放弃后本场未完成的试卷与作答记录会被删除，且不可恢复，确定放弃吗？',
                okText: '放弃',
                okType: 'danger'
            });
            if (!confirmed) return;
            Pe.utils.showLoading('正在放弃考试……');
            try {
                await peRequest.post('index.php/exam/app/session/drop', { sessionId });
                Pe.utils.success('已放弃本场考试');
                window.location.reload();
            } catch (e) {
                Pe.utils.error(e.message || '放弃考试失败，请稍后重试');
            } finally {
                Pe.utils.hideLoading();
            }
        };

        document.querySelectorAll('[data-action]').forEach((btn) => {
            btn.addEventListener('click', async () => {
                const action = btn.dataset.action;
                if (action === 'start') await startExam(btn);
                if (action === 'recover') await recoverExam(btn);
                if (action === 'drop') await dropExam(btn);
            });
        });

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 模拟考试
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
                    label: pageCrumb.dataset.title,
                    href: 'index.php/exam/app/basic?basicId=' + basicId
                },
                { label: pageCrumb.dataset.center || '模拟考试' }
            ];
        });
    });
    {/literal}
    {/block}
</script>
