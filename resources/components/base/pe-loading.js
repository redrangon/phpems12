// components/base/pe-loading.js
import {html, css} from 'lit';

export class PeLoading extends Pe.LitElement {
    static properties = {
        loading: {type: Boolean, reflect: true},
        text: {type: String},
        fullscreen: {type: Boolean, reflect: true},
    };

    static styles = css`
        :host {
            display: inline-flex;
        }

        :host([fullscreen]) {
            display: block;
        }

        .pe-loading {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            color: var(--pe-text-color, #1f2937);
            font-size: 14px;
        }

        :host([fullscreen]) .pe-loading {
            position: fixed;
            inset: 0;
            align-items: center;
            justify-content: center;
            background: rgba(255, 255, 255, 0.75);
            z-index: 2000;
        }

        .pe-loading-spinner {
            width: 16px;
            height: 16px;
            border-radius: 50%;
            border: 2px solid currentColor;
            border-right-color: transparent;
            animation: pe-loading-spin 0.8s linear infinite;
        }

        @keyframes pe-loading-spin {
            to {
                transform: rotate(360deg);
            }
        }
    `;

    constructor() {
        super();
        this.loading = true;
        this.text = '';
        this.fullscreen = false;
    }

    render() {
        if (!this.loading) {
            return html`
                <slot name="content"></slot>`;
        }

        return html`
            <div class="pe-loading">
                <span class="pe-loading-spinner"></span>

                ${this.text
                        ? html`<span class="pe-loading-text">${this.text}</span>`
                        : ''}
            </div>
        `;
    }
}

Pe.define('pe-loading', PeLoading);