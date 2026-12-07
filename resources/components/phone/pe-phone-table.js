// components/phone/pe-phone-table.js
// 手机端卡片表格：沿用 base/pe-table 的 columns/data/rowKey 约定，把桌面表格改成纵向卡片列表。
// 支持 render 列、selectable 选择、pe-select / pe-row-click 事件；不渲染桌面表头和列宽。

import {html, css} from 'lit';

class PePhoneTable extends Pe.LitElement {
    static properties = {
        columns: {type: Array},
        data: {type: Array},
        loading: {type: Boolean, reflect: true},
        selectable: {type: Boolean, reflect: true},
        rowKey: {type: String, attribute: 'row-key'},
        emptyText: {type: String, attribute: 'empty-text'},
        _selectedKeys: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: var(--pe-font-family, sans-serif);
        }

        .pe-phone-table-list {
            display: flex;
            flex-direction: column;
            gap: 10px;
        }

        .pe-phone-table-card {
            position: relative;
            padding: 14px;
            border: 1px solid var(--pe-phone-table-border, #eef0f3);
            border-radius: 12px;
            background: var(--pe-phone-table-bg, #ffffff);
            box-sizing: border-box;
            transition: border-color 0.2s ease, box-shadow 0.2s ease;
        }

        .pe-phone-table-card.selected {
            border-color: var(--pe-phone-table-selected-border, #91caff);
            background: var(--pe-phone-table-selected-bg, #f0f7ff);
        }

        .pe-phone-table-card:hover {
            border-color: var(--pe-phone-table-hover-border, #d6e4f0);
            box-shadow: 0 4px 14px rgba(15, 23, 42, 0.05);
        }

        .pe-phone-table-head {
            display: flex;
            align-items: flex-start;
            justify-content: space-between;
            gap: 10px;
        }

        .pe-phone-table-title {
            min-width: 0;
            flex: 1;
            margin: 0;
            color: var(--pe-phone-table-title-color, #1f2937);
            font-size: 15px;
            font-weight: 600;
            line-height: 1.45;
            word-break: break-word;
        }

        .pe-phone-table-check {
            flex: 0 0 auto;
            width: 18px;
            height: 18px;
            margin: 1px 0 0;
            accent-color: var(--pe-phone-table-primary, #1677ff);
            cursor: pointer;
        }

        .pe-phone-table-fields {
            display: flex;
            flex-direction: column;
            gap: 7px;
            margin-top: 10px;
        }

        .pe-phone-table-field {
            display: flex;
            align-items: flex-start;
            justify-content: space-between;
            gap: 12px;
            min-width: 0;
            font-size: 12px;
            line-height: 1.5;
        }

        .pe-phone-table-label {
            flex: 0 0 auto;
            max-width: 42%;
            color: var(--pe-phone-table-label-color, #8a94a6);
            word-break: break-word;
        }

        .pe-phone-table-value {
            min-width: 0;
            color: var(--pe-phone-table-value-color, #4b5563);
            text-align: right;
            word-break: break-word;
        }

        .pe-phone-table-empty,
        .pe-phone-table-loading {
            padding: 42px 16px;
            border: 1px dashed var(--pe-phone-table-border, #e7ebf0);
            border-radius: 12px;
            background: var(--pe-phone-table-empty-bg, #fafbfc);
            color: var(--pe-phone-table-empty-color, #8a94a6);
            font-size: 13px;
            text-align: center;
            box-sizing: border-box;
        }

        .pe-phone-table-loading {
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
        }

        .pe-phone-table-spinner {
            width: 16px;
            height: 16px;
            border: 2px solid currentColor;
            border-top-color: transparent;
            border-radius: 50%;
            animation: pe-phone-table-spin 0.7s linear infinite;
        }

        @keyframes pe-phone-table-spin {
            to {
                transform: rotate(360deg);
            }
        }

        .pe-phone-table-footer {
            display: flex;
            align-items: center;
            justify-content: space-between;
            margin-top: 10px;
            padding: 8px 2px;
            color: var(--pe-phone-table-label-color, #8a94a6);
            font-size: 12px;
        }

        .pe-phone-table-clear {
            padding: 4px 10px;
            border: 1px solid var(--pe-phone-table-border, #e2e8f0);
            border-radius: 999px;
            background: #fff;
            color: var(--pe-phone-table-primary, #1677ff);
            font-family: inherit;
            font-size: 12px;
            cursor: pointer;
            -webkit-tap-highlight-color: transparent;
        }

        .pe-phone-table-clear:hover {
            background: var(--pe-phone-table-selected-bg, #f0f7ff);
        }
    `;

    constructor() {
        super();
        this.columns = [];
        this.data = [];
        this.loading = false;
        this.selectable = false;
        this.rowKey = 'id';
        this.emptyText = '暂无数据';
        this._selectedKeys = new Set();
    }

    get _primaryColumn() {
        return this.columns?.find(col => col.primary) || this.columns?.[0] || null;
    }

    get _fieldColumns() {
        const primary = this._primaryColumn;
        return (this.columns || []).filter(col => col !== primary && !col.hiddenInCard);
    }

    _getRowKey(row, index) {
        const value = this.rowKey ? row?.[this.rowKey] : null;
        return value === undefined || value === null ? index : value;
    }

    _renderCell(row, col, index) {
        const value = row?.[col.key];
        if (typeof col.render === 'function') {
            return col.render(value, row, index);
        }
        return value === undefined || value === null || value === '' ? '-' : value;
    }

    _isSelected(row, index) {
        return this._selectedKeys.has(this._getRowKey(row, index));
    }

    _setSelection(row, index, checked) {
        const next = new Set(this._selectedKeys);
        const key = this._getRowKey(row, index);
        if (checked) next.add(key);
        else next.delete(key);
        this._selectedKeys = next;
        this._emitSelection();
    }

    _emitSelection() {
        const selectedRows = (this.data || []).filter((row, index) =>
            this._selectedKeys.has(this._getRowKey(row, index))
        );
        Pe.emit(this, 'pe-select', {
            selectedKeys: [...this._selectedKeys],
            selectedRows,
        });
    }

    getSelectedKeys() {
        return [...this._selectedKeys];
    }

    clearSelection() {
        if (!this._selectedKeys.size) return;
        this._selectedKeys = new Set();
        this._emitSelection();
    }

    _handleCardClick(row, index) {
        Pe.emit(this, 'pe-row-click', {row, index, key: this._getRowKey(row, index)});
    }

    _handleCheckboxClick(event) {
        event.stopPropagation();
    }

    render() {
        if (this.loading && !(this.data || []).length) {
            return html`
                <div class="pe-phone-table-loading">
                    <span class="pe-phone-table-spinner"></span>
                    <span>加载中...</span>
                </div>
            `;
        }

        if (!(this.data || []).length) {
            return html`<div class="pe-phone-table-empty">${this.emptyText}</div>`;
        }

        const primary = this._primaryColumn;
        const fields = this._fieldColumns;

        return html`
            <div class="pe-phone-table-list">
                ${(this.data || []).map((row, index) => {
                    const selected = this._isSelected(row, index);
                    return html`
                        <div
                            class="pe-phone-table-card ${selected ? 'selected' : ''}"
                            @click=${() => this._handleCardClick(row, index)}
                        >
                            <div class="pe-phone-table-head">
                                <div class="pe-phone-table-title">
                                    ${primary ? this._renderCell(row, primary, index) : ''}
                                </div>
                                ${this.selectable ? html`
                                    <input
                                        class="pe-phone-table-check"
                                        type="checkbox"
                                        .checked=${selected}
                                        aria-label="选择"
                                        @click=${this._handleCheckboxClick}
                                        @change=${(event) => this._setSelection(row, index, event.target.checked)}
                                    />
                                ` : ''}
                            </div>

                            ${fields.length ? html`
                                <div class="pe-phone-table-fields">
                                    ${fields.map(col => html`
                                        <div class="pe-phone-table-field">
                                            <span class="pe-phone-table-label">${col.title || col.key}</span>
                                            <span class="pe-phone-table-value">${this._renderCell(row, col, index)}</span>
                                        </div>
                                    `)}
                                </div>
                            ` : ''}
                        </div>
                    `;
                })}
            </div>

            ${this.selectable && this._selectedKeys.size ? html`
                <div class="pe-phone-table-footer">
                    <span>已选择 ${this._selectedKeys.size} 项</span>
                    <button class="pe-phone-table-clear" type="button" @click=${this.clearSelection}>
                        清空选择
                    </button>
                </div>
            ` : ''}
        `;
    }
}

Pe.define('pe-phone-table', PePhoneTable);
