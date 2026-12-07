// components/phone/pe-phone-pagination.js
// 手机端分页：桌面 pe-pagination 的手机形态，默认只提供“加载更多/没有更多”交互。
// 页面通过 pe-load-more 事件追加数据，不需要渲染页码和跳页控件。

import {html, css} from 'lit';

class PePhonePagination extends Pe.LitElement {
    static properties = {
        current: {type: Number, reflect: true},
        pageSize: {type: Number, reflect: true},
        total: {type: Number, reflect: true},
        loading: {type: Boolean, reflect: true},
        finished: {type: Boolean, reflect: true},
        text: {type: String},
        loadingText: {type: String, attribute: 'loading-text'},
        finishedText: {type: String, attribute: 'finished-text'},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            padding: 14px 12px;
            box-sizing: border-box;
            font-family: var(--pe-font-family, sans-serif);
            text-align: center;
        }

        .pe-phone-pagination-more {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 6px;
            min-width: 150px;
            height: 38px;
            padding: 0 22px;
            border: 1px solid var(--pe-phone-pagination-border, #e2e8f0);
            border-radius: 999px;
            background: var(--pe-phone-pagination-bg, #ffffff);
            color: var(--pe-phone-pagination-color, #1677ff);
            font-family: inherit;
            font-size: 13px;
            cursor: pointer;
            box-sizing: border-box;
            -webkit-tap-highlight-color: transparent;
            transition: background-color 0.2s ease, border-color 0.2s ease;
        }

        .pe-phone-pagination-more:hover:not(:disabled) {
            background: var(--pe-phone-pagination-hover-bg, #f0f7ff);
            border-color: var(--pe-phone-pagination-hover-border, #91caff);
        }

        .pe-phone-pagination-more:disabled {
            color: var(--pe-phone-pagination-disabled-color, #9aa4b2);
            background: var(--pe-phone-pagination-disabled-bg, #f8fafc);
            border-color: var(--pe-phone-pagination-border, #e2e8f0);
            cursor: not-allowed;
        }

        .pe-phone-pagination-finished {
            display: inline-block;
            color: var(--pe-phone-pagination-finished-color, #9aa4b2);
            font-size: 12px;
            line-height: 38px;
        }

        .pe-phone-pagination-spinner {
            width: 13px;
            height: 13px;
            border: 2px solid currentColor;
            border-top-color: transparent;
            border-radius: 50%;
            animation: pe-phone-pagination-spin 0.7s linear infinite;
        }

        @keyframes pe-phone-pagination-spin {
            to {
                transform: rotate(360deg);
            }
        }
    `;

    constructor() {
        super();
        this.current = 1;
        this.pageSize = 10;
        this.total = 0;
        this.loading = false;
        this.finished = false;
        this.text = '加载更多';
        this.loadingText = '加载中...';
        this.finishedText = '没有更多了';
    }

    get _isFinished() {
        if (this.finished) return true;
        const total = Math.max(0, Number(this.total) || 0);
        const pageSize = Math.max(1, Number(this.pageSize) || 1);
        const current = Math.max(1, Number(this.current) || 1);
        return total > 0 && current * pageSize >= total;
    }

    _loadMore() {
        if (this.loading || this._isFinished) return;

        this.dispatchEvent(new CustomEvent('pe-load-more', {
            bubbles: true,
            composed: true,
            detail: {
                current: this.current,
                pageSize: this.pageSize,
                total: this.total,
                next: this.current + 1,
            },
        }));
    }

    render() {
        if (this._isFinished && !this.loading) {
            return html`
                <span class="pe-phone-pagination-finished">${this.finishedText}</span>
            `;
        }

        return html`
            <button
                class="pe-phone-pagination-more"
                type="button"
                ?disabled=${this.loading}
                @click=${this._loadMore}
            >
                ${this.loading ? html`
                    <span class="pe-phone-pagination-spinner"></span>
                    <span>${this.loadingText}</span>
                ` : html`
                    <span>${this.text}</span>
                `}
            </button>
        `;
    }
}

Pe.define('pe-phone-pagination', PePhonePagination);
