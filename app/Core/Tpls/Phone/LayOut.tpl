<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />
    <link rel="icon" href="resources/styles/phpems/logo.png" type="image/png" />
    <title>{block name="appTitle"}PHPEMS 在线学习与考试{/block}</title>
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body>
<div class="phone-shell">
    <main class="phone-main home">
        {block name="appContent"}{/block}
    </main>
    {if !$errorId}
    <pe-phone-tabbar id="phoneTabbar"></pe-phone-tabbar>
    {/if}
</div>
<script type="module">
    const layOutInit = function () {
        const tabbar = document.getElementById('phoneTabbar');
        if (!tabbar) return;
        tabbar.items = [
            {index: 'news', label: '新闻', icon: 'file'},
            {index: 'exam', label: '考试', icon: 'edit'},
            {index: 'course', label: '课程', icon: 'grid'},
            {index: 'user', label: '我的', icon: 'user'},
        ];
        tabbar.activeIndex = 'news';
        tabbar.addEventListener('pe-select', function (event) {
            tabbar.activeIndex = event.detail.index;
        });
    };
    {block name="appScript"}{/block}
</script>

</body>
</html>

