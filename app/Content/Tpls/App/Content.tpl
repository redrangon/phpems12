{extends file="LayOut"}
{block name="appTitle"}{$pageTitle|default:"内容详情"}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{if $metaKeywords}<meta name="keywords" content="{$metaKeywords}" />{/if}{/block}
{block name="appContent"}
<div class="page-main">
    <div class="content-layout">
        <aside class="sidebar">
            <div class="sidebar-header">内容分类</div>
            <ul class="category-list">
                <li class="category-item"><a href="index.php/content/app"><span>全部内容</span><span class="category-count">{$totalAll}</span></a></li>
                {foreach $children as $cat}
                <li class="category-item{if $chain.0.catid == $cat.catid} active{/if}"><a href="index.php/content/app?catId={$cat.catid}"><span>{$cat.catname}</span><span class="category-count">{$cat.contentcount|default:0}</span></a></li>
                {/foreach}
            </ul>
        </aside>

        <main>
            <pe-card thin style="margin: 10px auto;">
                <pe-breadcrumb items='' id="contentBread" data-catid="{$item.contentcatid}"></pe-breadcrumb>
            </pe-card>

            {if $item}

            <div class="article-container">
                <pe-card thin>
                    <div class="article-header">
                        <h1 class="article-title">{$item.contenttitle}</h1>
                        <div class="article-meta">
                            <span class="article-meta-item">📅 {$item.contentinputtime}</span>
                            <span class="article-meta-item">👁️ {$item.contentview|default:0} 阅读</span>
                            {if $item.contentmodifytime}<span class="article-meta-item">🕐 更新于 {$item.contentmodifytime}</span>{/if}
                            {if $item.contentusername}<span class="article-meta-item">✍️ {$item.contentusername}</span>{/if}
                        </div>
                    </div>
                    {if $item.contentdescribe}<div class="article-summary">{$item.contentdescribe}</div>{/if}
                    {if $item.contentlink}
                    <div class="article-link-box">本文关联外部链接：<a href="{$item.contentlink}" target="_blank" rel="noopener noreferrer">{$item.contentlink}</a></div>
                    {/if}
                    <div class="article-content">{$item.contenttext|nofilter}</div>
                </pe-card>
            </div>
            {else}
            <div class="empty-tip">内容不存在或未发布</div>
            {/if}
        </main>
    </div>
</div>
{/block}
<script type="module">
{block name="appScript"}
import request from "./resources/components/core/pe-request.js";
Pe.dom.ready(async function() {
    layOutInit();
    await Pe.utils.withMessage(async () => {
        const contentBread = document.getElementById('contentBread');
        const breadCrumb = await request.post('index.php/content/app/index/bread',{
            catId:contentBread.dataset.catid??0
        });
        contentBread.items = [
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