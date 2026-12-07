<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />
    <link rel="icon" href="resources/styles/phpems/logo.png" type="image/png" />
    <title>{block name="appTitle"}用户中心{/block} - PHPEMS 手机版</title>
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body>
<div class="phone-shell">
    <pe-phone-header title="我的" back-href="index.php/user/phone"></pe-phone-header>
    <main class="phone-main">
        <div class="user-content">
            {block name="appContent"}{/block}
        </div>
    </main>
</div>
<script type="module">
    import {html, nothing} from 'lit';
    import request from './resources/components/core/pe-request.js';

    // 登录态失效统一回手机端登录页，避免 pe-request 默认跳到电脑端登录页
    request.useResponseInterceptor(async function (result) {
        if (!result || typeof result !== 'object') return result;
        if (result.code !== undefined && result.code !== 200 && !result.message) {
            result.message = result.msg || result.error || '';
        }
        if ([401, 301, 302].includes(Number(result.code))) {
            const baseHref = document.querySelector('base')?.href || (window.location.origin + '/');
            const loginUrl = new URL('index.php/user/phone/login', baseHref);
            const current = window.location.pathname + window.location.search;
            if (!/\/user\/phone\/login(\/|$)/i.test(current)) {
                loginUrl.searchParams.set('redirect', current);
            }
            window.location.href = loginUrl.href;
            throw new Error('请先登录');
        }
        return result;
    });

    const layOutInit = function () {
    };
    {block name="appScript"}{/block}
</script>
</body>
</html>
