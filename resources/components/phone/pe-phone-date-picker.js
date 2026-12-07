// components/phone/pe-phone-date-picker.js
// 手机端日期选择：保留系统原生 date picker（触屏体验最好），外层补手机表单样式。
// 事件 pe-change（detail: {value}）。

import {html, css} from 'lit';

class PePhoneDatePicker extends Pe.LitElement {
    static properties = {
        value: {type: String},
        label: {type: String},
        placeholder: {type: String},
        min: {type: String},
        max: {type: String},
        disabled: {type: Boolean, reflect: true},
        clearable: {type: Boolean, reflect: true},
        required: {type: Boolean, reflect: true},
        error: {type: String},
        name: {type: String},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
            font-size: 14px;
            color: var(--pe-text-color, #1f2937);
        }

        .pe-phone-date-wrap {
            display: flex;
            flex-direction: column;
            gap: 6px;
        }

        .pe-phone-date-label {
            color: var(--pe-text-color, #1f2937);
            font-size: 14px;
            line-height: 20px;
        }

        .pe-phone-date-label.required::after {
            content: '*';
            margin-left: 2px;
            color: var(--pe-color-danger, #ef4444);
        }

        .pe-phone-date-field {
            display: flex;
            align-items: center;
            gap: 8px;
            min-height: 44px;
            padding: 0 10px 0 12px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: 10px;
            background: var(--pe-bg-color, #fff);
            box-sizing: border-box;
        }

        :host([disabled]) .pe-phone-date-field {
            background: #f5f7fa;
            color: var(--pe-text-disabled, #c9cdd4);
        }

        :host([error]) .pe-phone-date-field {
            border-color: var(--pe-color-danger, #ef4444);
        }

        .pe-phone-date-field input {
            flex: 1;
            min-width: 0;
            height: 42px;
            border: 0;
            outline: 0;
            background: transparent;
            color: inherit;
            font: inherit;
            font-size: 15px;
            padding: 0;
        }

        .pe-phone-date-field input::-webkit-calendar-picker-indicator {
            cursor: pointer;
            opacity: 0.65;
        }

        .pe-phone-date-clear {
            width: 24px;
            height: 24px;
            border: 0;
            border-radius: 50%;
            background: #eef1f5;
            color: var(--pe-text-secondary, #8a94a6);
            font-size: 15px;
            line-height: 24px;
            cursor: pointer;
            padding: 0;
            flex: 0 0 auto;
        }

        .pe-phone-date-error {
            color: var(--pe-color-danger, #ef4444);
            font-size: 12px;
            line-height: 18px;
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.label = '';
        this.placeholder = '';
        this.min = '';
        this.max = '';
        this.disabled = false;
        this.clearable = false;
        this.required = false;
        this.error = '';
        this.name = '';
    }

    _handleChange(event) {
        this.value = event.target.value || '';
        Pe.emit(this, 'pe-change', {value: this.value});
    }

    _clear(event) {
        event.stopPropagation();
        if (this.disabled) return;
        this.value = '';
        Pe.emit(this, 'pe-change', {value: ''});
    }

    render() {
        return html`
            <div class="pe-phone-date-wrap">
                ${this.label ? html`<div class="pe-phone-date-label ${this.required ? 'required' : ''}">${this.label}</div>` : ''}
                <div class="pe-phone-date-field">
                    <input
                        type="date"
                        .value=${this.value}
                        placeholder=${this.placeholder}
                        min=${this.min || ''}
                        max=${this.max || ''}
                        name=${this.name || ''}
                        ?disabled=${this.disabled}
                        @change=${this._handleChange}
                    />
                    ${this.clearable && this.value ? html`
                        <button type="button" class="pe-phone-date-clear" @click=${this._clear}>×</button>
                    ` : ''}
                </div>
                ${this.error ? html`<div class="pe-phone-date-error">${this.error}</div>` : ''}
            </div>
        `;
    }
}

Pe.define('pe-phone-date-picker', PePhoneDatePicker);
