// components/phone/pe-phone-dropdown.js
// 手机端动作面板：把桌面 dropdown 的浮层菜单改成底部动作列表。
// items: [{label, value, icon, danger, disabled, divider}]
// 事件 pe-select（detail: {value, item}）；也可以直接使用 trigger 插槽。

import {html, css} from 'lit';
import './pe-phone-sheet.js';

class PePhoneDropdown extends Pe.LitElement {
    static properties = {
        items: {type: Array},
        title: {type: String},
        triggerText: {type: String, attribute: 'trigger-text'},
        disabled: {type: Boolean, reflect: true},
        showClose: {type: Boolean, attribute: 'show-close'},
        _open: {state: true},
    };

    static styles = css`
        :host {
            display: inline-block;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
        }

        .pe-phone-dropdown-trigger {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            min-height: 36px;
            padding: 0 12px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: 8px;
            background: #fff;
            color: var(--pe-text-color, #1f2937);
            font: inherit;
            font-size: 14px;
            cursor: pointer;
            box-sizing: border-box;
        }

        :host([disabled]) .pe-phone-dropdown-trigger {
            opacity: 0.5;
            pointer-events: none;
        }

        .pe-phone-dropdown-list {
            display: flex;
            flex-direction: column;
            gap: 2px;
            max-height: 54vh;
            overflow-y: auto;
            padding: 2px 0 8px;
            -webkit-overflow-scrolling: touch;
        }

        .pe-phone-dropdown-item {
            display: flex;
            align-items: center;
            gap: 10px;
            width: 100%;
            min-height: 48px;
            padding: 0 4px;
            border: 0;
            border-radius: 10px;
            background: transparent;
            color: var(--pe-text-color, #1f2937);
            font: inherit;
            font-size: 15px;
            text-align: left;
            cursor: pointer;
            box-sizing: border-box;
        }

        .pe-phone-dropdown-item:active {
            background: var(--pe-phone-fill, #f5f7fa);
        }

        .pe-phone-dropdown-item.danger {
            color: var(--pe-color-danger, #ef4444);
        }

        .pe-phone-dropdown-item.disabled {
            color: var(--pe-text-disabled, #c9cdd4);
            pointer-events: none;
        }

        .pe-phone-dropdown-divider {
            height: 1px;
            margin: 6px 4px;
            background: #f0f2f5;
        }

        .pe-phone-dropdown-empty {
            padding: 32px 0;
            color: var(--pe-text-secondary, #8a94a6);
            text-align: center;
            font-size: 14px;
        }
    `;

    constructor() {
        super();
        this.items = [];
        this.title = '请选择操作';
        this.triggerText = '更多';
        this.disabled = false;
        this.showClose = true;
        this._open = false;
    }

    _openSheet() {
        if (this.disabled) return;
        this._open = true;
    }

    _closeSheet() {
        this._open = false;
    }

    _handleItem(item) {
        if (!item || item.disabled || item.divider) return;
        this._open = false;
        Pe.emit(this, 'pe-select', {value: item.value, item});
    }

    _handleSheetClose() {
        this._open = false;
    }

    show() {
        this._open = true;
    }

    close() {
        this._open = false;
    }

    render() {
        return html`
            <span class="pe-phone-dropdown-trigger" @click=${this._openSheet}>
                <slot name="trigger">${this.triggerText}</slot>
            </span>

            <pe-phone-sheet
                .open=${this._open}
                .title=${this.title}
                .showClose=${this.showClose}
                @pe-close=${this._handleSheetClose}
            >
                <div class="pe-phone-dropdown-list">
                    ${(this.items || []).length ? this.items.map(item => item.divider ? html`
                        <div class="pe-phone-dropdown-divider"></div>
                    ` : html`
                        <button
                            type="button"
                            class="pe-phone-dropdown-item ${item.danger ? 'danger' : ''} ${item.disabled ? 'disabled' : ''}"
                            @click=${() => this._handleItem(item)}
                        >
                            ${item.icon ? html`<pe-icon name=${item.icon} size="20"></pe-icon>` : ''}
                            <span>${item.label}</span>
                        </button>
                    `) : html`<div class="pe-phone-dropdown-empty">暂无操作项</div>`}
                </div>
            </pe-phone-sheet>
        `;
    }
}

Pe.define('pe-phone-dropdown', PePhoneDropdown);
