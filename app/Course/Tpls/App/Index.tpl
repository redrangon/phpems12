{extends file="LayOut"}

{block name="appTitle"}{$pageTitle}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="course-layout">
            <aside class="sidebar">
                <div class="sidebar-header">课程分类</div>
                <ul class="category-list">
                    {if $catId == 0}
                        <li class="category-item active"><a href="index.php/course/app/index"><span>全部课程</span><span class="category-count">{$totalAll}</span></a></li>
                    {/if}
                    {foreach $children as $cat}
                        <li class="category-item{if $cat.catid == $catId} active{/if}">
                            <a href="index.php/course/app/index?catId={$cat.catid}">
                                <span>{$cat.catname}</span>
                                <span class="category-count">{$cat.subjectcount|default:0}</span>
                            </a>
                        </li>
                    {/foreach}
                    {if $catId > 0}
                        <li class="category-item">
                            <a href="index.php/course/app/index{if $backCatId > 0}?catId={$backCatId}{/if}">返回上级</a>
                        </li>
                    {/if}
                </ul>
            </aside>

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}"></pe-breadcrumb>
                </pe-card>
                <pe-card title="{$catName}">
                    <div class="course-section">
                        <pe-dynamic id="course-list" class="course-grid">
                            {if $total > 0}
                                {* 首屏服务端直出，翻页时由脚本移除后改走异步渲染 *}
                                <div class="course-ssr seocontent">
                                    {foreach $rows as $r}
                                        <div class="card-item">
                                            <div class="card-img-wrapper">
                                                {if $r.csthumb}<img class="card-img" src="{$r.csthumb}" alt="{$r.cstitle}" loading="lazy" />{else}<div class="course-thumb-empty"><pe-icon name="video" size="30" color="#9ca3af"></pe-icon></div>{/if}
                                                {if $r.minprice === 0}<span class="card-badge badge-free">免费</span>{/if}
                                            </div>
                                            <div class="card-body">
                                                <h3><a href="index.php/course/app/subject?csId={$r.csid}">{$r.cstitle}</a></h3>
                                                <div class="card-meta">
                                                    <span>{$r.lessoncount|default:0} 课时</span>
                                                    <span>{$r.csnumber|default:0} 人在学</span>
                                                </div>
                                                <div class="card-footer">
                                                    {if $r.minprice === 0}<span class="card-price">免费</span>{else}<span class="card-price">¥{$r.minprice}</span>{/if}
                                                    <a href="index.php/course/app/subject?csId={$r.csid}" class="card-btn">查看详情</a>
                                                </div>
                                            </div>
                                        </div>
                                    {/foreach}
                                </div>
                            {/if}
                        </pe-dynamic>
                        <pe-pagination id="coursePager" style="margin-top: 10px;"></pe-pagination>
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

        const courseDynamic = document.getElementById('course-list');
        const coursePager = document.getElementById('coursePager');
        const pageCrumb = document.getElementById('pageCrumb');

        const detailUrl = (csId) => 'index.php/course/app/subject?csId=' + encodeURIComponent(csId);
        const isFree = (minprice) => minprice === null || minprice === undefined || minprice === 0;

        const courseRender = (data) => {
            const rows = data ?? [];
            if (!rows.length) {
                return html``;
            }
            return html`
                ${rows.map((item) => html`
                <div class="card-item">
                    <div class="card-img-wrapper">
                        ${item.csthumb
                            ? html`<img class="card-img" src="${item.csthumb}" alt="${item.cstitle}" loading="lazy"/>`
                            : html`<div class="course-thumb-empty"><pe-icon name="video" size="30" color="#9ca3af"></pe-icon></div>`}
                        ${isFree(item.minprice) ? html`<span class="card-badge badge-free">免费</span>` : html``}
                    </div>
                    <div class="card-body">
                        <h3><a href="${detailUrl(item.csid)}">${item.cstitle}</a></h3>
                        <div class="card-meta">
                            <span>${Number(item.lessoncount || 0)} 课时</span>
                            <span>${Number(item.csnumber || 0)} 人在学</span>
                        </div>
                        <div class="card-footer">
                            ${isFree(item.minprice)
                                ? html`<span class="card-price">免费</span>`
                                : html`<span class="card-price">¥${Number(item.minprice)??0}</span>`}
                            <a href="${detailUrl(item.csid)}" class="card-btn">查看详情</a>
                        </div>
                    </div>
                </div>
                `)}
            `;
        };

        const $dynamicPager = new DynamicPager(courseDynamic, coursePager, {
            dataList: 'index.php/course/app/subject/data'
        }, courseRender);

        await Pe.utils.withMessage(async () => {
            const catId = Number(pageCrumb.dataset.catid) || 0;
            $dynamicPager.setSearch({
                catId
            });
            await $dynamicPager.getDataList();
            const breadCrumb = await $dynamicPager.fetch('index.php/course/app/category/bread',{
                catId
            });
            pageCrumb.items = [
                {
                    label: "首页", "href": "index.php"
                },
                {
                    label: "课程", "href": "index.php/course/app"
                },
                ...(breadCrumb??[]).map(item => {
                    return {
                        label: item.title,
                        href: 'index.php/course/app?catId=' + item.id
                    };
                })
            ];
        });
    });
{/block}
</script>