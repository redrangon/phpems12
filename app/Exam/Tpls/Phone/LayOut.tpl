<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />
    <link rel="icon" href="resources/styles/phpems/logo.png" type="image/png" />
    <title>{block name="appTitle"}考试{/block} - PHPEMS 手机版</title>
    {block name="appMeta"}{/block}
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body class="phone-body {block name="bodyClass"}{/block}">
<div class="phone-shell">
    <pe-phone-header title="考试" back-href="index.php/exam/phone"></pe-phone-header>
    <main class="phone-main">
        {block name="appContent"}{/block}
    </main>
</div>

<script type="module">
    const layOutInit = function () {
        document.querySelectorAll('.page-fab').forEach(function (fab) {
            const drawer = document.getElementById(fab.getAttribute('aria-controls'));
            if (!drawer) return;

            if ('showClose' in drawer) {
                drawer.showClose = false;
            }

            const icon = fab.querySelector('pe-icon');
            const label = fab.dataset.label || '';
            const openIcon = fab.dataset.openIcon || 'category';
            const closeIcon = fab.dataset.closeIcon || 'close';
            const syncFab = function (open) {
                fab.classList.toggle('is-open', open);
                fab.setAttribute('aria-expanded', open ? 'true' : 'false');
                fab.setAttribute('aria-label', (open ? '关闭' : '打开') + label);
                if (icon) {
                    icon.setAttribute('name', open ? closeIcon : openIcon);
                }
            };

            fab.addEventListener('click', function () {
                const open = !drawer.open;
                if ('open' in drawer) {
                    drawer.open = open;
                } else {
                    drawer.toggleAttribute('open', open);
                }
                syncFab(open);
            });
            drawer.addEventListener('pe-open', function () {
                syncFab(true);
            });
            drawer.addEventListener('pe-close', function () {
                syncFab(false);
            });
        });
    };

    {block name="appScript"}{/block}
</script>

</body>
</html>
