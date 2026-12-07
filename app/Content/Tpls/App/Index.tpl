{extends file="LayOut"}

{block name="appTitle"}{$pageTitle|default:"内容列表"}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="content-layout">
            <aside class="sidebar">
                <div class="sidebar-header">内容分类</div>
                <ul class="category-list">
                    {if $catId == 0}
                        <li class="category-item active"><a href="index.php/content/app"><span>全部内容</span><span class="category-count">{$totalAll}</span></a></li>
                        {foreach $children as $cat}
                            <li class="category-item">
                                <a href="index.php/content/app?catId={$cat.catid}">
                                    <span>{$cat.catname}</span>
                                    <span class="category-count">{$cat.contentcount|default:0}</span>
                                </a>
                            </li>
                        {/foreach}
                    {else}
                        {foreach $children as $cat}
                            <li class="category-item">
                                <a href="index.php/content/app?catId={$cat.catid}">
                                    <span>{$cat.catname}</span>
                                    <span class="category-count">{$cat.contentcount}</span>
                                </a>
                            </li>
                        {/foreach}
                        <li class="category-item">
                            <a href="index.php/content/app{if $backCatId > 0}?catId={$backCatId}{/if}">返回上级</a>
                        </li>
                    {/if}
                </ul>
            </aside>

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb items='' id="categoryBread" data-catid="{$catId}"></pe-breadcrumb>
                </pe-card>
                <pe-card title="{$catName}">
                    <div class="news-section">
                        <pe-dynamic id="news-text-list" class="news-text-list">
                            <div class="seocontent">
                                {foreach $rows as $r}
                                    <a class="news-text-item" href="{if $r.contentlink}{$r.contentlink}{else}index.php/content/app/content?contentId={$r.contentid}{/if}">
                                        <div class="news-text-left">
                                            <span class="news-text-title">{$r.contenttitle}</span>
                                        </div>
                                        <span class="news-text-meta">{$r.contentinputtime}</span>
                                    </a>
                                {/foreach}
                            </div>
                        </pe-dynamic>
                        <pe-pagination id="news-text-pagination" style="margin-top: 10px;"></pe-pagination>
                    </div>
                </pe-card>
            </main>
        </div>
    </div>
{/block}
<script type="module">
    {block name="appScript"}
    import DynamicPager from './resources/components/model/dynamicpager.js';

    Pe.dom.ready(async function() {
        layOutInit();
        const categoryDynamic = document.getElementById('news-text-list');
        const categoryPager = document.getElementById('news-text-pagination');
        const categoryBread = document.getElementById('categoryBread');
        const newsRender =  (data) => {
            return html`
                ${(data??[]).map((item, index) => html`
                <a class="news-text-item" href="${item.contentlink || 'index.php/content/app/content?contentId=' + item.contentid}">
                <div class="news-text-left">
                <span class="news-text-title">${item.contenttitle}</span>
                </div>
                <span class="news-text-meta">${item.contentinputtime}</span>
                </a>
                `)}
            `;
        }
        const $dynamicPager = new DynamicPager(categoryDynamic,categoryPager,{
            data:'index.php/content/app/content/item',
            dataList:'index.php/content/app/content/data'
        },newsRender);
        await Pe.utils.withMessage(async () => {
            const catId = categoryBread.dataset.catid??0;
            $dynamicPager.setSearch({
                catId
            });
            await $dynamicPager.getDataList();
            const breadCrumb = await $dynamicPager.fetch('index.php/content/app/index/bread',{
                catId
            });
            categoryBread.items = [
                {
                    label: "首页", "href": "index.php"
                },
                {
                    label: "内容模块", "href": "index.php/content/app"
                },
                ...(breadCrumb??[]).map(item => {
                    return {
                        label: item.title,
                        href: 'index.php/content/app?catId=' + item.id
                    };
                })
            ];
        });
    });

    {/block}
</script>