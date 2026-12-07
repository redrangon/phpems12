{extends file="LayOut"}

{block name="appTitle"}成绩单 - {$record.exam|default:"考试记录"}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}
    {if $error}
        <div class="error-card">{$error}</div>
        <div class="action-row">
            <a class="primary" href="index.php/exam/phone/history">返回考试记录</a>
        </div>
    {else}
        <pe-card thin class="result-hero {if $passed}pass{elseif $failed}fail{else}pending{/if}">
            <h1>{$record.exam}</h1>
            <div class="result-status">{$record.typeName} · {$record.statusName}</div>
            <div class="score-line">
                <b>{$record.score}</b>
                <span>/ {$record.totalScore} 分</span>
            </div>
            <p class="result-desc">
                及格线 {$record.passMark} 分{if $pending}，主观题待老师批阅后更新成绩{elseif $passed}，恭喜通过本次考试{else}，本次未达到及格线{/if}。
            </p>
        </pe-card>

        <pe-card title="考试信息" class="info-card">
            <div class="info-row"><span>考试时间</span><span>{$record.startText}</span></div>
            <div class="info-row"><span>答题时长</span><span>{$record.timeText}</span></div>
            <div class="info-row"><span>考生</span><span>{$record.name}</span></div>
        </pe-card>

        {if $typeRows}
            <pe-card title="题型分析" class="analysis-card">
                {foreach $typeRows as $row}
                    <div class="analysis-row">
                        <div class="analysis-top">
                            <span>{$row.name}</span>
                            <b>{$row.rightScore} / {$row.totalScore} 分</b>
                        </div>
                        <div class="analysis-foot">
                            <span>答对 {$row.right} / {$row.total} 题</span>
                            <span>正确率 {$row.rate}</span>
                        </div>
                    </div>
                {/foreach}
            </pe-card>
        {/if}

        {if $pointRows}
            <pe-card title="知识点掌握" class="analysis-card">
                {foreach $pointRows as $row}
                    <div class="analysis-row">
                        <div class="analysis-top">
                            <span>{$row.name}</span>
                            <b>{$row.rate}</b>
                        </div>
                        <div class="analysis-foot">
                            <span>答对 {$row.right} / {$row.total} 题</span>
                        </div>
                    </div>
                {/foreach}
            </pe-card>
        {/if}

        <div class="action-row">
            <a href="index.php/exam/phone/history">返回记录</a>
            {if !$formal}
                <a class="primary" href="index.php/exam/phone/history/detail?ehId={$ehid}">查看解析</a>
            {/if}
        </div>
    {/if}
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () { layOutInit(); });
{/block}
</script>
