{extends file="LayOut"}

{block name="appTitle"}{$pageTitle}{/block}
{block name="appMeta"}
    <meta name="description" content="{$metaDescription}" />
    <meta name="keywords" content="{$metaKeywords}" />
    <meta property="og:type" content="website" />
    <meta property="og:title" content="{$pageTitle}" />
    <meta property="og:description" content="{$metaDescription}" />
{/block}
{block name="appContent"}<section class="home-hero">
    <div class="container">
        <span class="home-eyebrow">ONLINE LEARNING &amp; EXAM</span>
        <h1>{$heroTitle}</h1>
        <p class="home-hero-desc">{$heroSubtitle}</p>
        <div class="home-actions">
            <a class="home-btn home-btn-primary" href="index.php/exam/app">进入考场</a>
            <a class="home-btn home-btn-ghost" href="index.php/course/app/index">浏览课程</a>
        </div>
    </div>
</section>

<main class="home-main">
    <div class="container">

        <section class="home-section" aria-labelledby="home-news-title">
            <div class="home-section-head">
                <h2 id="home-news-title">最新资讯</h2>
                <p>实时掌握行业动态与平台最新公告</p>
            </div>

            {if $featured}
                <div class="home-news-layout">
                    <article class="home-feature">
                        <a class="home-feature-media" href="index.php/content/app/content?contentId={$featured.id}" aria-label="{$featured.title}">
                            {if $featured.thumb}
                                <img src="{$featured.thumb}" alt="{$featured.title}" loading="eager" decoding="async" />
                            {else}
                                <div class="home-media-empty">暂无封面</div>
                            {/if}
                        </a>
                        <div class="home-feature-body">
                            <h3><a href="index.php/content/app/content?contentId={$featured.id}">{$featured.title}</a></h3>
                            <p>{if $featured.summary}{$featured.summary}{else}点击查看正文，了解最新动态与平台公告。{/if}</p>
                            <div class="home-feature-meta">
                                {if $featured.date}<time datetime="{$featured.dateIso}">{$featured.date}</time>{/if}
                                {if $featured.view > 0}<span>阅读 {$featured.view}</span>{/if}
                            </div>
                        </div>
                    </article>

                    {if $news}
                        <div class="home-news-list">
                            {foreach $news as $item}
                                <article class="home-news-item">
                                    <a href="index.php/content/app/content?contentId={$featured.id}" title="{$item.title}">{$item.title}</a>
                                    {if $item.date}<time datetime="{$item.dateIso}">{$item.date}</time>{/if}
                                </article>
                            {/foreach}
                        </div>
                    {/if}
                </div>
                <div class="home-section-more">
                    <a href="index.php/content/app/index">查看更多资讯</a>
                </div>
            {else}
                <div class="home-empty">暂无资讯，稍后再来看看。</div>
            {/if}
        </section>

        <section class="home-section" aria-labelledby="home-exam-title">
            <div class="home-section-head">
                <h2 id="home-exam-title">最新考场</h2>
                <p>全真模拟，沉浸式测评，为每一次考核做好准备</p>
            </div>

            {if $exams}
                <div class="home-grid">
                    {foreach $exams as $item}
                        <article class="home-card">
                            <a class="home-card-media" href="index.php/exam/app/basic?basicId={$item.basicid}" aria-label="{$item.basic}">
                                {if $item.basicthumb}
                                    <img src="{$item.basicthumb}" alt="{$item.basic}" loading="lazy" decoding="async" />
                                {else}
                                    <div class="home-media-empty">暂无封面</div>
                                {/if}
                            </a>
                            <div class="home-card-body">
                                <h3><a href="index.php/exam/app/basic?basicId={$item.basicid}">{$item.basic}</a></h3>
                                <p>{if $item.basicdescribe}{$item.basicdescribe}{else}进入考场查看考试说明与试卷安排。{/if}</p>
                                <div class="home-card-meta">{if $item.subject}{$item.subject}{else}未分类{/if} · {$item.questioncount|default:0} 题</div>
                                <div class="home-card-foot">
                                    {if $item.minprice > 0}
                                        <span class="home-price">¥{$item.minprice}</span>
                                    {else}
                                        <span class="home-price free">免费</span>
                                    {/if}
                                    <a class="home-card-link" href="index.php/exam/app/basic?basicId={$item.basicid}">查看考场</a>
                                </div>
                            </div>
                        </article>
                    {/foreach}
                </div>
                <div class="home-section-more">
                    <a href="index.php/exam/app">查看更多考场</a>
                </div>
            {else}
                <div class="home-empty">暂无考场，稍后再来看看。</div>
            {/if}
        </section>

        <section class="home-section" aria-labelledby="home-course-title">
            <div class="home-section-head">
                <h2 id="home-course-title">最新课程</h2>
                <p>精选优质课程，满足不同阶段的学习需求</p>
            </div>

            {if $courses}
                <div class="home-grid">
                    {foreach $courses as $item}
                        <article class="home-card">
                            <a class="home-card-media" href="index.php/course/app/subject?csId={$item.csid}" aria-label="{$item.cstitle}">
                                {if $item.csthumb}
                                    <img src="{$item.csthumb}" alt="{$item.cstitle}" loading="lazy" decoding="async" />
                                {else}
                                    <div class="home-media-empty">暂无封面</div>
                                {/if}
                            </a>
                            <div class="home-card-body">
                                <h3><a href="index.php/course/app/subject?csId={$item.csid}">{$item.cstitle}</a></h3>
                                <p>{if $item.csdescribe}{$item.csdescribe}{else}查看课程目录与学习安排。{/if}</p>
                                <div class="home-card-meta">{$item.lessoncount|default:0} 课时 · {$item.csnumber|default:0} 人在学</div>
                                <div class="home-card-foot">
                                    {if $item.minprice > 0}
                                        <span class="home-price">¥{$item.minprice}</span>
                                    {else}
                                        <span class="home-price free">免费</span>
                                    {/if}
                                    <a class="home-card-link" href="index.php/course/app/subject?csId={$item.csid}">查看课程</a>
                                </div>
                            </div>
                        </article>
                    {/foreach}
                </div>
                <div class="home-section-more">
                    <a href="index.php/course/app/index">查看更多课程</a>
                </div>
            {else}
                <div class="home-empty">暂无课程，稍后再来看看。</div>
            {/if}
        </section>

    </div>
</main>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();
    });
{/block}
</script>