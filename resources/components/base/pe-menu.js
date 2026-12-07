// components/navigation/pe-menu.js
import {html, css} from 'lit';
import {classMap} from 'lit/directives/class-map.js';

/**
 * pe-menu 导航菜单
 * @prop {Array} items - 菜单数据 [{ index, label, icon?, href?, target?, children? }]
 * @prop {String} activeIndex - 当前激活的菜单 index
 * @prop {String} bgColor - 菜单背景色
 * @prop {String} color - 菜单文字颜色
 * @event pe-select - 选中菜单时触发，detail: { index, item }
 */
export class PeMenu extends Pe.LitElement {
    static properties = {
        items: {type: Array},
        bgColor: {type: String, attribute: 'bg-color'},
        color: {type: String},
        activeIndex: {type: String, attribute: 'active-index'},
        _openKeys: {state: true}, // 展开的子菜单 key 列表
    };

    static styles = css`
        :host {
            display: block;
            background: var(--pe-menu-bg, #2f363c);
            color: var(--pe-menu-color, #bfcbd9);
            user-select: none;
        }

        ul {
            list-style: none;
            padding: 0;
            margin: 0;
        }

        .pe-menu-item {
            padding: 20px 30px;
            cursor: pointer;
            transition: all 0.3s;
            display: flex;
            align-items: center;
            font-size: 14px;
            color: inherit;
            text-decoration: none;
            box-sizing: border-box;
        }

        .pe-menu-item:hover {
            background-color: var(--pe-menu-hover-bg, #02756e);
            color: #fff;
        }

        .pe-menu-item--active {
            background-color: var(--pe-menu-hover-bg, #02756e);
            color: #fff;
        }

        .pe-submenu-title {
            padding: 20px 30px;   /* 与 .pe-menu-item 保持一致 */
            cursor: pointer;
            display: flex;
            justify-content: space-between;
            align-items: center;
            font-size: 14px;
            box-sizing: border-box;
        }

        .pe-submenu-title:hover {
            background-color: var(--pe-menu-hover-bg, #02756e);
            color: #fff;
        }

        .pe-icon-arrow {
            transition: transform 0.3s;
            transform: rotate(90deg);
        }

        .pe-icon-arrow-open {
            transform: rotate(180deg);
        }

        /* 子菜单缩进 */

        .pe-submenu-wrapper {
            overflow: hidden;
            transition: height 0.3s;
        }

        .pe-submenu-wrapper.collapsed {
            display: none;
        }

        .pe-submenu-content {
            background: var(--pe-menu-bg, #304156);
        }
    `;

    constructor() {
        super();
        this.items = [];
        this.activeIndex = '';
        this._openKeys = [];
    }

    updated(changed) {
        if (changed.has('bgColor')) {
            this.style.setProperty('--pe-menu-bg', this.bgColor ?? 'transparent');
        }
        if (changed.has('color')) {
            this.style.setProperty('--pe-menu-color', this.color ?? '#bfcbd9');
        }

        // 当 activeIndex 或 items 变化时，自动展开包含该 activeIndex 的父级菜单
        if (changed.has('activeIndex') || changed.has('items')) {
            this._expandParentsOfActive();
        }
    }

    /**
     * 找到 activeIndex 对应的菜单项及其所有祖先 index，
     * 将这些祖先加入 _openKeys，使父级菜单自动展开
     */
    _expandParentsOfActive() {
        if (!this.activeIndex || !this.items || this.items.length === 0) return;

        const path = this._findPath(this.items, this.activeIndex);
        if (!path) return;

        // path 包含从根到目标项的所有节点，最后一个是目标本身
        // 父级 = path 中除最后一个以外的所有节点
        const parentKeys = path.slice(0, -1).map(item => item.index);

        // 合并到已有的展开列表（保留用户手动展开的其他菜单）
        const merged = Array.from(new Set([...this._openKeys, ...parentKeys]));

        // 避免无变化时重复赋值导致循环更新
        if (merged.length !== this._openKeys.length ||
            merged.some(k => !this._openKeys.includes(k))) {
            this._openKeys = merged;
        }
    }

    /**
     * 深度优先搜索，返回从根到目标 index 的节点路径
     * @returns {Array|null}
     */
    _findPath(items, targetIndex) {
        for (const item of items) {
            if (item.index === targetIndex) {
                return [item];
            }
            if (item.children && item.children.length > 0) {
                const sub = this._findPath(item.children, targetIndex);
                if (sub) {
                    return [item, ...sub];
                }
            }
        }
        return null;
    }

    render() {
        return html`
            <ul>${this.items.map(item => this._renderItem(item))}</ul>`;
    }

    _renderItem(item) {
        const hasChildren = item.children && item.children.length > 0;
        const isOpen = this._openKeys.includes(item.index);

        if (hasChildren) {
            return html`
                <li>
                    <div class="pe-submenu-title" @click=${() => this._toggleSubmenu(item.index)}>
                        <span style="display: flex; align-items: center;">${item.icon ? html`
                            <pe-icon style="margin-right:8px"
                                     name="${item.icon}"></pe-icon>` : ''}  ${item.label}</span>
                        <span class="pe-icon-arrow ${classMap({'pe-icon-arrow-open': isOpen})}"><pe-icon
                                name="collapse"></pe-icon></span>
                    </div>
                    <div class="pe-submenu-wrapper ${isOpen ? '' : 'collapsed'}">
                        <div class="pe-submenu-content">
                            <ul>
                                ${item.children.map(child => this._renderItem(child))}
                            </ul>
                        </div>
                    </div>
                </li>
            `;
        } else {
            const itemClasses = classMap({'pe-menu-item--active': this.activeIndex === item.index});
            const content = html`
                ${item.icon ? html`
                    <pe-icon name="${item.icon}" style="margin-right:8px"></pe-icon>` : ''}
                ${item.label}
            `;

            // 包含 href 时渲染为链接
            if (item.href) {
                return html`
                    <li>
                        <a
                                class="pe-menu-item ${itemClasses}"
                                href="${item.href}"
                                target="${item.target || '_self'}"
                                @click=${(e) => this._handleSelect(item, e)}
                        >
                            ${content}
                        </a>
                    </li>
                `;
            }

            return html`
                <li
                        class="pe-menu-item ${itemClasses}"
                        @click=${() => this._handleSelect(item)}
                >
                    ${content}
                </li>
            `;
        }
    }

    _toggleSubmenu(index) {
        const keys = [...this._openKeys];
        const idx = keys.indexOf(index);
        if (idx > -1) keys.splice(idx, 1);
        else keys.push(index);
        this._openKeys = keys;
    }

    _handleSelect(item, e) {
        this.activeIndex = item.index;
        this.dispatchEvent(new CustomEvent('pe-select', {detail: item}));

        // 若链接为占位符（如 "#"）或需要阻止跳转，可在此处理
        if (e && item.href === '#') {
            e.preventDefault();
        }
    }
}

Pe.define('pe-menu', PeMenu);