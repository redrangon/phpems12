// components/pe-checkbox.js
import {html, css} from 'lit';

class PeCheckbox extends Pe.LitElement {
    static properties = {
        checked: {type: Boolean, reflect: true},
        value: {type: String},
        indeterminate: {type: Boolean, reflect: true},
        label: {type: String},
        disabled: {type: Boolean, reflect: true},
        name: {type: String},
    };

    static styles = css`
        :host {
            display: inline-flex;
            align-items: center;
            min-height: 24px;
            line-height: 24px;
            font-size: 14px;
            color: #374151;
        }

        :host([disabled]) {
            cursor: not-allowed;
            opacity: 0.6;
        }

        .pe-checkbox-control {
            display: inline-flex;
            align-items: center;
            min-height: 24px;
            line-height: 24px;
            cursor: pointer;
            user-select: none;
        }

        :host([disabled]) .pe-checkbox-control {
            cursor: not-allowed;
        }

        input[type='checkbox'] {
            position: absolute;
            opacity: 0;
            width: 0;
            height: 0;
            pointer-events: none;
        }

        .pe-checkbox-box {
            width: 16px;
            height: 16px;
            border: 1px solid #d1d5db;
            border-radius: 4px;
            margin-right: 6px;
            display: flex;
            align-items: center;
            justify-content: center;
            transition: all 0.2s;
            background: #fff;
            flex-shrink: 0;
            box-sizing: border-box;
        }

        :host([checked]) .pe-checkbox-box {
            background-color: var(--pe-color-primary, #3b82f6);
            border-color: var(--pe-color-primary, #3b82f6);
        }

        :host([disabled]) .pe-checkbox-box {
            background-color: #e5e7eb;
            border-color: #e5e7eb;
        }

        .pe-checkbox-icon {
            width: 12px;
            height: 12px;
            fill: none;
            stroke: #fff;
            stroke-width: 2;
            stroke-linecap: round;
            stroke-linejoin: round;
            opacity: 0;
            transform: scale(0.5);
            transition: all 0.2s;
        }

        :host([checked]) .pe-checkbox-icon {
            opacity: 1;
            transform: scale(1);
        }

        :host([indeterminate]) .pe-checkbox-box::after {
            content: '';
            width: 8px;
            height: 2px;
            background: #fff;
            border-radius: 1px;
        }

        :host([indeterminate]) .pe-checkbox-icon {
            display: none;
        }

        .pe-checkbox-text {
            line-height: 24px;
        }
    `;

    constructor() {
        super();
        this.checked = false;
        this.value = '';
        this.indeterminate = false;
        this.label = '';
        this.disabled = false;
        this.name = '';
    }

    get group() {
        return this.closest('pe-checkbox-group');
    }

    _onChange(e) {
        if (this.disabled) return;
        if (this.group && this.group.disabled) return;

        this.checked = e.target.checked;
        if (this.indeterminate) this.indeterminate = false;

        this._emit('pe-change', {
            name: this.name,
            value: this.value,
            checked: this.checked,
        });
    }

    _emit(type, detail) {
        if (window.Pe && typeof window.Pe.emit === 'function') {
            window.Pe.emit(this, type, detail);
            return;
        }
        this.dispatchEvent(new CustomEvent(type, {
            detail,
            bubbles: true,
            composed: true,
        }));
    }

    render() {
        return html`
            <label class="pe-checkbox-control">
                <input
                        type="checkbox"
                        .checked=${this.checked}
                        ?disabled=${this.disabled}
                        name=${this.name || ''}
                        value=${this.value || 'on'}
                        @change=${this._onChange}
                />
                <span class="pe-checkbox-box">
          <svg class="pe-checkbox-icon" viewBox="0 0 24 24">
            <polyline points="20 6 9 17 4 12"></polyline>
          </svg>
        </span>
                <span class="pe-checkbox-text">
          ${this.label}
          <slot></slot>
        </span>
            </label>
        `;
    }
}

Pe.define('pe-checkbox', PeCheckbox);