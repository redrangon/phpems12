// components/phone/pe-phone-picker.js
// 手机端底部选择面板：单列选项、多选、标题、取消/确定。
// 供 pe-phone-select / pe-phone-cascader 复用，也可以单独作为 action picker 使用。
// value 统一为数组，单选取数组第一项；事件 pe-confirm / pe-cancel / pe-change。

import {html, css} from 'lit';
import './pe-phone-sheet.js';

class PePhonePicker extends Pe.LitElement {
    static properties = {
        open: {type: Boolean, reflect: true},
        title: {type: String},
        columns: {type: Array},
        value: {type: Array, attribute: false},
        multiple: {type: Boolean, reflect: true},
        confirmText: {type: String, attribute: 'confirm-text'},
        cancelText: {type: String, attribute: 'cancel-text'},
        showClose: {type: Boolean, attribute: 'show-close'},
        maskClosable: {type: Boolean, attribute: 'mask-closable'},
        emptyText: {type: String, attribute: 'empty-text'},

        _selected: {state: true},
    };

    static styles = css`
        :host {
            display: contents;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
        }

        .pe-phone-picker-list {
            display: flex;
            flex-direction: column;
            gap: 4px;
            max-height: 54vh;
            overflow-y: auto;
            padding: 4px 0 8px;
            -webkit-overflow-scrolling: touch;
        }

        .pe-phone-picker-option {
            display: flex;
            align-items: center;
            gap: 10px;
            min-height: 48px;
            padding: 0 4px;
            border: 0;
            border-radius: 10px;
            background: transparent;
            color: var(--pe-text-color, #1f2937);
            font: inherit;
            font-size: 15px;
            text-align: left;
            cursor: pointer;
            box-sizing: border-box;
        }

        .pe-phone-picker-option:active {
            background: var(--pe-phone-fill, #f5f7fa);
        }

        .pe-phone-picker-option.selected {
            color: var(--pe-color-primary, #1677ff);
            font-weight: 600;
        }

        .pe-phone-picker-option.disabled {
            color: var(--pe-text-disabled, #c9cdd4);
            pointer-events: none;
        }

        .pe-phone-picker-label {
            flex: 1;
            min-width: 0;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-phone-picker-check {
            width: 20px;
            height: 20px;
            flex: 0 0 20px;
            color: var(--pe-color-primary, #1677ff);
            visibility: hidden;
        }

        .pe-phone-picker-option.selected .pe-phone-picker-check {
            visibility: visible;
        }

        .pe-phone-picker-empty {
            padding: 32px 0;
            color: var(--pe-text-secondary, #8a94a6);
            font-size: 14px;
            text-align: center;
        }

        .pe-phone-picker-footer {
            display: flex;
            gap: 10px;
            padding: 8px 0 env(safe-area-inset-bottom, 0px);
        }

        .pe-phone-picker-btn {
            flex: 1;
            height: 44px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: 10px;
            background: #fff;
            color: var(--pe-text-color, #1f2937);
            font: inherit;
            font-size: 15px;
            cursor: pointer;
        }

        .pe-phone-picker-btn.primary {
            border-color: var(--pe-color-primary, #1677ff);
            background: var(--pe-color-primary, #1677ff);
            color: #fff;
            font-weight: 600;
        }
    `;

    constructor() {
        super();
        this.open = false;
        this.title = '请选择';
        this.columns = [];
        this.value = [];
        this.multiple = false;
        this.confirmText = '确定';
        this.cancelText = '取消';
        this.showClose = true;
        this.maskClosable = true;
        this.emptyText = '暂无可选项';
        this._selected = [];
    }

    updated(changed) {
        if (changed.has('open') && this.open) {
            this._selected = this._normalizeValue(this.value);
        }
    }

    _normalizeValue(value) {
        if (Array.isArray(value)) return value.slice();
        return value === undefined || value === null || value === '' ? [] : [value];
    }

    _normalizeColumns(columns) {
        const list = Array.isArray(columns) ? columns : [];
        if (!list.length) return [[]];
        return Array.isArray(list[0]) ? list : [list];
    }

    _same(a, b) {
        return String(a) === String(b);
    }

    _isSelected(value) {
        return this._selected.some(item => this._same(item, value));
    }

    _optionLabel(option, index) {
        if (option && typeof option === 'object') {
            return option.label ?? option.name ?? option.text ?? String(option.value ?? index);
        }
        return String(option ?? '');
    }

    _optionValue(option, index) {
        if (option && typeof option === 'object' && 'value' in option) return option.value;
        return option;
    }

    _optionDisabled(option) {
        return !!(option && typeof option === 'object' && option.disabled);
    }

    _toggleOption(option, index) {
        if (this._optionDisabled(option)) return;
        const value = this._optionValue(option, index);
        if (this.multiple) {
            const next = this._selected.slice();
            const at = next.findIndex(item => this._same(item, value));
            if (at > -1) next.splice(at, 1);
            else next.push(value);
            this._selected = next;
        } else {
            this._selected = [value];
        }
        Pe.emit(this, 'pe-change', {
            value: this._selected,
            labels: this._selectedLabels(),
        });
    }

    _selectedLabels() {
        const options = this._normalizeColumns(this.columns)[0] || [];
        return this._selected.map(value => {
            const option = options.find((item, index) => this._same(this._optionValue(item, index), value));
            return option ? this._optionLabel(option, 0) : String(value ?? '');
        });
    }

    _confirm() {
        const value = this.multiple ? this._selected.slice() : (this._selected[0] ?? null);
        const labels = this._selectedLabels();
        this.open = false;
        Pe.emit(this, 'pe-confirm', {value, labels});
    }

    _cancel() {
        this.open = false;
        Pe.emit(this, 'pe-cancel', {});
    }

    _handleSheetClose() {
        if (!this.open) return;
        this.open = false;
        Pe.emit(this, 'pe-cancel', {});
    }

    _handleMaskClick() {
        if (this.maskClosable) this._cancel();
    }

    show() {
        this.open = true;
    }

    close() {
        this.open = false;
    }

    render() {
        const options = this._normalizeColumns(this.columns)[0] || [];
        return html`
            <pe-phone-sheet
                .open=${this.open}
                .title=${this.title}
                .showClose=${this.showClose}
                .maskClosable=${this.maskClosable}
                @pe-close=${this._handleSheetClose}
            >
                <div class="pe-phone-picker-list">
                    ${options.length ? options.map((option, index) => {
                        const value = this._optionValue(option, index);
                        return html`
                            <button
                                type="button"
                                class="pe-phone-picker-option ${this._isSelected(value) ? 'selected' : ''} ${this._optionDisabled(option) ? 'disabled' : ''}"
                                @click=${() => this._toggleOption(option, index)}
                            >
                                <span class="pe-phone-picker-label">${this._optionLabel(option, index)}</span>
                                <svg class="pe-phone-picker-check" viewBox="0 0 24 24" aria-hidden="true">
                                    <path d="M20 6L9 17l-5-5" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"></path>
                                </svg>
                            </button>
                        `;
                    }) : html`<div class="pe-phone-picker-empty">${this.emptyText}</div>`}
                </div>
                <div slot="footer" class="pe-phone-picker-footer">
                    <button type="button" class="pe-phone-picker-btn" @click=${this._cancel}>${this.cancelText}</button>
                    <button type="button" class="pe-phone-picker-btn primary" @click=${this._confirm}>${this.confirmText}</button>
                </div>
            </pe-phone-sheet>
        `;
    }
}

Pe.define('pe-phone-picker', PePhonePicker);
