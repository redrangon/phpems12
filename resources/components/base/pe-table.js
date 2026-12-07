// components/base/pe-table.js

import {html, css, nothing} from 'lit';
import { repeat } from 'lit/directives/repeat.js';

class PeTable extends Pe.LitElement {
    static properties = {
        columns: {type: Array},
        data: {type: Array},
        loading: {type: Boolean, reflect: true},
        selectable: {type: Boolean},
        rowKey: {type: String,attribute:'row-key'},
        emptyText: {type: String},
        // 内部状态
        _selectedKeys: {state: true},
        _sortKey: {state: true},
        _sortOrder: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
        }

        .pe-table-wrapper {
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            overflow: hidden;
        }

        .pe-table-scroll {
            overflow-x: auto;
        }

        table {
            width: 100%;
            border-collapse: collapse;
            font-family: var(--pe-font-family, sans-serif);
            font-size: var(--pe-font-size, 14px);
            color: var(--pe-text-color, #1f2937);
        }

        thead {
            background: var(--pe-bg-active, #f9fafb);
        }

        th {
            padding: var(--pe-spacing-md, 12px) var(--pe-spacing-lg, 16px);
            text-align: left;
            font-weight: 600;
            white-space: nowrap;
            border-bottom: 1px solid var(--pe-border-color, #e5e7eb);
            user-select: none;
        }

        th.sortable {
            cursor: pointer;
        }

        th.sortable:hover {
            background: var(--pe-bg-hover, #f3f4f6);
        }

        .sort-icon {
            display: inline-flex;
            flex-direction: column;
            margin-left: 4px;
            vertical-align: middle;
            line-height: 1;
            font-size: 10px;
            gap: 1px;
        }

        .sort-icon .active {
            color: var(--pe-color-primary, #4f46e5);
        }

        .sort-icon .inactive {
            color: var(--pe-text-disabled, #d1d5db);
        }

        td {
            padding: var(--pe-spacing-md, 12px) var(--pe-spacing-lg, 16px);
            border-bottom: 1px solid var(--pe-border-color, #e5e7eb);
        }

        tbody tr:last-child td {
            border-bottom: none;
        }

        tbody tr:hover {
            background: var(--pe-bg-hover, #f9fafb);
        }

        tbody tr.selected {
            background: var(--pe-color-primary-light, #eef2ff);
        }

        .pe-table-empty {
            padding: 48px 16px;
            text-align: center;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-table-loading {
            position: relative;
            min-height: 120px;
        }

        .pe-table-loading::after {
            content: '';
            position: absolute;
            inset: 0;
            background: rgba(255, 255, 255, 0.7);
            display: flex;
            align-items: center;
            justify-content: center;
        }

        .pe-table-loading::before {
            content: '';
            position: absolute;
            top: 50%;
            left: 50%;
            width: 24px;
            height: 24px;
            margin: -12px 0 0 -12px;
            border: 2px solid var(--pe-color-primary, #4f46e5);
            border-top-color: transparent;
            border-radius: 50%;
            animation: pe-spin 0.6s linear infinite;
            z-index: 1;
        }

        @keyframes pe-spin {
            to {
                transform: rotate(360deg);
            }
        }

        .pe-checkbox {
            width: 16px;
            height: 16px;
            cursor: pointer;
            accent-color: var(--pe-color-primary, #4f46e5);
        }

        .pe-table-footer {
            padding: var(--pe-spacing-md, 12px) var(--pe-spacing-lg, 16px);
            border-top: 1px solid var(--pe-border-color, #e5e7eb);
            display: flex;
            align-items: center;
            justify-content: space-between;
            font-size: var(--pe-font-size-sm, 12px);
            color: var(--pe-text-secondary, #6b7280);
        }
    `;

    constructor() {
        super();
        this.columns = [];
        this.data = [];
        this.loading = false;
        this.selectable = false;
        this.emptyText = '暂无数据';
        this._selectedKeys = new Set();
        this._sortKey = '';
        this._sortOrder = '';
        this._warnedMissingKey = false;
    }

    // ==================== 排序 ====================

    handleSort(col) {
        if (!col.sortable) return;

        let newOrder = '';

        if (this._sortKey === col.key) {
            // 循环：asc → desc → 取消
            if (this._sortOrder === 'asc') newOrder = 'desc';
            else if (this._sortOrder === 'desc') newOrder = '';
            else newOrder = 'asc';
        } else {
            newOrder = 'asc';
        }

        this._sortKey = newOrder ? col.key : '';
        this._sortOrder = newOrder;

        Pe.emit(this, 'pe-sort', {
            key: this._sortKey,
            order: this._sortOrder,
        });
    }

    get sortedData() {
        if (!this._sortKey || !this._sortOrder) return this.data;

        const key = this._sortKey;
        const order = this._sortOrder;

        return [...this.data].sort((a, b) => {
            const va = a[key];
            const vb = b[key];

            if (va == null && vb == null) return 0;
            if (va == null) return 1;
            if (vb == null) return -1;

            let result = 0;

            if (typeof va === 'number' && typeof vb === 'number') {
                result = va - vb;
            } else {
                result = String(va).localeCompare(String(vb), 'zh-CN');
            }

            return order === 'desc' ? -result : result;
        });
    }

    // ==================== 选择 ====================

    getRowKey(row) {
        const key = row[this.rowKey];

        if (key === undefined || key === null) {
            if (!this._warnedMissingKey) {
                this._warnedMissingKey = true;
                console.warn(
                    `[pe-table] rowKey "${this.rowKey}" 在数据中不存在或为 null，` +
                    `选择功能可能异常。请检查数据或 rowKey 配置。`,
                    row
                );
            }
            return key; // 仍返回 undefined/null，不 fallback 到索引
        }

        return key;
    }

    getSelectedKeys() {
        return [...this._selectedKeys];
    }

    /**
     * 设置当前选中项。只匹配当前 data 中存在的 rowKey，并保留其原始类型，
     * 避免接口返回字符串、调用方传入数字时勾选状态不一致。
     * @param {Array<string|number>} [keys=[]]
     * @param {boolean} [emit=false] 是否派发 pe-select 事件
     */
    setSelectedKeys(keys = [], emit = false) {
        const wanted = new Set([...(keys ?? [])].map((key) => String(key)));
        const selected = [];
        (this.data ?? []).forEach((row) => {
            const key = this.getRowKey(row);
            if (key !== undefined && key !== null && wanted.has(String(key))) {
                selected.push(key);
            }
        });
        this._selectedKeys = new Set(selected);
        if (emit) this.emitSelectionChange();
    }

    /**
     * 清空全部选中项（全不选）。
     * @param {boolean} [emit=true] 是否派发 pe-select 事件
     */
    clearSelection() {
        if (!this._selectedKeys.size) return;   // 已空则跳过，避免无谓重渲染/事件
        this._selectedKeys = new Set();         // 清空 + 触发 state 更新（引用变化）
        this.emitSelectionChange();   // 通知外部
    }

    handleSelectAll(e) {
        const checked = e.target.checked;

        if (checked) {
            this.sortedData.forEach((row) => {
                const key = this.getRowKey(row);
                if (key !== undefined && key !== null) {
                    this._selectedKeys.add(key);
                }
            });
        } else {
            this._selectedKeys.clear();
        }

        // 触发 state 更新
        this._selectedKeys = new Set(this._selectedKeys);

        this.emitSelectionChange();
    }

    handleSelectRow(row, e) {
        const checked = e.target.checked;
        const key = this.getRowKey(row);

        if (key === undefined || key === null) return;

        if (checked) {
            this._selectedKeys.add(key);
        } else {
            this._selectedKeys.delete(key);
        }

        this._selectedKeys = new Set(this._selectedKeys);

        this.emitSelectionChange();
    }

    emitSelectionChange() {
        const selectedRows = this.data.filter((row) => {
            const key = this.getRowKey(row);
            return key !== undefined && key !== null && this._selectedKeys.has(key);
        });

        Pe.emit(this, 'pe-select', {
            selectedKeys: [...this._selectedKeys],
            selectedRows,
        });
    }

    get isAllSelected() {
        if (!this.sortedData.length) return false;
        return this.sortedData.every((row) => {
            const key = this.getRowKey(row);
            return key !== undefined && key !== null && this._selectedKeys.has(key);
        });
    }

    get isIndeterminate() {
        if (!this._selectedKeys.size) return false;
        return !this.isAllSelected;
    }

    // ==================== 渲染 ====================

    renderSortIcon(col) {
        if (!col.sortable) return nothing;

        const isActive = this._sortKey === col.key;
        const ascClass = isActive && this._sortOrder === 'asc' ? 'active' : 'inactive';
        const descClass = isActive && this._sortOrder === 'desc' ? 'active' : 'inactive';

        return html`
            <span class="sort-icon">
            <span class=${ascClass}><pe-icon name="collapse"></pe-icon></span>
            <span class=${descClass} style="margin-top: -10px;"><pe-icon name="expand"></pe-icon></span>
        </span>
        `;
    }

    renderHeader() {
        return html`
            <thead>
            <tr>
                ${this.selectable
                        ? html`
                            <th style="width: 24px; text-align: center;">
                                <input
                                        type="checkbox"
                                        class="pe-checkbox"
                                        .checked=${this.isAllSelected}
                                        .indeterminate=${this.isIndeterminate}
                                        @change=${this.handleSelectAll}
                                />
                            </th>
                        `
                        : nothing}
                ${this.columns.map(
                        (col) => html`
                            <th
                                    class=${col.sortable ? 'sortable' : ''}
                                    style=${col.width ? `width: ${col.width}` : ''}
                                    @click=${() => this.handleSort(col)}
                            >
                                ${col.title}
                                ${this.renderSortIcon(col)}
                            </th>
                        `
                )}
            </tr>
            </thead>
        `;
    }

    renderCell(row, col, index) {
        const value = row[col.key];

        // 如果列定义了 render 函数，优先使用
        if (typeof col.render === 'function') {
            return col.render(value, row, index);
        }

        return value ?? '';
    }

    renderBody() {
        const rows = this.sortedData;

        if (!rows.length && !this.loading) {
            return html`
                <tbody>
                <tr>
                    <td colspan=${this.columns.length + (this.selectable ? 1 : 0)}>
                        <div class="pe-table-empty">${this.emptyText}</div>
                    </td>
                </tr>
                </tbody>
            `;
        }

        return html`
            <tbody>
            ${repeat(
                    rows,
                    (row) => {
                        const key = this.getRowKey(row);
                        // 兜底：没有 key 时用对象引用/id，避免 repeat 警告
                        return key ?? row;
                    },
                    (row, rowIndex) => {
                        const key = this.getRowKey(row);
                        const isSelected = key != null && this._selectedKeys.has(key);

                        return html`
                            <tr class=${isSelected ? 'selected' : ''}>
                                ${this.selectable
                                        ? html`
                                            <td style="text-align: center;">
                                                <input
                                                        type="checkbox"
                                                        class="pe-checkbox"
                                                        .checked=${isSelected}
                                                        @change=${(e) => this.handleSelectRow(row, e)}
                                                />
                                            </td>
                                        `
                                        : nothing}
                                ${this.columns.map(
                                        (col) => html`
                                            <td>${this.renderCell(row, col, rowIndex)}</td>
                                        `
                                )}
                            </tr>
                        `;
                    }
            )}
            </tbody>
        `;
    }

    render() {
        const wrapperClass = this.loading
            ? 'pe-table-wrapper pe-table-loading'
            : 'pe-table-wrapper';

        return html`
            <div class=${wrapperClass}>
                <div class="pe-table-scroll">
                    <table>
                        ${this.renderHeader()}
                        ${this.renderBody()}
                    </table>
                </div>
            </div>

            ${this.selectable && this._selectedKeys.size
                    ? html`
                        <div class="pe-table-footer">
                            <span>已选择 ${this._selectedKeys.size} 项</span>
                            <pe-button
                                    size="sm"
                                    @pe-click=${() => {
                                        this.clearSelection()
                                    }}
                            >
                                清空选择
                            </pe-button>
                        </div>
                    `
                    : nothing}
        `;
    }
}

Pe.define('pe-table', PeTable);