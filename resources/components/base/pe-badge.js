// components/base/pe-badge.js
import {html, css} from 'lit';

export class PeBadge extends Pe.LitElement {
    static properties = {
        value: {type: String},
        max: {type: Number},
        dot: {type: Boolean, reflect: true},
        hidden: {type: Boolean, reflect: true},
    };

    static styles = css`
        :host {
            display: inline-flex;
            position: relative;
            vertical-align: middle;
        }

        .pe-badge {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            min-width: 18px;
            font-size: 12px;
            color: #fff;
            background: #134e4a;
            border-radius: 3px;
            box-sizing: border-box;
            white-space: nowrap;
        }

        :host([dot]) .pe-badge {
            min-width: 8px;
            width: 8px;
            height: 8px;
            padding: 0;
            font-size: 0;
        }

        :host([hidden]) .pe-badge {
            display: none;
        }

        .pe-badge-content {
            height: 18px;
            padding: 5px 10px;
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.max = 99;
        this.dot = false;
        this.hidden = false;
    }

    get displayValue() {
        if (this.dot) return '';

        const value = this.value;
        if (value === '' || value === null || value === undefined) {
            return '';
        }

        const num = Number(value);

        if (!Number.isNaN(num) && this.max && num > this.max) {
            return `${this.max}+`;
        }

        return String(value);
    }

    render() {
        return html`
            <slot></slot>

            <span class="pe-badge">
        ${this.dot
                ? ''
                : html`<span class="pe-badge-content">${this.displayValue}</span>`}
      </span>
        `;
    }
}

Pe.define('pe-badge', PeBadge);