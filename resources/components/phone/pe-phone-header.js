// components/phone/pe-phone-header.js
// 手机端页面头部：标题、返回、右侧操作与第二行扩展位一站承载。
// 默认右侧为「更多」图标 + 底部动作面板（首页 / 刷新），页面可整体接管。
//
// 属性：
//   title      标题，空则不渲染
//   subtitle   标题下方细字
//   back       是否显示返回按钮，默认 true
//   back-href  无浏览历史时的兜底地址（有历史时仍优先 history.back）
//   home       菜单「首页」目标，默认 index.php/core/phone
//   menu       覆盖默认菜单：[{value,label,icon,href}]
//   detail-href 传入后，默认菜单最前面增加「返回功能列表」项
//   detail-label 自定义该项文案，默认「返回功能列表」
//   more       是否显示右侧默认「更多」按钮，默认 true
//   inline     非吸顶变体
// 插槽：
//   slot="left"     返回按钮右侧
//   slot="sub"      第二行（子导航 / 搜索条），无内容时不占位
//   slot="actions"  整块替换右侧
// 事件：
//   pe-back           可取消，detail {href}
//   pe-header-action  菜单项无 href 且非内置动作时触发，detail {value, item}

import {html, css} from 'lit';
import './pe-phone-sheet.js';

const DEFAULT_HOME = 'index.php/core/phone';

class PePhoneHeader extends Pe.LitElement {
    static properties = {
        title: {type: String},
        subtitle: {type: String},
        back: {type: Boolean, reflect: true},
        backHref: {type: String, attribute: 'back-href'},
        home: {type: String},
        menu: {type: Array},
        detailHref: {type: String, attribute: 'detail-href'},
        detailLabel: {type: String, attribute: 'detail-label'},
        more: {type: Boolean, reflect: true},
        inline: {type: Boolean, reflect: true},
        _menuOpen: {state: true},
        _hasSub: {state: true},
    };

    static styles = css`
        :host {
            position: sticky;
            top: 0;
            z-index: 20;
            display: block;
            width: 100%;
            background: linear-gradient(
                135deg,
                var(--pe-phone-header-bg-start, #0b3b36),
                var(--pe-phone-header-bg-end, #0f766e)
            );
            color: var(--pe-phone-header-color, #fff);
            box-shadow: 0 4px 14px rgba(6, 95, 70, 0.14);
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
            box-sizing: border-box;
        }

        :host([inline]) {
            position: relative;
        }

        /* 弹层是 header 的 shadow 子节点，会被 sticky 的层叠上下文压住；展开时临时抬高层级 */
        :host([menu-open]) {
            z-index: 1300;
        }

        .pe-phone-header-bar {
            display: grid;
            grid-template-columns: 48px minmax(0, 1fr) 48px;
            align-items: center;
            min-height: var(--pe-phone-header-height, 56px);
            padding-top: env(safe-area-inset-top, 0px);
            padding-left: 6px;
            padding-right: 6px;
            box-sizing: border-box;
        }

        .pe-phone-header-left,
        .pe-phone-header-right {
            display: flex;
            align-items: center;
            min-width: 44px;
            min-height: 44px;
        }

        .pe-phone-header-right {
            justify-content: flex-end;
        }

        .pe-phone-header-center {
            min-width: 0;
            padding: 0 4px;
            text-align: center;
        }

        .pe-phone-header-title {
            display: block;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
            font-size: 18px;
            font-weight: 500;
            line-height: 1.3;
        }

        .pe-phone-header-subtitle {
            display: block;
            margin-top: 2px;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
            font-size: 12px;
            font-weight: 400;
            line-height: 1.2;
            opacity: 0.86;
        }

        .pe-phone-header-icon-btn {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 44px;
            height: 44px;
            padding: 0;
            border: 0;
            border-radius: 10px;
            background: transparent;
            color: inherit;
            cursor: pointer;
            -webkit-tap-highlight-color: transparent;
            transition: background 0.16s ease, opacity 0.16s ease;
        }

        .pe-phone-header-icon-btn:hover {
            background: rgba(255, 255, 255, 0.12);
        }

        .pe-phone-header-icon-btn:active {
            background: rgba(255, 255, 255, 0.2);
            opacity: 0.78;
        }

        .pe-phone-header-sub {
            padding: 0 12px 10px;
        }

        .pe-phone-header-sub[hidden] {
            display: none;
        }

        .pe-phone-header-menu {
            display: flex;
            flex-direction: column;
            gap: 2px;
            padding: 2px 0 8px;
        }

        .pe-phone-header-menu-item {
            display: flex;
            align-items: center;
            gap: 10px;
            width: 100%;
            min-height: 48px;
            padding: 0 4px;
            border: 0;
            border-radius: 10px;
            background: transparent;
            color: #1f2937;
            font-size: 16px;
            text-align: left;
            cursor: pointer;
            -webkit-tap-highlight-color: transparent;
        }

        .pe-phone-header-menu-item:hover {
            background: #f5f7fa;
        }

        .pe-phone-header-menu-item:active {
            background: #eef2f7;
        }

        ::slotted([slot="left"]),
        ::slotted([slot="actions"]) {
            display: inline-flex;
            align-items: center;
        }

        ::slotted([slot="sub"]) {
            display: block;
        }
    `;

