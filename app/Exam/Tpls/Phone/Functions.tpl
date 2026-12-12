{extends file="LayOut"}

{block name="appTitle"}{$pageTitle|default:"功能列表"}{/block}
{block name="appMeta"}
    {if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}
{/block}
{block name="appContent"}
    <pe-card thin class="hero-card">
        <div class="hero-body">
            <h1>{$basic.basic|default:"当前考场"}</h1>
            <div class="tag-row">
                <span class="tag{if $basic.model == 2} formal{/if}">{$basic.modelLabel|default:"自由练习"}</span>
            </div>
            <p class="hero-desc">选择要进行的考试功能。</p>
        </div>
    </pe-card>

    <pe-card title="考试功能" class="action-card">
        {if $menu}
            <div class="entry-grid">
                {foreach $menu as $item}
                    {if $item.disabled || !$item.href}
                        <button class="entry-btn" type="button" disabled>
                            <pe-icon name="{$item.icon}" size="18"></pe-icon>
                            <span>{$item.label}</span>
                        </button>
                    {else}
                        <a class="entry-btn" href="{$item.href}">
                            <pe-icon name="{$item.icon}" size="18"></pe-icon>
                            <span>{$item.label}</span>
                        </a>
                    {/if}
                {/foreach}
            </div>
        {else}
            <p class="opened-tip">当前考场暂无可用的考试功能。</p>
        {/if}
    </pe-card>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();
    });
{/block}
</script>
