{extends file="LayOut"}

{block name="appTitle"}{$pageTitle|default:"全部考场"}{/block}
{block name="appMeta"}
    {if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}
{/block}

{block name="appContent"}
    {if $rows}
        <pe-card title="{$catName}" class="catalog-card-wrap">
            <div class="catalog-list">
                {foreach $rows as $row}
                    <div class="catalog-card">
                        <a class="catalog-media" href="index.php/exam/phone/basic?basicId={$row.basicid}" aria-label="{$row.basic}">
                            {if $row.basicthumb}
                                <img src="{$row.basicthumb}" alt="{$row.basic}" loading="lazy" />
                            {else}
                                <div class="phone-media-empty"><pe-icon name="edit" size="48"></pe-icon></div>
                            {/if}
                        </a>
                        <div class="catalog-body">
                            <h3><a href="index.php/exam/phone/basic?basicId={$row.basicid}">{$row.basic}</a></h3>
                            {if $row.basicdescribe && $row.basicdescribe != $row.basic}
                                <p class="catalog-desc">{$row.basicdescribe|truncate:60}</p>
                            {/if}
                        </div>
                    </div>
                {/foreach}
            </div>
        </pe-card>

        {if $pages > 1}
            <nav class="pager" aria-label="分页">
                {if $page > 1}
                    <a href="{$listUrl}?catId={$catId}&amp;page={$prevPage}">上一页</a>
                {else}
                    <span class="disabled">上一页</span>
                {/if}
                <span class="pager-info">{$page} / {$pages}</span>
                {if $page < $pages}
                    <a href="{$listUrl}?catId={$catId}&amp;page={$nextPage}">下一页</a>
                {else}
                    <span class="disabled">下一页</span>
                {/if}
            </nav>
        {/if}
    {else}
        <pe-card thin class="empty-card"><div class="empty-tip">该分类下暂时没有考场，去其他分类看看。</div></pe-card>
    {/if}

    <pe-phone-drawer id="categoryDrawer" class="category-drawer" title="考试分类">
        <nav class="category-list" aria-label="考试分类">
            {if $catId == 0}
                <div class="category-item active category-current">
                    <span class="category-name">全部考场</span>
                    <span class="category-count">{$totalAll|default:0}</span>
                </div>
                {foreach $children as $cat}
                    <a class="category-item" href="index.php/exam/phone?catId={$cat.catid}">
                        <span class="category-name">{$cat.catname}</span>
                        <span class="category-count">{$cat.basiccount|default:0}</span>
                    </a>
                {/foreach}
            {else}
                <a class="category-item category-back"
                   href="{if $backCatId > 0}index.php/exam/phone?catId={$backCatId}{else}index.php/exam/phone{/if}">
                    <pe-icon name="arrow-left" size="16"></pe-icon>
                    <span class="category-name">返回上级</span>
                </a>
                <div class="category-item active category-current">
                    <span class="category-name">{$catName}</span>
                    <span class="category-count">{$total}</span>
                </div>
                {foreach $children as $cat}
                    <a class="category-item" href="index.php/exam/phone?catId={$cat.catid}">
                        <span class="category-name">{$cat.catname}</span>
                        <span class="category-count">{$cat.basiccount|default:0}</span>
                    </a>
                {/foreach}
            {/if}
        </nav>
    </pe-phone-drawer>

    <button class="page-fab" id="categoryFab" type="button"
            data-label="考试分类" data-open-icon="category" data-close-icon="close"
            aria-label="打开考试分类" aria-controls="categoryDrawer" aria-expanded="false">
        <pe-icon name="category" size="22"></pe-icon>
    </button>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () { layOutInit(); });
{/block}
</script>