// components/phone/pe-phone-transfer.js
// 手机端穿梭选择：桌面双栏穿梭框在手机上难以同时操作，
// 改成单列可选列表 + 已选标签区，点击条目即选中/取消。

import {html, css, nothing} from 'lit';

class PePhoneTransfer extends Pe.LitElement {
    static properties = {
        data: {type: Array},
        value: {type: Array},
        titles: {type: Array},
        filterable: {type: Boolean},
        disabled: {type: Boolean, reflect: true},
        emptyText: {type: String, attribute: 'empty-text'},
        _query: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            font-family: var(--pe-font-family, sans-serif);
            color: var(--pe-phone-text, #1f2937);
        }

        :host([disabled]) {
            opacity: 0.55;
            pointer-events: none;
        }

        .transfer {
            background: #fff;
            border-radius: 16px;
            overflow: hidden;
        }

        .transfer-head {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 10px;
            padding: 12px 14px 8px;
        }

        .transfer-title {
            font-size: 15px;
            font-weight: 600;
        }

        .transfer-count {
            color: #0f766e;
            font-size: 12px;
            font-weight: 500;
        }

        .transfer-filter {
            padding: 0 14px 8px;
        }

        .transfer-filter input {
            width: 100%;
            height: 36px;
            padding: 0 12px;
            box-sizing: border-box;
            border: 1px solid #e5e7eb;
            border-radius: 10px;
            background: #f9fafb;
            color: #1f2937;
            font-family: inherit;
            font-size: 14px;
            outline: none;
        }

        .transfer-selected {
            display: flex;
            flex-wrap: wrap;
            gap: 6px;
            padding: 0 14px 10px;
        }

        .transfer-chip {
            display: inline-flex;
            align-items: center;
            gap: 4px;
            max-width: 100%;
            padding: 4px 8px;
            border-radius: 999px;
            background: #ecfdf5;
            color: #0f766e;
            font-size: 12px;
        }

        .transfer-chip button {
            width: 18px;
            height: 18px;
            padding: 0;
            border: 0;
            border-radius: 50%;
            background: transparent;
            color: #0f766e;
            font-size: 14px;
            line-height: 1;
            cursor: pointer;
        }

        .transfer-list {
            border-top: 1px solid #f3f4f6;
        }

        .transfer-item {
            display: flex;
            align-items: center;
            gap: 10px;
            width: 100%;
            min-height: 48px;
            padding: 6px 14px;
            box-sizing: border-box;
            border: 0;
            border-bottom: 1px solid #f9fafb;
            background: transparent;
            color: #374151;
            font-family: inherit;
            font-size: 14px;
            text-align: left;
            cursor: pointer;
        }

        .transfer-item:last-child {
            border-bottom: 0;
        }

        .transfer-item.is-checked {
            background: #f0fdfa;
            color: #0f766e;
        }

        .transfer-check {
            width: 22px;
            height: 22px;
            flex-shrink: 0;
            border: 1px solid #d1d5db;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            color: transparent;
            font-size: 13px;
        }

        .transfer-item.is-checked .transfer-check {
            border-color: #0f766e;
            background: #0f766e;
            color: #fff;
        }

        .transfer-empty {
            padding: 28px 14px;
            color: #9ca3af;
            font-size: 13px;
            text-align: center;
        }
    `;

    constructor() {
        super();
        this.data = [];
        this.value = [];
        this.titles = ['待选', '已选'];
        this.filterable = false;
        this.disabled = false;
        this.emptyText = '暂无可选项';
        this._query = '';
    }

    _label(item) {
        return item?.label ?? item?.name ?? item?.title ?? '';
    }

    _key(item) {
        return item?.key ?? item?.value ?? item?.id;
    }

    _selected() {
        return new Set((this.value || []).map(key => String(key)));
    }

    _visible() {
        const query = this._query.trim().toLowerCase();
        return (this.data || []).filter(item => !query || String(this._label(item)).toLowerCase().includes(query));
    }

    _toggle(item) {
        if (this.disabled || item?.disabled) return;
        const key = this._key(item);
        const selected = this._selected();
        const direction = selected.has(String(key)) ? 'remove' : 'add';
        const next = (this.value || []).filter(value => String(value) !== String(key));
        if (direction === 'add') next.push(key);
        this.value = next;
        this.dispatchEvent(new CustomEvent('pe-change', {
            detail: {value: next, movedKeys: [key], direction},
            bubbles: true,
            composed: true,
        }));
    }

    render() {
        const selected = this._selected();
        const visible = this._visible();
        const selectedItems = (this.data || []).filter(item => selected.has(String(this._key(item))));

        return html`
            <div class="transfer">
                <div class="transfer-head">
                    <div class="transfer-title">${this.titles?.[0] || '待选'}</div>
                    <div class="transfer-count">已选 ${selectedItems.length} 项</div>
                </div>
                ${this.filterable ? html`
                    <div class="transfer-filter">
                        <input
                            type="search"
                            placeholder="搜索"
                            .value=${this._query}
                            @input=${event => { this._query = event.target.value; }}
                        />
                    </div>
                ` : nothing}
                ${selectedItems.length ? html`
                    <div class="transfer-selected">
                        ${selectedItems.map(item => html`
                            <span class="transfer-chip">
                                ${this._label(item)}
                                <button type="button" aria-label="移除" @click=${() => this._toggle(item)}>×</button>
                            </span>
                        `)}
                    </div>
                ` : nothing}
                <div class="transfer-list">
                    ${visible.length ? visible.map(item => {
                        const checked = selected.has(String(this._key(item)));
                        return html`
                            <button
                                class="transfer-item ${checked ? 'is-checked' : ''}"
                                type="button"
                                ?disabled=${this.disabled || item?.disabled}
                                @click=${() => this._toggle(item)}
                            >
                                <span class="transfer-check">✓</span>
                                <span>${this._label(item)}</span>
                            </button>
                        `;
                    }) : html`<div class="transfer-empty">${this.emptyText}</div>`}
                </div>
            </div>
        `;
    }
}

Pe.define('pe-phone-transfer', PePhoneTransfer);
