// components/base/pe-input.js

import {html, css} from 'lit';

let _uid = 0;
const nextId = () => `pe-input-${++_uid}`;

class PeInput extends Pe.LitElement {
    static properties = {
        type: {type: String},
        placeholder: {type: String},
        value: {type: String},
        disabled: {type: Boolean, reflect: true},
        required: {type: Boolean, reflect: true},
        name: {type: String},
        autocomplete: {type: String},

        label: { type: String },
        labelPosition: { type: String, reflect: true, attribute: 'label-position' },
        labelWidth: { type: String, attribute: 'label-width' },
        help: { type: String },
        error: { type: String },
        rules: { type: String },
    };

    static styles = css`
        :host {
            display: inline-flex;
            flex-direction: column;
            width: 100%;
            box-sizing: border-box;
            font-family: var(--pe-font-family, sans-serif);
            font-size: var(--pe-font-size, 14px);
            color: var(--pe-text-color, #1f2937);
            --pe-input-control-height: 42px;
        }

        /* label 在左：整体横向排列 */

        :host([label-position='left']) {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-input-label {
            display: inline-flex;
            align-items: center;
            min-height: var(--pe-input-control-height, 42px);
            margin-bottom: 4px;
            color: var(--pe-text-color, #1f2937);
            font-size: var(--pe-font-size, 14px);
            line-height: 42px;
            cursor: default;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-input-label {
            flex: 0 0 var(--pe-input-label-width, auto);
            width: var(--pe-input-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
        }

        .pe-input-label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
        }

        .pe-input-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        input {
            width: 100%;
            box-sizing: border-box;
            font-family: inherit;
            font-size: inherit;
            height: var(--pe-input-control-height, 42px);
            padding: var(--pe-input-control-padding, 20px var(--pe-spacing-md, 12px));
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            background: var(--pe-bg-color, #fff);
            color: var(--pe-text-color, #1f2937);
            transition: border-color var(--pe-transition, 0.2s),
            box-shadow var(--pe-transition, 0.2s);
        }

        input:focus {
            outline: none;
            border-color: var(--pe-color-primary, #4f46e5);
            box-shadow: 0 0 0 3px var(--pe-color-primary-light, #eef2ff);
        }

        input:disabled {
            background: var(--pe-bg-active, #f3f4f6);
            color: var(--pe-text-disabled, #9ca3af);
            cursor: not-allowed;
        }

        :host([error]) input {
            border-color: var(--pe-color-danger, #ef4444);
        }

        .pe-input-msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-input-msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }
    `;

    constructor() {
        super();
        this.type = 'text';
        this.placeholder = '';
        this.value = '';
        this.disabled = false;
        this.required = false;
        this.name = '';
        this.autocomplete = '';

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';
        this.rules = '';

        this._inputId = nextId();
    }

    /**
     * labelWidth 变化时同步到 host 的 CSS 变量。
     * updated 在首次渲染后也会执行，覆盖 firstUpdated 的场景。
     */
    updated(changed) {
        if (changed.has('labelWidth')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-input-label-width', this.labelWidth);
            } else {
                this.style.removeProperty('--pe-input-label-width');
            }
        }
    }

    handleInput(e) {
        this.value = e.target.value;

        Pe.emit(this, 'pe-input', {
            name: this.name,
            value: this.value,
        });
    }

    handleBlur(e) {
        // 当前输入框的值
        const value = e.target.value;

        // 也可以直接用组件的响应式属性（两者此时应一致）
        // const value = this.value;

        Pe.emit(this, 'pe-blur', {
            name: this.name,
            value: value,
        });
    }

    handleChange() {
        Pe.emit(this, 'pe-change', {
            name: this.name,
            value: this.value,
        });
    }

    focus() {
        this.renderRoot.querySelector('input')?.focus();
    }

    blur() {
        this.renderRoot.querySelector('input')?.blur();
    }

    renderLabel() {
        if (!this.label) return null;

        return html`
            <label
                    class="pe-input-label ${this.required ? 'is-required' : ''}"
                    for=${this._inputId}
                    @click=${() => this.focus()}
            >
                ${this.label}
            </label>
        `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;

        return html`
            <div class="pe-input-msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    render() {
        return html`
            ${this.renderLabel()}

            <div class="pe-input-field">
                <input
                        id=${this._inputId}
                        type=${this.type}
                        placeholder=${this.placeholder}
                        .value=${this.value}
                        ?disabled=${this.disabled}
                        ?required=${this.required}
                        name=${this.name}
                        autocomplete=${this.autocomplete}
                        @input=${this.handleInput}
                        @change=${this.handleChange}
                        @blur=${this.handleBlur}
                />
                ${this.renderMessage()}
            </div>
        `;
    }
}

Pe.define('pe-input', PeInput);