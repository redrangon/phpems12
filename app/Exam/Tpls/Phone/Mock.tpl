{extends file="LayOut"}

{block name="appTitle"}模拟考试 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}
    {if $formal}
        <div class="notice">
            本考场为正式考试模式，模拟考试入口不提供抽卷。请进入正式考试页参加考试。
            <br />
            <a href="index.php/exam/phone/exam" class="notice-link">去正式考试 →</a>
        </div>
    {else}
        <pe-card title="{$basic.basic}" class="info-card">
            <p>模拟考试不限制考试次数。进入试卷后开始计时，提交后可查看成绩与解析。</p>
        </pe-card>

        {if $intime == 0}
            <div class="notice">当前考场不在开放时间内，开放后即可参加模拟考试。</div>
        {/if}

        {if $session}
            <pe-card thin class="session-card">
                <div class="session-title">
                    {$session.exam}
                    <span class="session-badge">未完成</span>
                </div>
                <div class="session-desc">
                    您于 {$session.startText} 开启了一场未完成的考试{if $session.answered > 0}，已作答 {$session.answered} 题{/if}。
                </div>
                <div class="session-actions">
                    <button class="btn-secondary" type="button" data-action="recover" data-session-id="{$session.examsessionid}"{if $intime == 0} disabled{/if}>继续考试</button>
                    <button class="btn-danger" type="button" data-action="drop" data-session-id="{$session.examsessionid}">放弃考试</button>
                </div>
            </pe-card>
        {elseif $papers}
            {foreach $papers as $paper}
                <pe-card thin class="paper-card">
                    <div class="paper-head">
                        <h2>{$paper.exam}</h2>
                        <span class="paper-tag">{$paper.typeName}</span>
                    </div>
                    <div class="paper-meta">
                        <span>总分 {$paper.totalScore} 分</span>
                        <span>及格 {$paper.passMark} 分</span>
                        <span>时长 {$paper.totalTime} 分钟</span>
                    </div>
                    <button class="paper-btn" type="button" data-action="start" data-paper-id="{$paper.examid}"{if !$canStart} disabled{/if}>
                        <span>{if $canStart}开始考试{else}当前不可参加{/if}</span>
                    </button>
                </pe-card>
            {/foreach}
        {else}
            <pe-card thin class="empty-card"><div class="empty-tip">本考场暂未配置模拟试卷，请稍后再来。</div></pe-card>
        {/if}
    {/if}
{/block}


<script type="module">
    {block name="appScript"}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();
        const goPaper = function (sessionId) {
            window.location.href = 'index.php/exam/phone/paper?sessionId=' + encodeURIComponent(sessionId);
        };
        const lock = function (button) {
            if (!button) return;
            button.disabled = true;
        };

        document.querySelectorAll('[data-action="start"]').forEach(function (button) {
            button.addEventListener('click', async function () {
                const paperId = Number(button.dataset.paperId) || 0;
                if (!paperId) return;
                lock(button);
                try {
                    const result = await Phone.request('index.php/exam/app/session/draw', {paperId: paperId});
                    if (!result || !result.sessionid) throw new Error('抽卷失败，请稍后重试');
                    goPaper(result.sessionid);
                } catch (error) {
                    Phone.fail(error);
                    button.disabled = false;
                }
            });
        });

        document.querySelectorAll('[data-action="recover"]').forEach(function (button) {
            button.addEventListener('click', async function () {
                const sessionId = button.dataset.sessionId;
                if (!sessionId) return;
                lock(button);
                try {
                    await Phone.request('index.php/exam/app/session/recover', {sessionId: sessionId});
                    goPaper(sessionId);
                } catch (error) {
                    Phone.fail(error);
                    button.disabled = false;
                }
            });
        });

        document.querySelectorAll('[data-action="drop"]').forEach(function (button) {
            button.addEventListener('click', async function () {
                const sessionId = button.dataset.sessionId;
                if (!sessionId) return;
                const confirmed = await Phone.confirm('放弃后本场未完成的试卷与作答记录会被删除，且不可恢复，确定放弃吗？', {
                    title: '放弃考试',
                    confirmText: '放弃',
                    cancelText: '继续考试'
                });
                if (!confirmed) return;
                lock(button);
                try {
                    await Phone.request('index.php/exam/app/session/drop', {sessionId: sessionId});
                    Phone.toast('已放弃本场考试');
                    setTimeout(function () { window.location.reload(); }, 900);
                } catch (error) {
                    Phone.fail(error);
                    button.disabled = false;
                }
            });
        });
    });
    {/block}
</script>

