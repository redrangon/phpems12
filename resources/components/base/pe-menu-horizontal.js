// components/navigation/pe-menu-horizontal.js
import {PeMenu} from './pe-menu.js';
import {css} from 'lit';

/**
 * pe-menu-horizontal 横向导航菜单
 * 继承自 pe-menu，仅覆盖样式实现横向布局
 *
 * @prop {Array} items - 菜单数据 [{ index, label, icon?, children? }]
 * @prop {String} activeIndex - 当前激活的菜单 index
 * @event pe-select - 选中菜单时触发，detail: { index, item }
 */
export class PeMenuHorizontal extends PeMenu {
    static styles = css`
        /* ---- 横向布局重置 ---- */

        :host {
            display: flex;
            padding: 0 20px;
            background: transparent;
            height: 60px;
            align-items: center;
        }

        /* 根 ul 横向排列 */

        :host > ul {
            display: flex;
            align-items: center;
            height: 100%;
            width: 100%;
            margin: 0;
            padding: 0;
            list-style: none;
        }

        /* 每个 li 作为相对定位容器 */

        :host > ul > li {
            position: relative;
            height: 100%;
            display: flex;
            align-items: center;
        }

        /* ---- 一级菜单项 ---- */

        :host .pe-menu-item,
        :host .pe-submenu-title {
            padding: 0 var(--pe-hmenu-item-padding, 30px) !important;
            height: 60px !important;
            line-height: 60px !important;
            white-space: nowrap;
            cursor: pointer;
            display: flex;
            align-items: center;
            transition: background 0.3s;
            font-size: 14px;
            color: #bfcbd9;
            background: transparent;
            border: none;
            margin: 0;
            text-decoration: none;
            border-radius: 3px;
        }

        :host .pe-menu-item:hover,
        :host .pe-submenu-title:hover {
            background: var(--pe-menu-hover-bg, #263445) !important;
            color: #fff !important;
        }

        :host .pe-menu-item--active {
            color: #fff !important;
            background: var(--pe-menu-hover-bg, #009688) !important;
        }

        /* ---- 子菜单下拉面板 ---- */

        :host .pe-submenu-wrapper {
            position: absolute;
            top: 60px;
            left: 0;
            min-width: 200px;
            background: var(--pe-menu-bg, #304156);
            border-radius: 0 0 4px 4px;
            box-shadow: 0 2px 12px rgba(0, 0, 0, 0.3);
            overflow: visible !important;
            height: auto !important;
            max-height: 400px;
            z-index: 1000;
            transition: none !important; /* 移除纵向动画，改为显示/隐藏 */
        }

        /* 隐藏子菜单 */

        :host .pe-submenu-wrapper.collapsed {
            display: none !important;
        }

        /* 展开子菜单 */

        :host .pe-submenu-wrapper:not(.collapsed) {
            display: block;
        }

        /* 子菜单内容区 */

        :host .pe-submenu-content {
            background: transparent !important;
            padding: 6px 0 !important;
        }

        /* 子菜单中的 ul 重置 */

        :host .pe-submenu-content ul {
            display: block !important;
            padding: 0;
            margin: 0;
            list-style: none;
        }

        /* 子菜单项 */

        :host .pe-submenu-content .pe-menu-item {
            padding: 10px 20px !important;
            height: auto !important;
            line-height: 2.5 !important;
            white-space: nowrap;
            border-radius: 0;
            background: transparent;
        }

        :host .pe-submenu-content .pe-menu-item:hover {
            background: var(--pe-menu-hover-bg, #263445) !important;
        }

        :host .pe-submenu-content .pe-menu-item--active {
            background: var(--pe-color-primary, #409eff) !important;
            color: #fff !important;
        }

        /* ---- 箭头图标调整 ---- */

        :host .pe-icon-arrow {
            transform: rotate(180deg) !important;
            margin-left: 8px;
            transition: transform 0.3s;
            display: inline-flex;
            align-items: center;
            font-size: 12px;
        }

        :host .pe-icon-arrow-open {
            transform: rotate(0deg) !important;
        }

        /* ---- 二级及以上子菜单（多级嵌套） ---- */

        :host .pe-submenu-wrapper .pe-submenu-wrapper {
            position: absolute;
            top: 0;
            left: 100%;
            min-width: 200px;
            border-radius: 0 4px 4px 4px;
            box-shadow: 0 2px 12px rgba(0, 0, 0, 0.3);
        }

        /* 子菜单中的子菜单标题 */

        :host .pe-submenu-content .pe-submenu-title {
            height: auto !important;
            line-height: 1.5 !important;
            padding: 10px 20px !important;
        }

        /* 响应式：小屏幕时自动变为纵向 */
        @media (max-width: 768px) {
            :host {
                height: auto;
                flex-direction: column;
                padding: 0;
            }

            :host > ul {
                flex-direction: column;
                height: auto;
            }

            :host > ul > li {
                width: 100%;
                height: auto;
                flex-direction: column;
            }

            :host .pe-menu-item,
            :host .pe-submenu-title {
                width: 100%;
                height: auto !important;
                line-height: 1.5 !important;
                padding: 12px 20px !important;
            }

            :host .pe-submenu-wrapper {
                position: static;
                box-shadow: none;
                border-radius: 0;
                padding-left: 20px;
            }

            :host .pe-submenu-wrapper .pe-submenu-wrapper {
                position: static;
                padding-left: 20px;
            }
        }
    `;

    constructor() {
        super();
        // 横向模式下，默认展开所有父级菜单的 hover 逻辑可以保留
        // 但为了更好的体验，我们可以添加鼠标悬停展开功能
        this._handleDocumentClick = this._handleDocumentClick.bind(this);
    }

    /**
     * 可选：添加鼠标悬停展开功能
     * 可以重写 _toggleSubmenu 或添加额外的事件监听
     */
    connectedCallback() {
        super.connectedCallback();
        // 如果需要在 hover 时展开子菜单，可以在这里添加事件监听
        // 但为了保持与父组件一致，建议保留点击展开
        document.addEventListener('click', this._handleDocumentClick);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('click', this._handleDocumentClick);
    }

    /**
     * 点击外部关闭所有展开的子菜单
     */
    _handleDocumentClick(e) {
        // 如果点击发生在组件内部，不处理
        if (this.contains(e.target)) {
            return;
        }

        // 关闭所有展开的子菜单
        if (this._openKeys && this._openKeys.length > 0) {
            this._openKeys = [];
        }
    }

    /**
     * 可选：重写 _toggleSubmenu 添加阻止冒泡，防止点击菜单时触发外部关闭
     */
    _toggleSubmenu(index) {
        // 如果点击的是已经展开的菜单，关闭它；否则展开
        const keys = [...this._openKeys];
        const idx = keys.indexOf(index);
        if (idx > -1) {
            keys.splice(idx, 1);
        } else {
            keys.push(index);
        }
        this._openKeys = keys;
    }
}

// 注册组件
Pe.define('pe-menu-horizontal', PeMenuHorizontal);