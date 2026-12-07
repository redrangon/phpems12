{* 练习中心左侧公共菜单：由控制器 supply $menu（key/label/icon/href/active/disabled），练习中心页、答题页、考试记录页共用 *}
<aside class="sidebar exam-menu">
    <div class="sidebar-header">练习中心</div>
    <ul class="category-list">
        {foreach $menu as $item}
            <li class="category-item{if $item.active} active{/if}{if $item.disabled} disabled{/if}"{if $item.disabled} title="即将开放"{/if}>
                {if $item.disabled}
                    <a href="javascript:;" aria-disabled="true">
                        <pe-icon name="{$item.icon}" size="16"></pe-icon>
                        <span class="menu-label">{$item.label}</span>
                        <span class="menu-soon">即将开放</span>
                    </a>
                {else}
                    <a href="{$item.href}">
                        <pe-icon name="{$item.icon}" size="16"></pe-icon>
                        <span class="menu-label">{$item.label}</span>
                    </a>
                {/if}
            </li>
        {/foreach}
    </ul>
</aside>