    constructor() {
        super();
        this.title = '';
        this.subtitle = '';
        this.back = true;
        this.backHref = '';
        this.home = DEFAULT_HOME;
        this.menu = null;
        this.detailHref = '';
        this.detailLabel = '返回功能列表';
        this.more = true;
        this.inline = false;
        this._menuOpen = false;
        this._hasSub = false;
    }

    _resolveHome() {
        return this.home || DEFAULT_HOME;
    }

    _menuItems() {
        if (Array.isArray(this.menu) && this.menu.length) {
            return this.menu;
        }
        const items = [];
        if (this._showDetail()) {
            items.push({
                value: 'detail',
                label: this.detailLabel || '返回功能列表',
                icon: 'arrow-left',
                href: this.detailHref,
            });
        }
        items.push(
            {value: 'home', label: '首页', icon: 'home'},
            {value: 'refresh', label: '刷新当前页', icon: 'refresh'}
        );
        return items;
    }

    _showDetail() {
        if (!this.detailHref) return false;
        try {
            const target = new URL(this.detailHref, document.baseURI).href;
            return target !== window.location.href;
        } catch (e) {
            return true;
        }
    }

    _handleBack() {
        const backEvent = new CustomEvent('pe-back', {
            bubbles: true,
            composed: true,
            cancelable: true,
            detail: {href: this.backHref},
        });
        this.dispatchEvent(backEvent);
        if (backEvent.defaultPrevented) return;

        if (window.history.length > 1) {
            window.history.back();
            return;
        }

        window.location.href = this.backHref || this._resolveHome();
    }

    _openMenu() {
        this._menuOpen = true;
    }

    _closeMenu() {
        this._menuOpen = false;
    }

    updated(changed) {
        if (changed.has('_menuOpen')) {
            this.toggleAttribute('menu-open', this._menuOpen);
        }
    }

    _handleMenu(item) {
        this._menuOpen = false;

        if (item.href) {
            window.location.href = item.href;
            return;
        }

        if (item.value === 'home') {
            window.location.href = this._resolveHome();
            return;
        }

        if (item.value === 'refresh') {
            window.location.reload();
            return;
        }

        Pe.emit(this, 'pe-header-action', {value: item.value, item});
    }

    _handleSubSlotChange(event) {
        const nodes = event.target.assignedNodes({flatten: true});
        this._hasSub = nodes.some(node => node.nodeType === Node.ELEMENT_NODE || (node.textContent || '').trim() !== '');
    }

    render() {
        return html`
            <div class="pe-phone-header-bar">
                <div class="pe-phone-header-left">
                    ${this.back ? html`
                        <button
                            class="pe-phone-header-icon-btn"
                            type="button"
                            aria-label="返回"
                            @click=${this._handleBack}
                        >
                            <pe-icon name="arrow-left" size="22"></pe-icon>
                        </button>
                    ` : ''}
                    <slot name="left"></slot>
                </div>

                <div class="pe-phone-header-center">
                    ${this.title ? html`
                        <span class="pe-phone-header-title">${this.title}</span>
                    ` : ''}
                    ${this.subtitle ? html`
                        <span class="pe-phone-header-subtitle">${this.subtitle}</span>
                    ` : ''}
                </div>

                <div class="pe-phone-header-right">
                    <slot name="actions">
                        ${this.more ? html`
                            <button
                                class="pe-phone-header-icon-btn"
                                type="button"
                                aria-label="更多"
                                aria-haspopup="dialog"
                                @click=${this._openMenu}
                            >
                                <pe-icon name="more-vert" size="22"></pe-icon>
                            </button>
                        ` : ''}
                    </slot>
                </div>
            </div>

            <div class="pe-phone-header-sub" ?hidden=${!this._hasSub}>
                <slot name="sub" @slotchange=${this._handleSubSlotChange}></slot>
            </div>

            <pe-phone-sheet
                .open=${this._menuOpen}
                .title=${'更多操作'}
                .showClose=${true}
                @pe-close=${this._closeMenu}
            >
                <div class="pe-phone-header-menu">
                    ${this._menuItems().map(item => html`
                        <button
                            class="pe-phone-header-menu-item"
                            type="button"
                            @click=${() => this._handleMenu(item)}
                        >
                            ${item.icon ? html`<pe-icon name=${item.icon} size="20"></pe-icon>` : ''}
                            <span>${item.label}</span>
                        </button>
                    `)}
                </div>
            </pe-phone-sheet>
        `;
    }
}

Pe.define('pe-phone-header', PePhoneHeader);
