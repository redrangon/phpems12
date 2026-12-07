{extends file="LayOut"}

{block name="appTitle"}{$pageTitle}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            <aside class="sidebar">
                <div class="sidebar-header">考场分类</div>
                <ul class="category-list">
                    {if $catId == 0}
                        <li class="category-item active"><a href="index.php/exam/app"><span>全部考场</span><span class="category-count">{$totalAll}</span></a></li>
                    {/if}
                    {foreach $children as $cat}
                        <li class="category-item{if $cat.catid == $catId} active{/if}">
                            <a href="index.php/exam/app?catId={$cat.catid}">
                                <span>{$cat.catname}</span>
                                <span class="category-count">{$cat.basiccount|default:0}</span>
                            </a>
                        </li>
                    {/foreach}
                    {if $catId > 0}
                        <li class="category-item">
                            <a href="index.php/exam/app{if $backCatId > 0}?catId={$backCatId}{/if}">返回上级</a>
                        </li>
                    {/if}
                </ul>
            </aside>

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}"></pe-breadcrumb>
                </pe-card>
                <pe-card title="{$catName}">
                    <div class="exam-section">
                        <pe-dynamic id="exam-list" class="exam-grid">
                            {if $total > 0}
                                {* 首屏服务端直出，翻页时由脚本移除后改走异步渲染 *}
                                <div class="exam-ssr seocontent">
                                    {foreach $rows as $r}
                                        <div class="card-item">
                                            <div class="card-img-wrapper">
                                                {if $r.basicthumb}<img class="card-img" src="{$r.basicthumb}" alt="{$r.basic}" loading="lazy" />{else}<div class="exam-thumb-empty"><pe-icon name="edit" size="30" color="#9ca3af"></pe-icon></div>{/if}
                                                {if $r.minprice === 0}<span class="card-badge badge-free">免费</span>{/if}
                                            </div>
                                            <div class="card-body">
                                                <h3><a href="index.php/exam/app/basic?basicId={$r.basicid}">{$r.basic}</a></h3>
                                                <div class="card-meta">
                                                    <span>{$r.questioncount|default:0} 题</span>
                                                    <span>{if $r.subject}{$r.subject}{else}未分类{/if}</span>
                                                </div>
                                                <div class="card-footer">
                                                    {if $r.minprice > 0}<span class="card-price">¥{$r.minprice}</span>{else}<span class="card-price">免费</span>{/if}
                                                    <a href="index.php/exam/app/basic?basicId={$r.basicid}" class="card-btn">立即参加</a>
                                                </div>
                                            </div>
                                        </div>
                                    {/foreach}
                                </div>
                            {else}
                                <div class="state-tip">该分类下暂无考场</div>
                            {/if}
                        </pe-dynamic>
                        <pe-pagination id="examPager" style="margin-top: 10px;"></pe-pagination>
                    </div>
                </pe-card>
            </main>
        </div>
    </div>
{/block}
<script>
{block name="appScript"}
    import DynamicPager from './resources/components/model/dynamicpager.js';

    Pe.dom.ready(async function() {
        layOutInit();

        const examDynamic = document.getElementById('exam-list');
        const examPager = document.getElementById('examPager');
        const pageCrumb = document.getElementById('pageCrumb');

        const detailUrl = (basicId) => 'index.php/exam/app/basic?basicId=' + encodeURIComponent(basicId);
        const isFree = (minprice) => minprice === null || minprice === undefined || minprice === 0;

        const examRender = (data) => {
            const rows = data ?? [];
            if (!rows.length) {
                return html``;
            }
            return html`
                ${rows.map((item) => html`
                <div class="card-item">
                    <div class="card-img-wrapper">
                        ${item.basicthumb
                            ? html`<img class="card-img" src="${item.basicthumb}" alt="${item.basic}" loading="lazy"/>`
                            : html`<div class="exam-thumb-empty"><pe-icon name="edit" size="30" color="#9ca3af"></pe-icon></div>`}
                        ${isFree(item.minprice) ? html`<span class="card-badge badge-free">免费</span>` : html``}
                    </div>
                    <div class="card-body">
                        <h3><a href="${detailUrl(item.basicid)}">${item.basic}</a></h3>
                        <div class="card-meta">
                            <span>${Number(item.questioncount || 0)} 题</span>
                            <span>${item.subject || '未分类'}</span>
                        </div>
                        <div class="card-footer">
                            ${isFree(item.minprice)
                                ? html`<span class="card-price">免费</span>`
                                : html`<span class="card-price">¥${Number(item.minprice) || 0}</span>`}
                            <a href="${detailUrl(item.basicid)}" class="card-btn">立即参加</a>
                        </div>
                    </div>
                </div>
                `)}
            `;
        };

        const $dynamicPager = new DynamicPager(examDynamic, examPager, {
            dataList: 'index.php/exam/app/index/data'
        }, examRender);

        await Pe.utils.withMessage(async () => {
            const catId = Number(pageCrumb.dataset.catid) || 0;
            $dynamicPager.setSearch({
                catId,
                limit: 10
            });
            await $dynamicPager.getDataList();
            // 异步数据接管后移除首屏直出内容，避免卡片重复
            const ssr = examDynamic.querySelector('.exam-ssr');
            if (ssr) ssr.remove();
            const breadCrumb = await $dynamicPager.fetch('index.php/exam/app/category/bread', {
                catId
            });
            pageCrumb.items = [
                {
                    label: "首页", "href": "index.php"
                },
                {
                    label: "考试", "href": "index.php/exam/app"
                },
                ...(breadCrumb ?? []).map(item => {
                    return {
                        label: item.title,
                        href: 'index.php/exam/app?catId=' + item.id
                    };
                })
            ];
        });
    });
{/block}
</script>
