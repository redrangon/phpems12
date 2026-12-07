// components/base/pe-pagination.js

import {html, css, nothing} from 'lit';

class PePagination extends Pe.LitElement {
    static properties = {
        current: {type: Number, reflect: true},
        pageSize: {type: Number, reflect: true},
        total: {type: Number, reflect: true},
        pageSizeOptions: {type: Array},
        showTotal: {type: Boolean, attribute: 'show-total'},
        showSizeChanger: {type: Boolean, attribute: 'show-size-changer'},
        showQuickJumper: {type: Boolean, attribute: 'show-quick-jumper'},
        disabled: {type: Boolean, reflect: true},

        // 内部状态
        _jumpValue: {state: true},
    };

    static styles = css`
        :host {
            display: flex;
            align-items: center;
            flex-wrap: wrap;
            gap: var(--pe-spacing-md, 12px);
            font-family: var(--pe-font-family,"Microsoft YaHei", sans-serif),serif;
            font-size: var(--pe-font-size, 14px);
            color: var(--pe-text-color, #1f2937);
            justify-content:end;
        }

        .pe-pagination-total {
            color: var(--pe-text-secondary, #6b7280);
            white-space: nowrap;
        }

        .pe-pagination-list {
            display: flex;
            align-items: center;
            gap: 4px;
        }

        .pe-pagination-item,
        .pe-pagination-prev,
        .pe-pagination-next {
            min-width: 32px;
            height: 32px;
            padding: 0 8px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            background: var(--pe-bg-color, #fff);
            color: var(--pe-text-color, #1f2937);
            cursor: pointer;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            user-select: none;
            transition: all 0.15s ease;
        }

        .pe-pagination-item:hover:not(.active):not(:disabled),
        .pe-pagination-prev:hover:not(:disabled),
        .pe-pagination-next:hover:not(:disabled) {
            color: var(--pe-color-primary, #02756e);
            border-color: var(--pe-color-primary, #02756e);
        }

        .pe-pagination-item.active {
            background: var(--pe-color-primary, #02756e);
            border-color: var(--pe-color-primary, #02756e);
            color: #fff;
            cursor: default;
        }

        .pe-pagination-prev:disabled,
        .pe-pagination-next:disabled,
        .pe-pagination-item:disabled {
            color: var(--pe-text-disabled, #d1d5db);
            border-color: var(--pe-border-color, #e5e7eb);
            background: var(--pe-bg-disabled, #f9fafb);
            cursor: not-allowed;
        }

        .pe-pagination-ellipsis {
            min-width: 32px;
            height: 32px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            color: var(--pe-text-secondary, #6b7280);
            user-select: none;
        }

        .pe-pagination-size {
            display: inline-flex;
            align-items: center;
            gap: 6px;
        }

        .pe-pagination-size select {
            height: 32px;
            padding: 0 8px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            background: var(--pe-bg-color, #fff);
            color: var(--pe-text-color, #1f2937);
            cursor: pointer;
        }

        .pe-pagination-jumper {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-pagination-jumper input {
            width: 52px;
            height: 32px;
            padding: 0 8px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            text-align: center;
            color: var(--pe-text-color, #1f2937);
            background: var(--pe-bg-color, #fff);
        }

        .pe-pagination-jumper input:focus {
            outline: none;
            border-color: var(--pe-color-primary, #02756e);
        }
    `;

    constructor() {
        super();

        this.current = 1;
        this.pageSize = 10;
        this.total = 0;

        this.pageSizeOptions = [10, 20, 50, 100];
        this.showTotal = true;
        this.showSizeChanger = false;
        this.showQuickJumper = false;
        this.disabled = false;

        this._jumpValue = '';
    }

    get totalPages() {
        const total = Math.max(0, Number(this.total) || 0);
        const pageSize = Math.max(1, Number(this.pageSize) || 1);

        return Math.max(1, Math.ceil(total / pageSize));
    }

    get safeCurrent() {
        const current = Math.max(1, Number(this.current) || 1);
        return Math.min(current, this.totalPages);
    }

    // ==================== 事件 ====================

    changePage(page) {
        if (this.disabled) return;

        const target = Math.max(1, Math.min(page, this.totalPages));

        if (target === this.safeCurrent) return;

        this.current = target;

        Pe.emit(this, 'pe-change', {
            current: this.current,
            pageSize: this.pageSize,
        });
    }

