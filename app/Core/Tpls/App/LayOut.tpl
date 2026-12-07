<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>{block name="appTitle"}PHPEMS 在线学习与考试{/block}</title>
    {block name="appMeta"}{/block}
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body>
{include file="Header"}

{block name="appContent"}{/block}

{include file="Footer"}
<script type="module">
    import {html, css} from 'lit';
    import {initSiteMenu} from './resources/components/core/pe-site-menu.js';

    const layOutInit = function () {
        initSiteMenu('testMenu');
    };

    {block name="appScript"}{/block}
</script>
</body>
</html>
