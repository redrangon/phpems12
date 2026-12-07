{extends file="LayOut"}

{block name="appTitle"}{$status} {$title}{/block}
{block name="appContent"}
    <div class="phone-error">
        <div class="phone-error-code">{$status}</div>
        <h1 class="phone-error-title">{$title}</h1>
        <p class="phone-error-summary">{$summary}</p>
        {if $message}
            <p class="phone-error-message">{$message}</p>
        {/if}
        {if $errorId}
            <p class="phone-error-id">错误编号：{$errorId}</p>
        {/if}
        {if $detail}
            <p class="phone-error-detail">{$detail}</p>
        {/if}
        <div class="phone-error-actions">
            <a class="phone-error-btn primary" href="{$homeUrl}">回到首页</a>
            <a class="phone-error-btn" href="{$backUrl}">返回上一页</a>
        </div>
    </div>
{/block}
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();
    });
{/block}