    handleSizeChange(e) {
        if (this.disabled) return;

        const size = Number(e.target.value);

        if (!size || size === this.pageSize) return;

        this.pageSize = size;

        // 切换每页条数后，回到第一页，避免越界
        this.current = 1;

        Pe.emit(this, 'pe-change', {
            current: 1,
            pageSize: size,
        });
    }

    handleJumpKeydown(e) {
        if (e.key === 'Enter') {
            this.jumpToPage();
        }
    }

    jumpToPage() {
        const page = Number(this._jumpValue);

        if (!Number.isFinite(page)) {
            this._jumpValue = '';
            return;
        }

        this.changePage(page);
        this._jumpValue = '';
    }

    // ==================== 页码计算 ====================

    getPageNumbers() {
        const total = this.totalPages;
        const current = this.safeCurrent;

        if (total <= 7) {
            return Array.from({length: total}, (_, i) => i + 1);
        }

        const pages = new Set([1, total, current]);

        for (let i = current - 1; i <= current + 1; i += 1) {
            if (i > 1 && i < total) {
                pages.add(i);
            }
        }

        const sorted = [...pages].sort((a, b) => a - b);
        const result = [];

        for (let i = 0; i < sorted.length; i += 1) {
            const page = sorted[i];

            if (i > 0 && page - sorted[i - 1] > 1) {
                result.push('left-ellipsis');
            }

            result.push(page);

            if (
                i < sorted.length - 1 &&
                sorted[i + 1] - page > 1
            ) {
                result.push('right-ellipsis');
            }
        }

        return result;
    }

    // ==================== 渲染 ====================

    renderTotal() {
        if (!this.showTotal) return nothing;

        return html`
            <span class="pe-pagination-total">
        共 ${this.total} 条
      </span>
        `;
    }

    renderPrev() {
        return html`
            <button
                    type="button"
                    class="pe-pagination-prev"
                    ?disabled=${this.disabled || this.safeCurrent <= 1}
                    @click=${() => this.changePage(this.safeCurrent - 1)}
            >
                ‹
            </button>
        `;
    }

    renderNext() {
        return html`
            <button
                    type="button"
                    class="pe-pagination-next"
                    ?disabled=${this.disabled || this.safeCurrent >= this.totalPages}
                    @click=${() => this.changePage(this.safeCurrent + 1)}
            >
                ›
            </button>
        `;
    }

    renderPageItem(pageOrEllipsis) {
        if (pageOrEllipsis === 'left-ellipsis' || pageOrEllipsis === 'right-ellipsis') {
            return html`
                <span class="pe-pagination-ellipsis">…</span>
            `;
        }

        const page = pageOrEllipsis;
        const active = page === this.safeCurrent;

        return html`
            <button
                    type="button"
                    class="pe-pagination-item ${active ? 'active' : ''}"
                    ?disabled=${this.disabled}
                    @click=${() => this.changePage(page)}
            >
                ${page}
            </button>
        `;
    }

    renderSizeChanger() {
        if (!this.showSizeChanger) return nothing;

        return html`
            <span class="pe-pagination-size">
        <select
                .value=${String(this.pageSize)}
                ?disabled=${this.disabled}
                @change=${this.handleSizeChange}
        >
          ${this.pageSizeOptions.map(
                  (size) => html`
                      <option value=${size} ?selected=${size === this.pageSize}>
                          ${size} 条/页
                      </option>
                  `
          )}
        </select>
      </span>
        `;
    }

    renderJumper() {
        if (!this.showQuickJumper) return nothing;

        return html`
            <span class="pe-pagination-jumper">
        前往
        <input
                type="text"
                inputmode="numeric"
                .value=${this._jumpValue}
                ?disabled=${this.disabled}
                @input=${(e) => (this._jumpValue = e.target.value)}
                @keydown=${this.handleJumpKeydown}
        />
        页
      </span>
        `;
    }

    render() {
        const pages = this.getPageNumbers();

        return html`
            ${this.renderTotal()}

            <div class="pe-pagination-list">
                ${this.renderPrev()}
                ${pages.map((page) => this.renderPageItem(page))}
                ${this.renderNext()}
            </div>

            ${this.renderSizeChanger()}
            ${this.renderJumper()}
        `;
    }
}

Pe.define('pe-pagination', PePagination);