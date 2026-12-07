// components/phone/pe-phone-tree-select.js
// 手机端树选择：触发区 + 底部弹层树，支持单选、多选（复选）和清空。
// 事件 pe-change（detail 为 value 数组）。

import {html, css} from 'lit';
import './pe-phone-sheet.js';
import './pe-phone-tree.js';

class PePhoneTreeSelect extends Pe.LitElement {
    static properties = {
        options: {type: Array},
        value: {type: Array, attribute: false},
        props: {type: Object, attribute: false},
        nodeKey: {type: String, attribute: 'node-key'},
        multiple: {type: Boolean, reflect: true},
        showCheckbox: {type: Boolean, attribute: 'show-checkbox', reflect: true},
        defaultExpandAll: {type: Boolean, attribute: 'default-expand-all'},
        disabled: {type: Boolean, reflect: true},
        clearable: {type: Boolean, reflect: true},
        placeholder: {type: String},
        title: {type: String},

        _open: {state: true},
        _checkedKeys: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
            font-size: 14px;
            color: var(--pe-text-color, #1f2937);
        }

        .pe-phone-tree-select-trigger {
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
        }

        .pe-phone-tree-select-trigger:active {
            border-color: var(--pe-color-primary, #1677ff);
        }

        :host([disabled]) .pe-phone-tree-select-trigger {
            background: #f5f7fa;
            color: var(--pe-text-disabled, #c9cdd4);
            cursor: not-allowed;
        }

        .pe-phone-tree-select-value {
            flex: 1;
            min-width: 0;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-phone-tree-select-placeholder {
            color: var(--pe-text-placeholder, #a8b0bd);
        }

        .pe-phone-tree-select-arrow {
            color: var(--pe-text-placeholder, #a8b0bd);
            font-size: 20px;
            line-height: 20px;
            transform: rotate(90deg);
        }

        .pe-phone-tree-select-clear {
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

        .pe-phone-tree-select-body {
            max-height: 58vh;
            overflow-y: auto;
            padding: 2px 0 8px;
            -webkit-overflow-scrolling: touch;
        }

        .pe-phone-tree-select-footer {
            display: flex;
            padding: 8px 0 env(safe-area-inset-bottom, 0px);
        }

        .pe-phone-tree-select-btn {
            flex: 1;
            height: 42px;
            border: 1px solid var(--pe-color-primary, #1677ff);
            border-radius: 10px;
            background: var(--pe-color-primary, #1677ff);
            color: #fff;
            font: inherit;
            font-weight: 600;
            cursor: pointer;
        }
    `;

    constructor() {
        super();
        this.options = [];
        this.value = [];
        this.props = {label: 'label', children: 'children', disabled: 'disabled'};
        this.nodeKey = 'id';
        this.multiple = false;
        this.showCheckbox = false;
        this.defaultExpandAll = false;
        this.disabled = false;
        this.clearable = false;
        this.placeholder = '请选择';
        this.title = '请选择';
        this._open = false;
        this._checkedKeys = [];
    }

    _checkable() {
        return this.multiple || this.showCheckbox;
    }

    _walk(list, out = []) {
        (list || []).forEach(node => {
            out.push(node);
            this._walk(node?.[this.props?.children || 'children'], out);
        });
        return out;
    }

    _key(node) {
        return node?.[this.nodeKey];
    }

    _label(node) {
        return node?.[this.props?.label || 'label'] ?? '';
    }

    _selectedLabels() {
        const nodes = this._walk(this.options);
        return (Array.isArray(this.value) ? this.value : []).map(value => {
            const node = nodes.find(item => String(this._key(item)) === String(value));
            return node ? this._label(node) : String(value);
        });
    }

    _openPicker() {
        if (this.disabled) return;
        this._checkedKeys = Array.isArray(this.value) ? this.value.slice() : [];
        this._open = true;
    }

    _handleNodeClick(event) {
        if (this._checkable()) return;
        const key = event.detail?.key;
        this.value = key === undefined || key === null ? [] : [key];
        this._open = false;
        Pe.emit(this, 'pe-change', this.value);
    }

    _handleCheck(event) {
        this._checkedKeys = Array.isArray(event.detail?.checkedKeys) ? event.detail.checkedKeys.slice() : [];
    }

    _confirm() {
        this.value = this._checkedKeys.slice();
        this._open = false;
        Pe.emit(this, 'pe-change', this.value);
    }

    _handleSheetClose() {
        this._open = false;
    }

    _clear(event) {
        event.stopPropagation();
        if (this.disabled) return;
        this.value = [];
        this._checkedKeys = [];
        Pe.emit(this, 'pe-change', []);
    }

    render() {
        const labels = this._selectedLabels();
        const hasValue = labels.length > 0;
        return html`
            <div class="pe-phone-tree-select-trigger" @click=${this._openPicker}>
                <div class="pe-phone-tree-select-value ${hasValue ? '' : 'pe-phone-tree-select-placeholder'}">
                    ${hasValue ? labels.join('、') : this.placeholder}
                </div>
                ${this.clearable && hasValue ? html`
                    <button type="button" class="pe-phone-tree-select-clear" @click=${this._clear}>×</button>
                ` : html`<span class="pe-phone-tree-select-arrow">›</span>`}
            </div>

            <pe-phone-sheet
                .open=${this._open}
                .title=${this.title}
                @pe-close=${this._handleSheetClose}
            >
                <div class="pe-phone-tree-select-body">
                    <pe-phone-tree
                        .data=${this.options || []}
                        .nodeKey=${this.nodeKey}
                        .props=${this.props}
                        .selectedKeys=${this.value || []}
                        .checkedKeys=${this._checkedKeys}
                        .multiple=${this.multiple}
                        .checkable=${this._checkable()}
                        .disabled=${this.disabled}
                        .defaultExpandAll=${this.defaultExpandAll}
                        @pe-node-click=${this._handleNodeClick}
                        @pe-check-change=${this._handleCheck}
                    ></pe-phone-tree>
                </div>
                ${this._checkable() ? html`
                    <div slot="footer" class="pe-phone-tree-select-footer">
                        <button type="button" class="pe-phone-tree-select-btn" @click=${this._confirm}>确定</button>
                    </div>
                ` : ''}
            </pe-phone-sheet>
        `;
    }
}

Pe.define('pe-phone-tree-select', PePhoneTreeSelect);
