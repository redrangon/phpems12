// components/base/pe-button.js

import {html, css} from 'lit';

class PeButton extends Pe.LitElement {
    static properties = {
        type: {type: String, reflect: true},
        size: {type: String, reflect: true},
        disabled: {type: Boolean, reflect: true},
        loading: {type: Boolean, reflect: true},
        // 块级按钮：撑满父容器宽度，用于侧栏购买、表单提交等场景
        block: {type: Boolean, reflect: true},
    };

    static styles = css`
        :host {
            display: inline-block;
        }

        :host([block]) {
            display: block;
            width: 100%;
        }

        button {
            font-family: var(--pe-font-family, sans-serif);
            font-size: var(--pe-font-size, 14px);
            font-weight: var(--pe-font-weight, normal);
            padding: var(--pe-spacing-sm, 8px) var(--pe-spacing-lg, 16px);
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            /* --pe-button-bg / --pe-button-bg-hover 为可选定制钩子（如渐变背景），
               未设置时回退到原有取值，对既有页面零影响 */
            background: var(--pe-button-bg, var(--pe-bg-color, #fff));
            color: var(--pe-text-color, #1f2937);
            cursor: pointer;
            transition: all var(--pe-transition, 0.2s);
            display: inline-flex;
            align-items: center;
            gap: 6px;
        }

        /* 块级模式：内部按钮同步撑满 */
        :host([block]) button {
            width: 100%;
            justify-content: center;
        }

        button:hover:not([disabled]) {
            background: var(--pe-button-bg-hover, var(--pe-bg-hover, #f9fafb));
        }

        :host([type='primary']) button {
            background: var(--pe-button-bg, var(--pe-color-primary, #4f46e5));
            color: #fff;
            border-color: var(--pe-color-primary, #4f46e5);
        }

        :host([type='primary']) button:hover:not([disabled]) {
            background: var(--pe-button-bg-hover, var(--pe-color-primary-hover, #4338ca));
        }

        :host([type='danger']) button {
            background: var(--pe-color-danger, #dc2626);
            color: #fff;
            border-color: var(--pe-color-danger, #dc2626);
        }

        :host([size='sm']) button {
            font-size: var(--pe-font-size-sm, 12px);
            padding: var(--pe-spacing-xs, 4px) var(--pe-spacing-sm, 8px);
        }

        :host([size='lg']) button {
            font-size: var(--pe-font-size-lg, 16px);
            padding: var(--pe-spacing-md, 12px) var(--pe-spacing-xl, 24px);
        }

        button[disabled] {
            opacity: 0.5;
            cursor: not-allowed;
        }

        .spinner {
            width: 14px;
            height: 14px;
            border: 2px solid currentColor;
            border-top-color: transparent;
            border-radius: 50%;
            animation: spin 0.6s linear infinite;
        }

        @keyframes spin {
            to {
                transform: rotate(360deg);
            }
        }
    `;

    constructor() {
        super();
        this.type = '';
        this.size = '';
        this.disabled = false;
        this.loading = false;
        this.block = false;
    }

    handleClick() {
        if (this.disabled || this.loading) return;

        Pe.emit(this, 'pe-click');
    }

    render() {
        return html`
            <button
                    ?disabled=${this.disabled || this.loading}
                    @click=${this.handleClick}
            >
                ${this.loading ? html`<span class="spinner"></span>` : ''}
                <slot></slot>
            </button>
        `;
    }
}

Pe.define('pe-button', PeButton);