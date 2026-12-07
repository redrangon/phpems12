<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
    <title>{block name="appTitle"}用户登录{/block}</title>
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>

<body>

<!-- 头部导航 -->
<header class="header">
    <div class="container">
        <div class="logo">PHPEMS12</div>
        <nav class="nav">
            <pe-menu-horizontal id="testMenu" active-index="5"></pe-menu-horizontal>
        </nav>
    </div>
</header>

<!-- 中间主区域 -->
<main class="main">
    {block name="appContent"}{/block}
</main>

<!-- 页脚 -->
{include file="../../../Core/Tpls/App/Footer"}
<script type="module">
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