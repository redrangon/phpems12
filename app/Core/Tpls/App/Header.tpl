<header class="header">
    <div class="container">
        <div class="logo">PHPEMS12</div>
        <nav class="nav">
            <pe-menu-horizontal id="testMenu"></pe-menu-horizontal>
        </nav>
        {if $user}
        <div class="header-user">
            <a class="header-user-link" href="index.php/user/app" title="进入个人中心">
                {if $user.userphoto}
                <img class="header-user-avatar" src="{$user.userphoto}" alt="{$user.username}" />
                {else}
                <span class="header-user-avatar header-user-avatar-empty"><pe-icon name="user" size="18" color="#ffffff"></pe-icon></span>
                {/if}
                <span class="header-user-name">{$user.username}</span>
            </a>
            <pe-button id="headerLogout" class="header-user-logout">退出</pe-button>
        </div>
        {else}
        <div class="header-user">
            <a class="header-user-login" href="index.php/user/app/login">
                <pe-button class="header-user-login-button">登录</pe-button>
            </a>
        </div>
        {/if}
    </div>
</header>
<script type="module">
    Pe.dom.ready(function () {
        const logoutButton = document.getElementById('headerLogout');
        if (!logoutButton) return;
        logoutButton.addEventListener('pe-click', function () {
            Pe.request.post('index.php/user/app/login/logout', {})
                .catch(function () {})
                .finally(function () {
                    window.location.href = 'index.php/core/app';
                });
        });
    });
</script>
