{extends file="LayOut"}

{block name="appTitle"}{$pageTitle|default:"内容资讯"}{/block}
{block name="appMeta"}
    {if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}
{/block}

{block name="appContent"}
    <pe-card class="content-list-card" title="{$catName}">
        {if $rows}
            {foreach $rows as $row}
                <div class="news-row">
                    <a href="{if $row.contentlink}{$row.contentlink}{else}index.php/content/phone/content?contentId={$row.contentid}{/if}"
                       {if $row.contentlink}target="_blank" rel="noopener noreferrer"{/if}>
                        {$row.contenttitle}
                    </a>
                    {if $row.contentinputtime}
                        <time datetime="{$row.contentinputtime}">{$row.contentinputtime}</time>
                    {/if}
                </div>
            {/foreach}
        {else}
            <div class="content-empty">该分类下暂时没有内容，去其他分类看看。</div>
        {/if}
    </pe-card>

    {if $pages > 1}
        <nav class="pager" aria-label="分页">
            {if $page > 1}
                <a href="{$listUrl}?catId={$catId}&amp;page={$prevPage}">上一页</a>
            {else}
                <span class="disabled">上一页</span>
            {/if}
            <span class="pager-info">{$page} / {$pages} 页 · 共 {$total} 条</span>
            {if $page < $pages}
                <a href="{$listUrl}?catId={$catId}&amp;page={$nextPage}">下一页</a>
            {else}
                <span class="disabled">下一页</span>
            {/if}
        </nav>
    {/if}

    <pe-phone-drawer id="categoryDrawer" class="category-drawer" title="内容分类">
        <nav class="category-list" aria-label="内容分类">
            {if $catId == 0}
                <div class="category-item active category-current">
                    <span class="category-name">全部内容</span>
                    <span class="category-count">{$totalAll|default:0}</span>
                </div>
                {foreach $children as $cat}
                    <a class="category-item" href="index.php/content/phone?catId={$cat.catid}">
                        <span class="category-name">{$cat.catname}</span>
                        <span class="category-count">{$cat.contentcount|default:0}</span>
                    </a>
                {/foreach}
            {else}
                <a class="category-item category-back"
                   href="{if $backCatId > 0}index.php/content/phone?catId={$backCatId}{else}index.php/content/phone{/if}">
                    <pe-icon name="arrow-left" size="16"></pe-icon>
                    <span class="category-name">返回上级</span>
                </a>
                <div class="category-item active category-current">
                    <span class="category-name">{$catName}</span>
                    <span class="category-count">{$total}</span>
                </div>
                {foreach $children as $cat}
                    <a class="category-item" href="index.php/content/phone?catId={$cat.catid}">
                        <span class="category-name">{$cat.catname}</span>
                        <span class="category-count">{$cat.contentcount|default:0}</span>
                    </a>
                {/foreach}
            {/if}
        </nav>
    </pe-phone-drawer>

    <button class="category-fab" id="categoryFab" type="button"
            aria-label="打开内容分类" aria-controls="categoryDrawer" aria-expanded="false">
        <pe-icon name="category" size="22"></pe-icon>
    </button>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();
    });
{/block}
</script>