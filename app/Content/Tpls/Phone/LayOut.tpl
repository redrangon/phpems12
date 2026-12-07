<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />
    <link rel="icon" href="resources/styles/phpems/logo.png" type="image/png" />
    <title>{block name="appTitle"}内容资讯{/block} - PHPEMS 手机版</title>
    {block name="appMeta"}{/block}
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body>
<div class="phone-shell">
    <pe-phone-header title="内容" back-href="index.php/content/phone"></pe-phone-header>
    <main class="phone-main">
        {block name="appContent"}{/block}
    </main>
</div>
<script type="module">

    const layOutInit = function () {

        const categoryDrawer = document.getElementById('categoryDrawer');
        const categoryFab = document.getElementById('categoryFab');
        if (categoryDrawer && categoryFab) {
            categoryDrawer.showClose = false;
            const categoryIcon = categoryFab.querySelector('pe-icon');
            const syncCategoryFab = function (open) {
                categoryFab.classList.toggle('is-open', open);
                categoryFab.setAttribute('aria-expanded', open ? 'true' : 'false');
                categoryFab.setAttribute('aria-label', open ? '关闭内容分类' : '打开内容分类');
                if (categoryIcon) {
                    categoryIcon.setAttribute('name', open ? 'close' : 'category');
                }
            };

            categoryFab.addEventListener('click', function () {
                const open = !categoryDrawer.open;
                if ('open' in categoryDrawer) {
                    categoryDrawer.open = open;
                } else {
                    categoryDrawer.toggleAttribute('open', open);
                }
                syncCategoryFab(open);
            });
            categoryDrawer.addEventListener('pe-open', function () {
                syncCategoryFab(true);
            });
            categoryDrawer.addEventListener('pe-close', function () {
                syncCategoryFab(false);
            });
        }
    };

    {block name="appScript"}{/block}
</script>
</body>
</html>
