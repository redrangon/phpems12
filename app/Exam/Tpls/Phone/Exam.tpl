{extends file="LayOut"}

{block name="appTitle"}正式考试 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}
    {if $model != 2}
        <div class="notice">
            本考场不是正式考试模式，请从模拟考试页进入。
            <br />
            <a href="index.php/exam/phone/mock" class="notice-link">去模拟考试 →</a>
        </div>
    {elseif $intime == 0}
        <div class="notice">
            本考场未在开放时间内，暂不能参加考试。开放时间：{$basic.opentime|default:"不限制"}，关闭时间：{$basic.closetime|default:"不限制"}。
        </div>
    {else}
        <pe-card title="{$basic.basic}">

            <div>
                <span>请确认考试时间和次数，进入后开始计时。</span><br />
                <span>考试时长以试卷为准</span>
                <span>及格线以试卷为准</span>
                {if $examNumber > 0}
                    <span>限考 {$examNumber} 次，已考 {$usedNumber} 次</span>
                {else}
                    <span>不限考试次数</span>
                {/if}
                {if $basic.facetime > 0}
                    <span>需人脸识别</span>
                {/if}
            </div>
        </pe-card>

        {if $guide}
            <pe-card title="考试须知" class="guide-card">
                <ol style="padding-left: 20px">
                    {foreach $guide as $text}
                        <li>{$text}</li>
                    {/foreach}
                </ol>
            </pe-card>
        {/if}

        {if $session}
            <pe-card thin class="session-card">
                <div class="session-title">
                    {$session.exam}
                    <span class="session-badge">未完成</span>
                </div>
                <div class="session-desc">
                    您于 {$session.startText} 开启了一场未完成的正式考试{if $session.answered > 0}，已作答 {$session.answered} 题{/if}。
                </div>
                <div class="session-actions">
                    <button class="btn-secondary" type="button" data-action="recover" data-session-id="{$session.examsessionid}">继续考试</button>
                    <button class="btn-danger" type="button" data-action="drop" data-session-id="{$session.examsessionid}">放弃考试</button>
                </div>
            </pe-card>
        {elseif $papers}
            {foreach $papers as $paper}
                <pe-card title="{$paper.exam}" class="paper-card">
                    <div class="paper-meta">
                        <span>总分 {$paper.totalScore} 分</span>
                        <span>及格 {$paper.passMark} 分</span>
                        <span>时长 {$paper.totalTime} 分钟</span>
                    </div>
                    {if $hasNumber}
                        <button class="start-btn" type="button" data-action="start" data-paper-id="{$paper.examid}">
                            <pe-icon name="play" size="18"></pe-icon>
                            <span>开始考试</span>
                        </button>
                    {else}
                        <button class="start-btn" type="button" disabled>
                            <span>考试次数已用完</span>
                        </button>
                    {/if}
                </pe-card>
            {/foreach}
        {else}
            <pe-card thin class="empty-card"><div class="empty-tip">本考场暂未配置正式考试试卷，请联系管理员。</div></pe-card>
        {/if}


    {/if}

    <pe-camera id="formalFaceCamera" title="人脸识别" width="90vw" verify-url="index.php/exam/app/session/draw" field-name="face"></pe-camera>
{/block}
<script type="module">
{block name="appScript"}
    import peRequest from './resources/components/core/pe-request.js';
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();
        const faceTime = Number('{$basic.facetime}') || 0;
        const camera = document.getElementById('formalFaceCamera');
        const buttons = document.querySelectorAll('[data-action="start"], [data-action="recover"], [data-action="drop"]');

        const goPaper = function (sessionId) {
            window.location.href = 'index.php/exam/phone/paper?sessionId=' + encodeURIComponent(sessionId);
        };

        const resetButtons = function () {
            buttons.forEach(function (button) { button.disabled = false; });
        };

        const drawPaper = async function (paperId) {
            const result = await peRequest.post('index.php/exam/app/session/draw', {paperId: paperId});
            if (!result?.sessionid) throw new Error('抽卷失败，请稍后重试');
            goPaper(result.sessionid);
        };

        document.querySelectorAll('[data-action="start"]').forEach(function (button) {
            button.addEventListener('click', async function () {
                const paperId = Number(button.dataset.paperId) || 0;
                if (!paperId) return;
                button.disabled = true;
                try {
                    if (faceTime > 0 && camera) {
                        camera.extraData = {paperId: paperId};
                        camera.open = true;
                        return;
                    }
                    await drawPaper(paperId);
                } catch (error) {
                    Phone.fail(error);
                    button.disabled = false;
                }
            });
        });

        if (camera) {
            camera.addEventListener('pe-camera-success', function (event) {
                const sessionId = event?.detail?.data?.sessionid;
                if (!sessionId) {
                    Phone.toast('抽卷失败，请重新拍照');
                    resetButtons();
                    return;
                }
                goPaper(sessionId);
            });
            camera.addEventListener('pe-camera-fail', function () {
                Phone.toast('人脸识别未通过，请重新拍照');
                resetButtons();
            });
            camera.addEventListener('pe-camera-close', function (event) {
                const success = event?.detail?.success;
                if (!success) {
                    resetButtons();
                }
            });
        }

        document.querySelectorAll('[data-action="recover"]').forEach(function (button) {
            button.addEventListener('click', async function () {
                const sessionId = button.dataset.sessionId;
                if (!sessionId) return;
                button.disabled = true;
                try {
                    await peRequest.post('index.php/exam/app/session/recover', {sessionId: sessionId});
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
                button.disabled = true;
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

