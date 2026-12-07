{* 用户中心左侧公共菜单：由控制器 supply $menu（key/label/icon/href/active） *}
<aside class="sidebar user-menu">
    <div class="sidebar-header">用户中心</div>
    <ul class="category-list">
        {foreach $menu as $item}
            <li class="category-item{if $item.active} active{/if}">
                <a href="{$item.href}">
                    <pe-icon name="{$item.icon}" size="16"></pe-icon>
                    <span class="menu-label">{$item.label}</span>
                </a>
            </li>
        {/foreach}
    </ul>
</aside>
