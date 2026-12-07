{extends file="LayOut"}

{block name="appTitle"}正式考试 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="FormalMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-selectrule="{$selectrule}" data-facetime="{$basic.facetime}" data-title="{$basic.basic}" data-center="正式考试"></pe-breadcrumb>
                </pe-card>

                {if $model != 2}
                    <pe-card>
                        <pe-alert type="info" title="本考场不是正式考试模式">该考场未开启正式考试，请从考场详情页进入对应的练习或模拟考试。</pe-alert>
                        <div class="formal-notice-action">
                            <a class="mock-btn primary" href="index.php/exam/app/basic?basicId={$basicId}">返回考场详情</a>
                        </div>
                    </pe-card>
                {else}
                    {if $intime == 0}
                        <pe-card>
                            <pe-alert type="warning" title="当前考场不在开放时间内">
                                本考场开考时间 {if $basic.opentime}{$basic.opentime}{else}不限制{/if}，关闭时间 {if $basic.closetime}{$basic.closetime}{else}不限制{/if}，请准时参加考试。
                            </pe-alert>
                        </pe-card>
                    {/if}

                    <pe-card title="考试须知" style="margin-bottom: 10px;">
                        <ol class="mock-guide">
                            {foreach $guide as $no => $text}
                                <li class="mock-guide-item">
                                    <span class="mock-guide-no">{$no}</span>
                                    <span class="mock-guide-text">{$text}</span>
                                </li>
                            {/foreach}
                        </ol>
                        {if $examNumber > 0}
                            <div class="formal-number-tip">{if $examNumber > 0}本考场正式考试限 {$examNumber} 次，已参加 {$usedNumber} 次。{else}本考场正式考试不限次数。{/if}</div>
                        {/if}
                    </pe-card>

                    {if $intime == 1}
                        {if $session}
                            {* 未完成考试：继续或放弃，避免重复抽卷 *}
                            <pe-card title="未完成的考试">
                                <div class="mock-session">
                                    <div class="mock-session-main">
                                        <div class="mock-session-title">
                                            {$session.exam}
                                            <span class="mock-session-badge">进行中</span>
                                        </div>
                                        <div class="mock-session-desc">您于 {$session.startText} 开启了一场未完成的正式考试{if $session.answered > 0}，已作答 {$session.answered} 题{/if}。</div>
                                    </div>
                                    <div class="mock-session-actions">
                                        <button type="button" class="mock-btn primary" data-action="recover" data-sessionid="{$session.examsessionid}">
                                            <pe-icon name="play" size="14"></pe-icon><span>继续考试</span>
                                        </button>
                                        <button type="button" class="mock-btn danger" data-action="drop" data-sessionid="{$session.examsessionid}">
                                            <pe-icon name="clear" size="14"></pe-icon><span>放弃考试</span>
                                        </button>
                                    </div>
                                </div>
                            </pe-card>
                        {elseif $papers}
                            {if $selectrule == 1}
                                <pe-card title="正式考试 · {$basic.basic}">
                                    <div class="mock-paper-list">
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
                                                        <span class="mock-btn disabled" title="考试次数已用完">考试次数已用完</span>
                                                    {/if}
                                                </div>
                                            </div>
                                        {/foreach}
                                    </div>
                                </pe-card>
                            {else}
                                <pe-card>
                                    <div class="formal-start">
                                        {if $canStart}
                                            <button type="button" class="mock-btn primary formal-start-btn" data-action="start" data-paperid="0">
                                                <pe-icon name="play" size="16"></pe-icon><span>开始考试</span>
                                            </button>
                                        {else}
                                            <span class="mock-btn disabled formal-start-btn">考试次数已用完</span>
                                        {/if}
                                        <p class="formal-start-tip">点击开始后系统将随机抽取一份试卷，考试开始计时，请确保网络稳定。</p>
                                    </div>
                                </pe-card>
                            {/if}
                        {else}
                            <pe-card>
                                <div class="mock-empty">
                                    <pe-icon name="empty" size="40"></pe-icon>
                                    <p>暂无可参加的正式考试</p>
                                    <p class="mock-empty-tip">本考场还没有配置正式试卷，请稍后再来。</p>
                                </div>
                            </pe-card>
                        {/if}
                    {/if}
                {/if}
            </main>
        </div>
    </div>

    {* 正式考试开启人脸识别时，抽卷前先拍照，由 Session::Draw 完成人脸比对并抽卷 *}
    <pe-camera id="formalFaceCamera" title="人脸识别" width="520px" verify-url="index.php/exam/app/session/draw" field-name="face"></pe-camera>
{/block}
<script type="module">
    {block name="appScript"}
    {literal}
    import peRequest from './resources/components/core/pe-request.js';

    Pe.dom.ready(async function () {
        layOutInit();

        const pageCrumb = document.getElementById('pageCrumb');
        const basicId = Number(pageCrumb.dataset.basicid) || 0;
        const faceTime = Number(pageCrumb.dataset.facetime) || 0;
        const camera = document.getElementById('formalFaceCamera');

        const goPaper = (sessionId) => {
            window.location = 'index.php/exam/app/paper?sessionId=' + encodeURIComponent(sessionId);
        };

        const drawPaper = async (paperId) => {
            Pe.utils.showLoading('正在抽取试卷……');
            try {
                const res = await peRequest.post('index.php/exam/app/session/draw', { paperId });
                const sessionId = res?.sessionid;
                if (!sessionId) throw new Error('抽卷失败，请稍后重试');
                goPaper(sessionId);
            } catch (e) {
                Pe.utils.error(e.message || '开始考试失败，请稍后重试');
                resetButtons();
            } finally {
                Pe.utils.hideLoading();
            }
        };

        const resetButtons = () => {
            document.querySelectorAll('[data-action="start"]').forEach((btn) => { btn.disabled = false; });
        };

        const startExam = async (btn) => {
            const paperId = Number(btn.dataset.paperid) || 0;
            btn.disabled = true;
            // 开启人脸识别时，先走拍照上传，Session::Draw 校验通过会直接返回 sessionid
            if (faceTime > 0 && camera) {
                camera.extraData = { paperId };
                camera.open = true;
                return;
            }
            await drawPaper(paperId);
        };

        if (camera) {
            camera.addEventListener('pe-camera-success', (event) => {
                const sessionId = event?.detail?.data?.sessionid;
                if (!sessionId) {
                    Pe.utils.error('抽卷失败，请重新拍照');
                    resetButtons();
                    return;
                }
                goPaper(sessionId);
            });
            camera.addEventListener('pe-camera-fail', () => {
                Pe.utils.error('人脸识别未通过，请重新拍照');
                resetButtons();
            });
            camera.addEventListener('pe-camera-close', (event) => {
                if (!event?.detail?.success) resetButtons();
            });
        }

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

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 正式考试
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
                { label: pageCrumb.dataset.center || '正式考试' }
            ];
        });
    });
    {/literal}
    {/block}
</script>
