{extends file="LayOut"}

{block name="appTitle"}{$pageTitle|default:"内容详情"}{/block}
{block name="appMeta"}
    {if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}
    {if $metaKeywords}<meta name="keywords" content="{$metaKeywords}" />{/if}
{/block}

{block name="appContent"}
    {if $item}
        <pe-card class="article-card" thin>
            <article class="article-body">
                <h1 class="article-title">{$item.contenttitle}</h1>
                <div class="article-meta">
                    <span><pe-icon name="time" size="14"></pe-icon>{$item.contentinputtime}</span>
                    <span><pe-icon name="eye" size="14"></pe-icon>{$item.contentview|default:0} 阅读</span>
                    {if $item.contentusername}
                        <span><pe-icon name="user" size="14"></pe-icon>{$item.contentusername}</span>
                    {/if}
                    {if $item.contentmodifytime}
                        <span>更新于 {$item.contentmodifytime}</span>
                    {/if}
                </div>

                {if $item.contentdescribe}
                    <p class="article-summary">{$item.contentdescribe}</p>
                {/if}

                <div class="article-content">{$item.contenttext|nofilter}</div>

                {if $item.contentlink}
                    <a class="article-link" href="{$item.contentlink}" target="_blank" rel="noopener noreferrer">
                        <pe-icon name="file" size="18"></pe-icon>
                        <span>查看关联链接</span>
                        <pe-icon name="arrow-right" size="16"></pe-icon>
                    </a>
                {/if}
            </article>
        </pe-card>

        <a class="article-back" href="{$listUrl}">
            <pe-icon name="arrow-left" size="16"></pe-icon>
            <span>返回{$catName}</span>
        </a>
    {else}
        <div class="empty-tip">内容不存在或尚未发布。</div>
        <a class="article-back" href="index.php/content/phone">返回内容列表</a>
    {/if}
{/block}
<script type="module">
    {block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();
    });
    {/block}
</script>
