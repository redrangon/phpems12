{extends file="LayOut"}

{block name="appTitle"}练习中心 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}

    {if $basic.model == 2}
        <div class="formal-tip">
            本考场为正式考试模式，练习中心不开放。请进入正式考试页参加考试。
            <br />
            <a href="index.php/exam/phone/exam">去正式考试</a>
        </div>
    {else}
        <pe-card title="{$basic.basic}" class="summary-card">
            <div class="stat-row">
                <div class="stat-item">
                    <div class="stat-value">{$summary.points}</div>
                    <div class="stat-label">知识点</div>
                </div>
                <div class="stat-item">
                    <div class="stat-value">{$summary.numbers}</div>
                    <div class="stat-label">题目</div>
                </div>
                <div class="stat-item">
                    <div class="stat-value">{$summary.practiced}</div>
                    <div class="stat-label">已练</div>
                </div>
                <div class="stat-item">
                    <div class="stat-value">{$summary.donepoints}</div>
                    <div class="stat-label">已开始</div>
                </div>
            </div>
            <div class="stat-row stat-row-answer">
                <div class="stat-item">
                    <div class="stat-value">{$summary.answered}</div>
                    <div class="stat-label">已答</div>
                </div>
                <div class="stat-item">
                    <div class="stat-value answer-right">{$summary.right}</div>
                    <div class="stat-label">答对</div>
                </div>
                <div class="stat-item">
                    <div class="stat-value answer-wrong">{$summary.wrong}</div>
                    <div class="stat-label">答错</div>
                </div>
                <div class="stat-item">
                    <div class="stat-value">{$summary.accuracyText}</div>
                    <div class="stat-label">正确率</div>
                </div>
            </div>
        </pe-card>

        <a class="wrong-entry" href="index.php/exam/phone/wrong/index">
            <span>
                <b>错题本</b>
                <small>{$summary.wrong} 道待重做</small>
            </span>
            <span class="wrong-entry-arrow">›</span>
        </a>

        <button type="button" class="practice-clear-btn" id="clearPractice">清空当前考场练习记录</button>

        {if $sections}
            {foreach $sections as $section}
                <pe-card title="{$section.section} （ 共 {$section.total} 题 ）" class="section-card">
                    <div class="point-list">
                        {foreach $section.points as $point}
                            <div class="point-row">
                                <div class="point-main">
                                    <span class="point-name">{$point.point}</span>
                                    <span class="point-meta">
                                        {if $point.progress > 0}已练 {$point.progress}/{if $point.total > 0}{$point.total}{else}—{/if} 题{else}共 {if $point.total > 0}{$point.total}{else}—{/if} 题{/if}
                                    </span>
                                </div>
                                {if $basic.intime == 0}
                                    <button class="point-btn" type="button" disabled>未开放</button>
                                {else}
                                    <button class="point-btn{if $point.progress > 0} primary{/if}"
                                            type="button"
                                            data-point-id="{$point.pointid}"
                                            data-progress="{$point.progress}">
                                        {if $point.progress > 0}继续练习{else}开始练习{/if}
                                    </button>
                                {/if}
                            </div>
                        {/foreach}
                    </div>
                </pe-card>
            {/foreach}
        {else}
            <pe-card thin class="empty-card"><div class="empty-tip">本考场还没有配置练习知识点，请稍后再来。</div></pe-card>
        {/if}
    {/if}
{/block}
<script type="module">
{block name="appScript"}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();

        const clearPractice = document.getElementById('clearPractice');
        if (clearPractice) {
            clearPractice.addEventListener('click', async function () {
                const confirmed = await Phone.confirm('清空当前考场全部练习记录？答题、练习进度和强化训练排期都会删除，且不可恢复。', {
                    title: '清空练习记录',
                    confirmText: '清空',
                    cancelText: '取消'
                });
                if (!confirmed) return;
                clearPractice.disabled = true;
                try {
                    await Phone.request('index.php/exam/phone/exercise/clear', {});
                    Phone.toast.success('练习记录已清空');
                    setTimeout(function () { window.location.reload(); }, 800);
                } catch (error) {
                    Phone.fail(error);
                    clearPractice.disabled = false;
                }
            });
        }

        const buttons = document.querySelectorAll('.point-btn[data-point-id]');
        if (!buttons.length) return;

        buttons.forEach(function (button) {
            button.addEventListener('click', async function () {
                const pointId = Number(button.dataset.pointId) || 0;
                if (!pointId) return;
                button.disabled = true;
                try {
                    await Phone.request('index.php/exam/app/exercise/progress', {pointId: pointId});
                    window.location.href = 'index.php/exam/phone/exercise/paper?pointId=' + encodeURIComponent(pointId);
                } catch (error) {
                    Phone.fail(error);
                    button.disabled = false;
                }
            });
        });
    });
{/block}
</script>

