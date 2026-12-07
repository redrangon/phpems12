// components/base/pe-textarea.js
//
// 多行文本输入。带 label / help / error-message。
// 校验由 pe-form 负责，本组件只渲染 error-message。

import {html, css} from 'lit';

let _uid = 0;
const nextId = () => `pe-textarea-${++_uid}`;

const DEFAULT_LABEL_WIDTH = '80px';

class PeTextarea extends Pe.LitElement {
    static properties = {
        value: {type: String},
        placeholder: {type: String},
        disabled: {type: Boolean, reflect: true},
        required: {type: Boolean, reflect: true},
        readonly: {type: Boolean, reflect: true},
        name: {type: String},

        // textarea 特有
        rows: {type: Number},
        maxlength: {type: Number},
        minlength: {type: Number},
        resize: {type: String},        // none | both | horizontal | vertical
        autoResize: {type: Boolean, attribute: 'auto-resize'},
        maxRows: {type: Number, attribute: 'max-rows'},
        minRows: {type: Number, attribute: 'min-rows'},

        // label / 错误
        label: {type: String},
        labelPosition: {type: String, reflect: true, attribute: 'label-position'},
        labelWidth: {type: String, attribute: 'label-width'},
        help: {type: String},
        error: {type: String},

        // 校验规则
        rules: {type: String},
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

            --pe-textarea-label-width: auto;
            --pe-textarea-control-height: auto;
        }

