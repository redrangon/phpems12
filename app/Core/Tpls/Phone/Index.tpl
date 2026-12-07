{extends file="LayOut"}

{block name="appTitle"}首页 - PHPEMS 手机版{/block}

{block name="appContent"}
    <section class="home-tab-pane active" data-pane="news">
        <section class="phone-hero">
            <h1>PHPEMS12</h1>
            <p>一站式在线学习与测评</p>
            <div class="phone-hero-actions">
                <button type="button" class="primary" data-home-tab="exam"><pe-icon name="edit" size="18"></pe-icon><span>进入考场</span></button>
                <button type="button" class="ghost" data-home-tab="course"><pe-icon name="grid" size="18"></pe-icon><span>学习课程</span></button>
            </div>
        </section>
        <pe-card thin>
            {if $featured}
                <a class="feature-media" href="index.php/content/phone/content?contentId={$featured.id}" aria-label="{$featured.title}">
                    {if $featured.thumb}
                        <img src="{$featured.thumb}" alt="{$featured.title}" loading="eager" decoding="async" />
                    {else}
                        <div class="phone-media-empty"><pe-icon name="file" size="48"></pe-icon></div>
                    {/if}
                </a>
                <div class="feature-body">
                    <h3><a href="index.php/content/phone/content?contentId={$featured.id}">{$featured.title}</a></h3>
                    <div class="feature-meta">
                        {$featured.summary}
                    </div>
                </div>
            {/if}
        </pe-card>

        <pe-card title="新闻资讯">
            {if $news}
                {foreach $news as $item}
                    <div class="news-row">
                        <a href="index.php/content/phone/content?contentId={$featured.id}" title="{$item.title}">{$item.title}</a>
                        {if $item.date}<time datetime="{$item.dateIso}">{$item.date}</time>{/if}
                    </div>
                {/foreach}
            {/if}
        </pe-card>

        <a class="phone-more news-more" href="index.php/content/phone">
            <span>更多资讯</span><pe-icon name="arrow-right" size="16"></pe-icon>
        </a>
    </section>

    <section class="home-tab-pane" data-pane="exam">
        <pe-card title="最新考场">
            {if $exams}
                {foreach $exams as $item}
                    <div class="feature-card">
                        <a class="feature-media" href="index.php/exam/phone/basic?basicId={$item.basicid}" aria-label="{$item.basic}">
                            {if $item.basicthumb}
                                <img src="{$item.basicthumb}" alt="{$item.title}" loading="eager" decoding="async" />
                            {else}
                                <div class="phone-media-empty"><pe-icon name="file" size="48"></pe-icon></div>
                            {/if}
                        </a>
                        <div class="feature-body">
                            <h3><a href="index.php/exam/phone/basic?basicId={$item.basicid}">{$item.basic}</a></h3>
                            <div class="feature-meta">
                                {$item.basicdescribe}
                            </div>
                        </div>
                    </div>
                {/foreach}
            {else}
                <div class="phone-empty">暂无考场，稍后再来看看。</div>
            {/if}
        </pe-card>
        <a class="phone-more news-more" href="index.php/exam/phone">
            <span>更多考场</span><pe-icon name="arrow-right" size="16"></pe-icon>
        </a>
    </section>

    <section class="home-tab-pane" data-pane="course">
        <pe-card title="最新课程">
            {if $courses}
                {foreach $courses as $item}
                    <div class="feature-card">
                        <a class="feature-media" href="index.php/course/phone/subject?csId={$item.csid}" aria-label="{$item.cstitle}">
                            {if $item.csthumb}
                                <img src="{$item.csthumb}" alt="{$item.cstitle}" loading="eager" decoding="async" />
                            {else}
                                <div class="phone-media-empty"><pe-icon name="file" size="48"></pe-icon></div>
                            {/if}
                        </a>
                        <div class="feature-body">
                            <h3><a href="index.php/course/phone/subject?csId={$item.csid}">{$item.cstitle}</a></h3>
                            <div class="feature-meta">
                                {$item.csdescribe}
                            </div>
                        </div>
                    </div>
                {/foreach}
            {else}
                <div class="phone-empty">暂无课程，稍后再来看看。</div>
            {/if}
        </pe-card>
        <a class="phone-more" href="index.php/course/phone"><span>更多课程</span><pe-icon name="arrow-right" size="16"></pe-icon></a>
    </section>

    <section class="home-tab-pane" data-pane="user">
        <div class="pane-banner user-banner">
            <div class="pane-avatar">
                {if $mine.avatar}
                    <img src="{$mine.avatar}" alt="头像" />
                {else}
                    <pe-icon name="user" size="28"></pe-icon>
                {/if}
            </div>
            <div class="pane-banner-copy">
                <h2>{$mine.displayname}</h2>
                <p class="mine-subtitle">{$mine.subtitle}</p>
            </div>
        </div>
        <div class="mine-stats" style="margin-bottom: 10px">
            <a class="mine-stat" href="index.php/user/phone/course">
                <strong>{$mine.courseCount}</strong><span>在学课程</span>
            </a>
            <a class="mine-stat" href="index.php/user/phone/exam">
                <strong>{$mine.examCount}</strong><span>待考考场</span>
            </a>
            <a class="mine-stat" href="index.php/user/phone/index/cert">
                <strong>{$mine.certCount}</strong><span>我的证书</span>
            </a>
        </div>
        <pe-card thin>
            <a class="mine-link" href="index.php/user/phone/index">
                <span class="mine-icon"><pe-icon name="user" size="20"></pe-icon></span><span class="mine-label">用户中心</span><em><pe-icon name="arrow-right" size="16"></pe-icon></em>
            </a>
            <a class="mine-link" href="index.php/user/phone/course">
                <span class="mine-icon"><pe-icon name="grid" size="20"></pe-icon></span><span class="mine-label">我的课程</span><em><pe-icon name="arrow-right" size="16"></pe-icon></em>
            </a>
            <a class="mine-link" href="index.php/user/phone/exam">
                <span class="mine-icon"><pe-icon name="edit" size="20"></pe-icon></span><span class="mine-label">我的考场</span><em><pe-icon name="arrow-right" size="16"></pe-icon></em>
            </a>
            <a class="mine-link" href="index.php/user/phone/index/cert">
                <span class="mine-icon"><pe-icon name="star" size="20"></pe-icon></span><span class="mine-label">我的证书</span><em><pe-icon name="arrow-right" size="16"></pe-icon></em>
            </a>
            <a class="mine-link" href="index.php/user/phone/index/modify">
                <span class="mine-icon"><pe-icon name="settings" size="20"></pe-icon></span><span class="mine-label">信息修改</span><em><pe-icon name="arrow-right" size="16"></pe-icon></em>
            </a>
        </pe-card>
        {if $mine.avatar}
            <a class="phone-more" href="index.php/user/phone/login" id="logoutLink"><span>安全退出</span></a>
        {else}
            <a class="phone-more" href="index.php/user/phone/login"><span>立刻登录</span></a>
        {/if}
    </section>
{/block}
<script type="module">
{block name="appScript"}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();

        const logoutLink = document.getElementById('logoutLink');
        if (logoutLink) {
            logoutLink.addEventListener('click', async function (event) {
                event.preventDefault();
                try {
                    await Phone.request('index.php/user/app/login/logout');
                    window.location.href = 'index.php/user/phone/login';
                } catch (error) {
                    Phone.fail(error);
                }
            });
        }

        (function () {
        customElements.whenDefined('pe-phone-tabbar').then(function () {
            const tabbar = document.getElementById('phoneTabbar');
            if (!tabbar) return;
            const main = document.querySelector('.phone-main');
            const panes = Array.from(document.querySelectorAll('.home-tab-pane'));
            const keys = panes.map(function (pane) { return pane.dataset.pane; });

            function setTab(key, updateUrl) {
                if (keys.indexOf(key) < 0) key = 'news';
                panes.forEach(function (pane) {
                    pane.classList.toggle('active', pane.dataset.pane === key);
                });
                if (main) main.dataset.tab = key;
                tabbar.activeIndex = key;
                if (updateUrl) {
                    const url = new URL(window.location.href);
                    url.searchParams.set('tab', key);
                    url.hash = '';
                    history.replaceState(null, '', url.pathname + url.search);
                }
            }

            const initial = new URLSearchParams(window.location.search).get('tab') || 'news';
            setTab(keys.indexOf(initial) >= 0 ? initial : 'news', false);

            tabbar.addEventListener('pe-select', function (event) {
                setTab(event.detail.index, true);
            });

            document.querySelectorAll('[data-home-tab]').forEach(function (button) {
                button.addEventListener('click', function () {
                    setTab(button.dataset.homeTab, true);
                });
            });
        });
        })();
    });

{/block}
</script>

