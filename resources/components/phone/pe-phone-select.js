// components/phone/pe-phone-select.js
// 手机端选择器：点击后在底部弹出 pe-phone-picker，支持单选/多选、清空、禁用。
// 选项约定与 base/pe-select 一致：{label, value, disabled}。
// 事件 pe-change（detail 为当前 value）。

import {html, css} from 'lit';
import './pe-phone-picker.js';

class PePhoneSelect extends Pe.LitElement {
    static properties = {
        value: {type: Array, attribute: false},
        options: {type: Array},
        multiple: {type: Boolean, reflect: true},
        disabled: {type: Boolean, reflect: true},
        clearable: {type: Boolean, reflect: true},
        placeholder: {type: String},
        title: {type: String},
        label: {type: String},
        help: {type: String},
        required: {type: Boolean, reflect: true},
        error: {type: String},

        _open: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
            font-size: 14px;
            color: var(--pe-text-color, #1f2937);
        }

        .pe-phone-select-wrap {
            display: flex;
            flex-direction: column;
            gap: 6px;
            width: 100%;
        }

        .pe-phone-select-label {
            color: var(--pe-text-color, #1f2937);
            font-size: 14px;
            line-height: 20px;
        }

        .pe-phone-select-label.required::after {
            content: '*';
            margin-left: 2px;
            color: var(--pe-color-danger, #ef4444);
        }

        .pe-phone-select-trigger {
            display: flex;
            align-items: center;
            gap: 8px;
            min-height: 44px;
            padding: 5px 12px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: 10px;
            background: var(--pe-bg-color, #fff);
            box-sizing: border-box;
            cursor: pointer;
            transition: border-color 0.2s ease;
        }

        .pe-phone-select-trigger:active {
            border-color: var(--pe-color-primary, #1677ff);
        }

        :host([disabled]) .pe-phone-select-trigger {
            background: #f5f7fa;
            color: var(--pe-text-disabled, #c9cdd4);
            cursor: not-allowed;
        }

        :host([error]) .pe-phone-select-trigger {
            border-color: var(--pe-color-danger, #ef4444);
        }

        .pe-phone-select-value {
            flex: 1;
            min-width: 0;
            display: flex;
            flex-wrap: wrap;
            gap: 6px;
            align-items: center;
        }

        .pe-phone-select-placeholder {
            color: var(--pe-text-placeholder, #a8b0bd);
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-phone-select-tag {
            display: inline-flex;
            align-items: center;
            gap: 4px;
            min-height: 26px;
            padding: 0 4px 0 8px;
            border-radius: 6px;
            background: var(--pe-phone-fill, #f2f5fa);
            color: var(--pe-text-color, #1f2937);
            font-size: 13px;
            box-sizing: border-box;
        }

        .pe-phone-select-tag-x {
            width: 18px;
            height: 18px;
            border: 0;
            border-radius: 4px;
            background: transparent;
            color: var(--pe-text-secondary, #8a94a6);
            font-size: 16px;
            line-height: 16px;
            cursor: pointer;
            padding: 0;
        }

        .pe-phone-select-arrow {
            flex: 0 0 auto;
            color: var(--pe-text-placeholder, #a8b0bd);
            font-size: 20px;
            line-height: 20px;
            transform: rotate(90deg);
        }

        .pe-phone-select-clear {
            flex: 0 0 auto;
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
        }

        .pe-phone-select-help {
            color: var(--pe-text-secondary, #8a94a6);
            font-size: 12px;
            line-height: 18px;
        }

        .pe-phone-select-error {
            color: var(--pe-color-danger, #ef4444);
            font-size: 12px;
            line-height: 18px;
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.options = [];
        this.multiple = false;
        this.disabled = false;
        this.clearable = false;
        this.placeholder = '请选择';
        this.title = '请选择';
        this.label = '';
        this.help = '';
        this.required = false;
        this.error = '';
        this._open = false;
    }

    _normalize(value) {
        return value === undefined || value === null ? '' : String(value);
    }

    _optionValue(option, index) {
        if (option && typeof option === 'object' && 'value' in option) return option.value;
        return option;
    }

    _optionLabel(option, index) {
        if (option && typeof option === 'object') return option.label ?? option.name ?? String(option.value ?? index);
        return String(option ?? '');
    }

    _selectedValues() {
        if (this.multiple) return Array.isArray(this.value) ? this.value : [];
        return this.value === '' || this.value === null || this.value === undefined ? [] : [this.value];
    }

    _selectedLabels() {
        const selected = this._selectedValues().map(v => this._normalize(v));
        return (this.options || []).map((option, index) => ({option, index}))
            .filter(({option, index}) => selected.includes(this._normalize(this._optionValue(option, index))))
            .map(({option, index}) => ({
                label: this._optionLabel(option, index),
                value: this._optionValue(option, index),
            }));
    }

    _pickerValue() {
        return this._selectedValues();
    }

    _openPicker() {
        if (this.disabled) return;
        this._open = true;
    }

    _onConfirm(event) {
        const raw = event.detail?.value;
        const next = this.multiple
            ? (Array.isArray(raw) ? raw : [raw]).filter(v => v !== null && v !== undefined)
            : (Array.isArray(raw) ? raw[0] : raw);
        this.value = this.multiple ? next : (next ?? '');
        this._open = false;
        Pe.emit(this, 'pe-change', this.value);
    }

    _onCancel() {
        this._open = false;
    }

    _clear(event) {
        event.stopPropagation();
        if (this.disabled) return;
        this.value = this.multiple ? [] : '';
        Pe.emit(this, 'pe-change', this.value);
    }

    _removeTag(event, value) {
        event.stopPropagation();
        if (this.disabled) return;
        if (this.multiple) {
            const next = this._selectedValues().filter(v => this._normalize(v) !== this._normalize(value));
            this.value = next;
        } else {
            this.value = '';
        }
        Pe.emit(this, 'pe-change', this.value);
    }

    render() {
        const labels = this._selectedLabels();
        const hasValue = labels.length > 0;
        return html`
            <div class="pe-phone-select-wrap">
                ${this.label ? html`<div class="pe-phone-select-label ${this.required ? 'required' : ''}">${this.label}</div>` : ''}
                <div class="pe-phone-select-trigger" @click=${this._openPicker}>
                    <div class="pe-phone-select-value">
                        ${hasValue ? (this.multiple ? labels.map(item => html`
                            <span class="pe-phone-select-tag">
                                <span>${item.label}</span>
                                <button type="button" class="pe-phone-select-tag-x" @click=${event => this._removeTag(event, item.value)}>×</button>
                            </span>
                        `) : html`<span>${labels[0].label}</span>`) : html`
                            <span class="pe-phone-select-placeholder">${this.placeholder}</span>
                        `}
                    </div>
                    ${this.clearable && hasValue ? html`
                        <button type="button" class="pe-phone-select-clear" @click=${this._clear}>×</button>
                    ` : html`<span class="pe-phone-select-arrow">›</span>`}
                </div>
                ${this.help ? html`<div class="pe-phone-select-help">${this.help}</div>` : ''}
                ${this.error ? html`<div class="pe-phone-select-error">${this.error}</div>` : ''}
            </div>

            <pe-phone-picker
                .open=${this._open}
                .title=${this.title}
                .columns=${[this.options || []]}
                .value=${this._pickerValue()}
                .multiple=${this.multiple}
                @pe-confirm=${this._onConfirm}
                @pe-cancel=${this._onCancel}
            ></pe-phone-picker>
        `;
    }
}

Pe.define('pe-phone-select', PePhoneSelect);
