{extends file="LayOut"}

{block name="appTitle"}复习记录 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <pe-card thin class="drill-head-card">
        <h1>复习记录</h1>
        <div class="drill-head-stats">
            <span>共 <b>{$total}</b> 条</span>
        </div>
        <p>记录每次到期复习的结果和下一次复习时间。</p>
    </pe-card>

    <pe-phone-tabs class="wrong-status-tabs" type="capsule" link-mode active-key="history">
        <pe-phone-tab-pane key="today" label="今日复习" href="index.php/exam/phone/drill/index"></pe-phone-tab-pane>
        <pe-phone-tab-pane key="history" label="复习记录" href="index.php/exam/phone/drill/history"></pe-phone-tab-pane>
    </pe-phone-tabs>

    <div class="drill-log-list">
        {if $logs}
            {foreach $logs as $log}
                <pe-card thin class="drill-log">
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
                </pe-card>
            {/foreach}
        {else}
            <pe-card thin class="empty-card">
                <div class="empty-tip">还没有复习记录。</div>
                <p class="drill-empty-tip">完成一次到期复习后，这里会记录答对/答错和下一次复习时间。</p>
            </pe-card>
        {/if}
    </div>
{/block}

<script type="module">
    {block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();
    });
    {/block}
</script>
