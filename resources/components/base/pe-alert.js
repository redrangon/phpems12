// components/base/pe-alert.js
import {html, css} from 'lit';

export class PeAlert extends Pe.LitElement {
    static properties = {
        type: {type: String, reflect: true},
        title: {type: String},
        closable: {type: Boolean, reflect: true},
        showIcon: {type: Boolean, attribute: 'show-icon'},
    };

    static styles = css`
        :host {
            display: block;
        }

        .pe-alert {
            display: flex;
            align-items: flex-start;
            gap: 10px;
            padding: 12px 16px;
            border-radius: var(--pe-border-radius, 6px);
            border: 1px solid var(--pe-border-color, #e5e7eb);
            background: #f9fafb;
            color: var(--pe-text-color, #1f2937);
            font-size: 14px;
            line-height: 1.6;
        }

        :host([type='info']) .pe-alert {
            background: #eff6ff;
            border-color: #bfdbfe;
            color: #1d4ed8;
        }

        :host([type='success']) .pe-alert {
            background: #f0fdf4;
            border-color: #bbf7d0;
            color: #15803d;
        }

        :host([type='warning']) .pe-alert {
            background: #fffbeb;
            border-color: #fde68a;
            color: #b45309;
        }

        :host([type='danger']) .pe-alert {
            background: #fef2f2;
            border-color: #fecaca;
            color: #b91c1c;
        }

        .pe-alert-icon {
            flex-shrink: 0;
            font-weight: 600;
        }

        .pe-alert-body {
            flex: 1;
            min-width: 0;
        }

        .pe-alert-title {
            font-weight: 600;
            margin-bottom: 4px;
        }

        .pe-alert-close {
            border: none;
            background: transparent;
            color: inherit;
            opacity: 0.7;
            cursor: pointer;
            padding: 0 4px;
            font-size: 16px;
            line-height: 1;
        }

        .pe-alert-close:hover {
            opacity: 1;
        }
    `;

    constructor() {
        super();
        this.type = 'info';
        this.title = '';
        this.closable = false;
        this.showIcon = true;
    }

    get iconText() {
        switch (this.type) {
            case 'success':
                return '✓';
            case 'warning':
                return '!';
            case 'danger':
                return '×';
            case 'info':
            default:
                return 'i';
        }
    }

    handleClose() {
        this.dispatchEvent(
            new CustomEvent('pe-close', {
                bubbles: true,
                composed: true,
            })
        );
    }

    render() {
        return html`
            <div class="pe-alert">
                ${this.showIcon
                        ? html`<span class="pe-alert-icon">${this.iconText}</span>`
                        : ''}

                <div class="pe-alert-body">
                    ${this.title
                            ? html`
                                <div class="pe-alert-title">${this.title}</div>`
                            : ''}

                    <slot></slot>
                </div>

                ${this.closable
                        ? html`
                            <button
                                    type="button"
                                    class="pe-alert-close"
                                    @click=${this.handleClose}
                            >
                                ×
                            </button>
                        `
                        : ''}
            </div>
        `;
    }
}

Pe.define('pe-alert', PeAlert);