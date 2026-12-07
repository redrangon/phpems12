{extends file="LayOut"}

{block name="masterContent"}
    {literal}
    <style>
        .master-error {
            max-width: 620px;
            margin: 8vh auto 0;
            padding: 56px 40px 44px;
            background: #fff;
            border-radius: 16px;
            box-shadow: 0 12px 40px rgba(2, 117, 110, 0.10);
            text-align: center;
        }
        .master-error-code {
            font-size: 84px;
            font-weight: 700;
            line-height: 1;
            letter-spacing: 4px;
            color: #02756e;
        }
        .master-error-title {
            margin: 18px 0 0;
            font-size: 22px;
            font-weight: 600;
            color: #1f2937;
        }
        .master-error-summary {
            margin: 12px 0 0;
            font-size: 15px;
            line-height: 1.8;
            color: #6b7280;
        }
        .master-error-message {
            margin: 16px auto 0;
            max-width: 460px;
            padding: 10px 16px;
            background: #f3f7f6;
            border-radius: 10px;
            font-size: 14px;
            color: #374151;
        }
        .master-error-id,
        .master-error-detail {
            margin: 12px 0 0;
            font-size: 12px;
            color: #9ca3af;
            word-break: break-all;
        }
        .master-error-actions {
            display: flex;
            justify-content: center;
            gap: 12px;
            margin-top: 30px;
        }
        .master-error-btn {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            min-width: 132px;
            height: 42px;
            padding: 0 22px;
            border: 1px solid #d7e3e0;
            border-radius: 10px;
            background: #fff;
            color: #374151;
            font-size: 15px;
            text-decoration: none;
        }
        .master-error-btn.primary {
            border-color: #02756e;
            background: #02756e;
            color: #fff;
        }
    </style>
    {/literal}
    <div class="master-error">
        <div class="master-error-code">{$status}</div>
        <h1 class="master-error-title">{$title}</h1>
        <p class="master-error-summary">{$summary}</p>
        {if $message}
            <p class="master-error-message">{$message}</p>
        {/if}
        {if $errorId}
            <p class="master-error-id">错误编号：{$errorId}</p>
        {/if}
        {if $detail}
            <p class="master-error-detail">{$detail}</p>
        {/if}
        <div class="master-error-actions">
            <a class="master-error-btn primary" href="{$homeUrl}">回到后台首页</a>
            <a class="master-error-btn" href="{$backUrl}">返回上一页</a>
        </div>
    </div>
{/block}

<script type="module">
    {block name="masterScript"}
    Pe.dom.ready(function () {
        layOutInit('home');
    });
    {/block}
</script>
