// components/core/pe-site-menu.js
// 前台公共顶部导航：五个一级入口，各模块 LayOut / 独立页面共用同一份数据。
// 各页面只在 <pe-menu-horizontal active-index=".."> 上声明自己属于哪个模块：
// 1=首页 2=内容 3=考试 4=课程 5=个人

export const siteMenuItems = [
    {index: '1', label: '首页', icon: 'home', href: 'index.php'},
    {index: '2', label: '内容', icon: 'file', href: 'index.php/content'},
    {index: '3', label: '考试', icon: 'edit', href: 'index.php/exam'},
    {index: '4', label: '课程', icon: 'grid', href: 'index.php/course'}
];

/**
 * 给指定的 pe-menu-horizontal 填充导航数据。
 * 兼容组件尚未完成升级（自定义元素尚未注册）的情况。
 * @param {string} id 元素 id，默认 testMenu
 */
export function initSiteMenu(id = 'testMenu') {
    const apply = () => {
        const menu = document.getElementById(id);
        if (!menu) return;
        menu.items = siteMenuItems.map(item => ({...item}));
    };
    if (customElements.get('pe-menu-horizontal')) {
        apply();
    } else {
        customElements.whenDefined('pe-menu-horizontal').then(apply);
    }
}
