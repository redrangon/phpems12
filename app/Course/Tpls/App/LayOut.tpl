<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>{block name="appTitle"}课程中心{/block} - PHPEMS 在线模拟考试系统</title>
    {block name="appMeta"}{/block}
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body>
{include file="../../../Core/Tpls/App/Header"}

{block name="appContent"}{/block}

{include file="../../../Core/Tpls/App/Footer"}
<script type="module">
    import {html,css} from 'lit';
    import {initSiteMenu} from './resources/components/core/pe-site-menu.js';

    const layOutInit = function(){
        // 顶部导航统一由 pe-site-menu.js 提供，当前模块为「课程」
        initSiteMenu('testMenu');
    }

    {block name="appScript"}{/block}
</script>
</body>
</html>
