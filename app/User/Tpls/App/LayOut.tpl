<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>{block name="appTitle"}个人中心{/block} - PHPEMS 在线模拟考试系统</title>
    {block name="appMeta"}{/block}
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body>
{include file="../../../Core/Tpls/App/Header"}

<div class="page-main">
    <div class="user-layout">
        {include file="Menu"}
        <main class="user-content">
            {block name="appContent"}{/block}
        </main>
    </div>
</div>

{include file="../../../Core/Tpls/App/Footer"}
<script type="module">
    import {html, css} from 'lit';
    import request from './resources/components/core/pe-request.js';
    import {initSiteMenu} from './resources/components/core/pe-site-menu.js';

    const layOutInit = function () {
        // 顶部导航统一由 pe-site-menu.js 提供，当前模块为「个人」
        initSiteMenu('testMenu');
    };

    {block name="appScript"}{/block}
</script>
</body>
</html>
