{extends file="LayOut"}

{block name="appTitle"}{$status} {$title} - PHPEMS 在线学习与考试{/block}
{block name="appMeta"}<meta name="robots" content="noindex" />{/block}
{block name="appContent"}
    <div class="page-main">
        <section class="error-panel">
            <div class="error-code">{$status}</div>
            <h1 class="error-title">{$title}</h1>
            <p class="error-summary">{$summary}</p>
            {if $message}
                <p class="error-message">{$message}</p>
            {/if}
            {if $errorId}
                <p class="error-id">错误编号：{$errorId}</p>
            {/if}
            {if $detail}
                <p class="error-detail">{$detail}</p>
            {/if}
            <div class="error-actions">
                <a class="error-btn primary" href="{$homeUrl}">回到首页</a>
                <a class="error-btn" href="{$backUrl}">返回上一页</a>
            </div>
        </section>
    </div>
{/block}
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();
    });
{/block}
