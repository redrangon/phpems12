// components/phone/pe-phone-tabbar.js
// 手机端底部图标 TabBar：图标在上、文字在下，支持固定底部与安全区。
// 依赖 base/pe-icon.js 提供图标；items 通过 JS 赋值，写法与 base/pe-menu.js 保持一致。

import {html, css} from 'lit';

class PePhoneTabbar extends Pe.LitElement {
    static properties = {
        items: {type: Array},
        activeIndex: {type: String, attribute: 'active-index'},
        inline: {type: Boolean, reflect: true}, // 默认固定底部，inline 时改为普通流式布局
    };

    static styles = css`
        :host {
            position: fixed;
            left: 50%;
            bottom: 0;
            z-index: 1000;
            width: 100%;
            max-width: var(--pe-phone-tabbar-max-width, 480px);
            margin: 0;
            transform: translateX(-50%);
            background: var(--pe-phone-tabbar-bg, #ffffff);
            border-top: 1px solid var(--pe-phone-tabbar-border, #eef0f3);
            box-shadow: 0 -2px 12px rgba(15, 23, 42, 0.06);
            box-sizing: border-box;
            font-family: var(--pe-font-family, sans-serif);
            user-select: none;
        }

        :host([inline]) {
            position: relative;
            left: auto;
            bottom: auto;
            transform: none;
            margin: 0 auto;
            box-shadow: none;
        }

        .pe-phone-tabbar {
            display: grid;
            grid-template-columns: repeat(var(--pe-phone-tabbar-count, 4), minmax(0, 1fr));
            min-height: var(--pe-phone-tabbar-height, 68px);
            padding-bottom: env(safe-area-inset-bottom, 0px);
            box-sizing: border-box;
        }

        .pe-phone-tabbar-item {
            position: relative;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            gap: 4px;
            min-width: 0;
            padding: 8px 4px 7px;
            border: 0;
            outline: 0;
            background: transparent;
            color: var(--pe-phone-tabbar-color, #8a94a6);
            font-family: inherit;
            font-size: var(--pe-phone-tabbar-font-size, 16px);
            line-height: 1.3;
            text-decoration: none;
            cursor: pointer;
            -webkit-tap-highlight-color: transparent;
            transition: color 0.2s ease, background-color 0.2s ease;
        }

        .pe-phone-tabbar-item:hover {
            color: var(--pe-phone-tabbar-hover-color, #4b5563);
            background: var(--pe-phone-tabbar-hover-bg, #f8fafc);
        }

        .pe-phone-tabbar-item.active {
            color: var(--pe-phone-tabbar-active-color, #1677ff);
            font-weight: 500;
        }

        .pe-phone-tabbar-item.disabled {
            opacity: 0.45;
            cursor: not-allowed;
        }

        .pe-phone-tabbar-icon {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 26px;
            height: 26px;
            color: inherit;
        }

        .pe-phone-tabbar-icon pe-icon {
            color: inherit;
        }

        .pe-phone-tabbar-icon-placeholder {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 26px;
            height: 26px;
            border-radius: 7px;
            background: currentColor;
            color: inherit;
            font-size: 14px;
            font-weight: 600;
            opacity: 0.9;
        }

        .pe-phone-tabbar-label {
            display: block;
            max-width: 100%;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-phone-tabbar-badge {
            position: absolute;
            top: 5px;
            left: calc(50% + 9px);
            min-width: 15px;
            height: 15px;
            padding: 0 4px;
            border-radius: 999px;
            background: var(--pe-phone-tabbar-badge-bg, #ff4d4f);
            color: #fff;
            font-size: 10px;
            font-weight: 500;
            line-height: 15px;
            text-align: center;
            box-sizing: border-box;
            pointer-events: none;
        }

        .pe-phone-tabbar-dot {
            position: absolute;
            top: 8px;
            left: calc(50% + 9px);
            width: 7px;
            height: 7px;
            border-radius: 50%;
            background: var(--pe-phone-tabbar-badge-bg, #ff4d4f);
            pointer-events: none;
        }
    `;

    constructor() {
        super();
        this.items = [];
        this.activeIndex = '';
        this.inline = false;
    }

    updated(changed) {
        if (changed.has('items')) {
            const count = Math.max(this.items?.length || 0, 1);
            this.style.setProperty('--pe-phone-tabbar-count', count);
            if (!this.activeIndex && this.items?.length) {
                this.activeIndex = this.items[0].index;
            }
        }
    }

    _isActive(item) {
        return String(item.index) === String(this.activeIndex);
    }

    _select(item, event) {
        if (item.disabled) {
            if (event) event.preventDefault();
            return;
        }

        this.activeIndex = item.index;
        this.dispatchEvent(new CustomEvent('pe-select', {
            bubbles: true,
            composed: true,
            detail: item,
        }));

        if (item.href) {
            // 保留浏览器默认跳转；这里只负责同步激活态和抛出事件。
            return;
        }

        if (event) event.preventDefault();
    }

    _renderItem(item) {
        const active = this._isActive(item);
        const tag = item.href ? 'a' : 'button';
        const classes = [
            'pe-phone-tabbar-item',
            active ? 'active' : '',
            item.disabled ? 'disabled' : '',
        ].filter(Boolean).join(' ');

        const content = html`
            <span class="pe-phone-tabbar-icon">
                ${item.icon ? html`
                    <pe-icon name="${item.icon}" size="${item.iconSize || 24}"></pe-icon>
                ` : html`
                    <span class="pe-phone-tabbar-icon-placeholder">${(item.label || '').slice(0, 1)}</span>
                `}
            </span>
            <span class="pe-phone-tabbar-label">${item.label || ''}</span>
            ${item.dot ? html`<span class="pe-phone-tabbar-dot"></span>` : ''}
            ${item.badge ? html`
                <span class="pe-phone-tabbar-badge">
                    ${String(item.badge).length > 2 ? '99+' : item.badge}
                </span>
            ` : ''}
        `;

        if (tag === 'a') {
            return html`
                <a
                    class="${classes}"
                    href="${item.href}"
                    target="${item.target || '_self'}"
                    role="tab"
                    aria-selected="${active ? 'true' : 'false'}"
                    @click=${(event) => this._select(item, event)}
                >
                    ${content}
                </a>
            `;
        }

        return html`
            <button
                class="${classes}"
                type="button"
                role="tab"
                aria-selected="${active ? 'true' : 'false'}"
                ?disabled=${Boolean(item.disabled)}
                @click=${(event) => this._select(item, event)}
            >
                ${content}
            </button>
        `;
    }

    render() {
        return html`
            <nav class="pe-phone-tabbar" role="tablist" aria-label="底部导航">
                ${(this.items || []).map(item => this._renderItem(item))}
            </nav>
        `;
    }
}

Pe.define('pe-phone-tabbar', PePhoneTabbar);
