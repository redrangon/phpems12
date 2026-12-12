<!DOCTYPE html>
<html lang="zh-CN" class="pe-booting">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Pe Components Integration Test</title>
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body>
<!-- 布局结构测试 -->
<pe-layout>
    <!-- 侧边栏菜单 -->
    <pe-aside style="width: 220px;">
        <div style="height: 60px; line-height: 60px; color: #fff; text-align: center; font-weight: bold; font-size: 18px;">
            <img src="./resources/styles/phpems/logo.png" style="width: 72%;display: inline-block;vertical-align: middle;"/>
        </div>
        <pe-menu id="testMenu" active-index="1-1"></pe-menu>
    </pe-aside>
    <!-- 主体区域 -->
    <pe-layout style="flex-direction: column; min-width: 0;">
        <pe-header style="height: 62px; display: flex; align-items: center; padding: 0 20px; justify-content: space-between;background:var(--pe-menu-bg, #02756e);">
            <pe-menu-horizontal id="testMenu2" active-index="4"></pe-menu-horizontal>
            <pe-dropdown id="userDropdown" trigger="click" placement="bottom-end">
                <div slot="trigger" class="pe-user-box">
                    <span class="pe-user-avatar" id="userAvatar"><pe-icon name="user" size="18" color="#ffffff"></pe-icon></span>
                    <span class="pe-user-name" id="userName">管理员</span>
                    <pe-icon name="arrow-down" size="12" color="#ffffff"></pe-icon>
                </div>
                <pe-dropdown-item value="home">返回首页</pe-dropdown-item>
                <pe-dropdown-item value="center">用户中心</pe-dropdown-item>
                <div class="pe-user-sep"></div>
                <pe-dropdown-item value="logout" danger>退出登录</pe-dropdown-item>
            </pe-dropdown>
        </pe-header>
        <pe-main>
            {block name="masterContent"}{/block}
        </pe-main>
        <pe-footer style="padding: 0 20px;text-align:center;font-size: 12px;line-height: 1.5;color:#304156;">
            <p>新乡市落笔千言网络技术有限公司<br />CopyRight@2026</p>
        </pe-footer>
    </pe-layout>
</pe-layout>
<script type="module">
    import {html,css} from 'lit';
    import peRequest from './resources/components/core/pe-request.js';
    const layOutInit = function(module){
        const menuData = [
            { index: '1', label: '首页', icon: 'home',href:'index.php/core/master' },
            {
                index: '2', label: '内容', icon: 'file',href:'index.php/content/master'
            },
            { index: '3', label: '课程', icon: 'folder',href:'index.php/course/master' },
            { index: '4', label: '考试', icon: 'edit',href:'index.php/exam/master' },
            { index: '5', label: '用户', icon: 'user',href:'index.php/user/master' },
            { index: '6', label: '证书', icon: 'bookmark-filled',href:'index.php/cert/master' },
            { index: '7', label: '交易', icon: 'cart',href:'index.php/trade/master' },
            { index: '8', label: '任务', icon: 'star',href:'index.php/task/master' },
            { index: '9', label: '人员', icon: 'users',href:'index.php/member/master' },
            { index: '10', label: '插件', icon: 'plus',href:'index.php/plugin/master' },
        ];

        const menuData2 = [
            {
                index: 'home',
                label: '模块首页',
                icon: 'home',
                href:'index.php/exam/master'
            },
            {
                index: 'design',
                label: '考试设计',
                icon: 'cloud',
                children:[
                    {
                        index: 'basic',
                        label: '考场管理',
                        icon: 'home',
                        href:'index.php/exam/master/basic'
                    },
                    {
                        index: 'category',
                        label: '分类管理',
                        icon: 'category',
                        href:'index.php/exam/master/category'
                    },
                    {
                        index: 'subject',
                        label: '科目管理',
                        icon: 'label',
                        href:'index.php/exam/master/subject'
                    },
                    {
                        index: 'questype',
                        label: '题型管理',
                        icon: 'bookmark-filled',
                        href:'index.php/exam/master/questype'
                    }
                ]
            },
            {
                index: 'information',
                label: '试题管理',
                icon: 'folder',
                children:[
                    {
                        index: 'question',
                        label: '试题管理',
                        icon: 'list',
                        href:'index.php/exam/master/question'
                    },
                    {
                        index: 'feed',
                        label: '错题反馈',
                        icon: 'flag',
                        href:'index.php/exam/master/feed'
                    }
                ]
            },
            {
                index: 'paper',
                label: '试卷管理',
                icon: 'file',
                href:'index.php/exam/master/paper'
            },
            {
                index: 'stats',
                label: '统计中心',
                icon: 'category',
                href:'index.php/exam/master/stats'
            },
            {
                index: 'setting',
                label: '模块设置',
                icon: 'settings',
                href:'index.php/exam/setting'
            }
        ];

        // 初始化 Menu
        const menu = document.getElementById('testMenu');
        const menu2 = document.getElementById('testMenu2');
        menu2.items = menu.items = menuData;
        menu.items = menuData2;
        menu.activeIndex = module??'home';

        // ===== 顶栏用户信息与菜单 =====
        const userDrop = document.getElementById('userDropdown');
        const userAvatar = document.getElementById('userAvatar');
        const userNameEl = document.getElementById('userName');
        // 非阻塞拉取，失败时保留占位，不影响页面主逻辑（统一走 pe-request；别名 peRequest 避免与各页面 request 导入冲突）
        peRequest.post('index.php/user/master/index/getuser', {})
            .then((data) => {
                if (!data) return;
                userNameEl.textContent = data.username || '管理员';
                const photo = data.userphoto || '';
                if (photo) {
                    userAvatar.innerHTML = '<img src="' + photo + '" alt="头像"/>';
                }
            })
            .catch(() => {});
        userDrop.addEventListener('pe-select', (ev) => {
            const v = ev.detail ? ev.detail.value : '';
            if (v === 'home') {
                window.location.href = 'index.php/core/app';
            } else if (v === 'center') {
                window.location.href = 'index.php/user/app';
            } else if (v === 'logout') {
                peRequest.post('index.php/user/app/login/logout', {}).catch(() => {}).finally(() => {
                    window.location.href = 'index.php/user/app/login';
                });
            }
        });
    }
    {block name="masterScript"}{/block}
</script>
</body>
</html>