        :host([label-position='left']) {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-textarea-label {
            display: inline-flex;
            align-items: center;
            min-height: 36px;
            margin-bottom: 4px;
            color: var(--pe-text-color, #1f2937);
            font-size: var(--pe-font-size, 14px);
            line-height: 1.4;
            cursor: default;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-textarea-label {
            flex: 0 0 var(--pe-textarea-label-width, auto);
            width: var(--pe-textarea-label-width, auto);
            max-width: var(--pe-textarea-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .pe-textarea-label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
            flex-shrink: 0;
        }

        .pe-textarea-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        textarea {
            width: 100%;
            box-sizing: border-box;
            font-family: inherit;
            font-size: inherit;
            line-height: 1.5;
            padding: var(--pe-spacing-sm, 8px) var(--pe-spacing-md, 12px);
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            background: var(--pe-bg-color, #fff);
            color: var(--pe-text-color, #1f2937);
            transition: border-color var(--pe-transition, 0.2s),
            box-shadow var(--pe-transition, 0.2s);
            outline: none;
            display: block;
        }

        textarea:focus {
            border-color: var(--pe-color-primary, #4f46e5);
            box-shadow: 0 0 0 3px var(--pe-color-primary-light, #eef2ff);
        }

        textarea:disabled {
            background: var(--pe-bg-active, #f3f4f6);
            color: var(--pe-text-disabled, #9ca3af);
            cursor: not-allowed;
        }

        textarea[readonly] {
            background: var(--pe-bg-active, #f3f4f6);
            cursor: default;
        }

        :host([error-message]) textarea {
            border-color: var(--pe-color-danger, #ef4444);
        }

        /* auto-resize 时隐藏滚动条，避免抖动 */

        :host([auto-resize]) textarea {
            resize: none;
            overflow-y: hidden;
        }

        /* resize 属性控制 */

        :host([resize='none']) textarea {
            resize: none;
        }

        :host([resize='both']) textarea {
            resize: both;
        }

        :host([resize='horizontal']) textarea {
            resize: horizontal;
        }

        :host([resize='vertical']) textarea {
            resize: vertical;
        }

        .pe-textarea-msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-textarea-msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }

        /* 字数统计 */

        .pe-textarea-counter {
            margin-top: 4px;
            font-size: 12px;
            color: var(--pe-text-secondary, #6b7280);
            text-align: right;
        }

        .pe-textarea-counter.is-over {
            color: var(--pe-color-danger, #ef4444);
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.placeholder = '';
        this.disabled = false;
        this.required = false;
        this.readonly = false;
        this.name = '';

        this.rows = 3;
        this.maxlength = undefined;
        this.minlength = undefined;
        this.resize = 'vertical';
        this.autoResize = false;
        this.maxRows = undefined;
        this.minRows = undefined;

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';
        this.rules = '';

        this._textareaId = nextId();
    }

    firstUpdated() {
        if (this.autoResize) {
            this._adjustHeight();
        }
    }

    updated(changed) {
        if (changed.has('labelWidth') || changed.has('labelPosition')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-textarea-label-width', this.labelWidth);
            } else if (this.labelPosition === 'left') {
                this.style.setProperty('--pe-textarea-label-width', DEFAULT_LABEL_WIDTH);
            } else {
                this.style.removeProperty('--pe-textarea-label-width');
            }
        }

        if (changed.has('value') && this.autoResize) {
            this._adjustHeight();
        }
    }

    /**
     * auto-resize：根据内容调整高度。
     */
    _adjustHeight() {
        const ta = this.renderRoot.querySelector('textarea');
        if (!ta) return;

        const style = getComputedStyle(ta);
        const lineHeight = parseFloat(style.lineHeight) || 20;
        const paddingTop = parseFloat(style.paddingTop) || 0;
        const paddingBottom = parseFloat(style.paddingBottom) || 0;
        const borderTop = parseFloat(style.borderTopWidth) || 0;
        const borderBottom = parseFloat(style.borderBottomWidth) || 0;

        const minRows = this.minRows || this.rows || 1;
        const maxRows = this.maxRows || Infinity;

        // 先重置高度，才能正确测量 scrollHeight
        ta.style.height = 'auto';
        const contentHeight = ta.scrollHeight;

        const minHeight = minRows * lineHeight + paddingTop + paddingBottom + borderTop + borderBottom;
        const maxHeight = maxRows === Infinity
            ? Infinity
            : maxRows * lineHeight + paddingTop + paddingBottom + borderTop + borderBottom;

        const target = Math.min(Math.max(contentHeight, minHeight), maxHeight);
        ta.style.height = `${target}px`;
        ta.style.overflowY = contentHeight > maxHeight ? 'auto' : 'hidden';
    }

    handleInput(e) {
        this.value = e.target.value;
        if (this.autoResize) this._adjustHeight();
        Pe.emit(this, 'pe-input', {
            name: this.name,
            value: this.value,
        });
    }

    handleChange() {
        Pe.emit(this, 'pe-change', {
            name: this.name,
            value: this.value,
        });
    }

    focus() {
        this.renderRoot.querySelector('textarea')?.focus();
    }

    blur() {
        this.renderRoot.querySelector('textarea')?.blur();
    }

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label
                    class="pe-textarea-label ${this.required ? 'is-required' : ''}"
                    for=${this._textareaId}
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
            <div class="pe-textarea-msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    renderCounter() {
        if (this.maxlength === undefined) return null;
        const len = (this.value || '').length;
        const over = len > this.maxlength;
        return html`
            <div class="pe-textarea-counter ${over ? 'is-over' : ''}">
                ${len} / ${this.maxlength}
            </div>
        `;
    }

    render() {
        return html`
            ${this.renderLabel()}
            <div class="pe-textarea-field">
        <textarea
                id=${this._textareaId}
                name=${this.name}
                placeholder=${this.placeholder}
                .value=${this.value}
                ?disabled=${this.disabled}
                ?required=${this.required}
                ?readonly=${this.readonly}
                rows=${this.rows}
                maxlength=${this.maxlength ?? ''}
                minlength=${this.minlength ?? ''}
                @input=${this.handleInput}
                @change=${this.handleChange}
        ></textarea>
                ${this.renderCounter()}
                ${this.renderMessage()}
            </div>
        `;
    }
}

Pe.define('pe-textarea', PeTextarea);