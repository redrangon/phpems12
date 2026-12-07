// components/phone/pe-phone-checkbox-tree.js
// 手机端复选树表单：label + 树形复选，默认收集叶子节点值（collect-mode="leaf"）。
// 事件 pe-change（detail: {name, value}）。

import {html, css} from 'lit';
import './pe-phone-tree.js';

class PePhoneCheckboxTree extends Pe.LitElement {
    static properties = {
        data: {type: Array},
        value: {type: Array, attribute: false},
        name: {type: String},
        label: {type: String},
        help: {type: String},
        error: {type: String},
        required: {type: Boolean, reflect: true},
        disabled: {type: Boolean, reflect: true},
        defaultExpandAll: {type: Boolean, attribute: 'default-expand-all'},
        collectMode: {type: String, attribute: 'collect-mode', reflect: true},
        nodeKey: {type: String, attribute: 'node-key'},
        nodeLabel: {type: String, attribute: 'node-label'},

        _checkedKeys: {state: true},
        _internalValue: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
            font-size: 14px;
            color: var(--pe-text-color, #1f2937);
        }

        .pe-phone-checkbox-tree-wrap {
            display: flex;
            flex-direction: column;
            gap: 6px;
        }

        .pe-phone-checkbox-tree-label {
            color: var(--pe-text-color, #1f2937);
            font-size: 14px;
            line-height: 20px;
        }

        .pe-phone-checkbox-tree-label.required::after {
            content: '*';
            margin-left: 2px;
            color: var(--pe-color-danger, #ef4444);
        }

        .pe-phone-checkbox-tree-box {
            padding: 8px 10px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: 10px;
            background: var(--pe-bg-color, #fff);
            box-sizing: border-box;
        }

        :host([error]) .pe-phone-checkbox-tree-box {
            border-color: var(--pe-color-danger, #ef4444);
        }

        :host([disabled]) .pe-phone-checkbox-tree-box {
            background: #f5f7fa;
        }

        .pe-phone-checkbox-tree-help {
            color: var(--pe-text-secondary, #8a94a6);
            font-size: 12px;
            line-height: 18px;
        }

        .pe-phone-checkbox-tree-error {
            color: var(--pe-color-danger, #ef4444);
            font-size: 12px;
            line-height: 18px;
        }
    `;

    constructor() {
        super();
        this.data = [];
        this.value = [];
        this.name = '';
        this.label = '';
        this.help = '';
        this.error = '';
        this.required = false;
        this.disabled = false;
        this.defaultExpandAll = false;
        this.collectMode = 'leaf';
        this.nodeKey = 'id';
        this.nodeLabel = 'label';
        this._checkedKeys = [];
        this._internalValue = false;
    }

    connectedCallback() {
        super.connectedCallback();
        this._checkedKeys = Array.isArray(this.value) ? this.value.slice() : [];
    }

    updated(changed) {
        if (changed.has('value') && !this._internalValue) {
            this._checkedKeys = Array.isArray(this.value) ? this.value.slice() : [];
        }
        this._internalValue = false;
    }

    _walk(list, out = []) {
        (list || []).forEach(node => {
            out.push(node);
            this._walk(node?.children, out);
        });
        return out;
    }

    _leafKeys() {
        return this._walk(this.data).filter(node => !(node.children || []).length).map(node => node[this.nodeKey]);
    }

    _allKeys() {
        return this._walk(this.data).map(node => node[this.nodeKey]);
    }

    _handleCheck(event) {
        const keys = event.detail?.checkedKeys || [];
        const value = this.collectMode === 'leaf'
            ? keys.filter(key => this._leafKeys().some(item => String(item) === String(key)))
            : keys.slice();
        this._checkedKeys = keys.slice();
        this._internalValue = true;
        this.value = value;
        Pe.emit(this, 'pe-change', {name: this.name, value});
    }

    getValue() {
        return this.value;
    }

    render() {
        const props = {label: this.nodeLabel || 'label', children: 'children', disabled: 'disabled'};
        return html`
            <div class="pe-phone-checkbox-tree-wrap">
                ${this.label ? html`<div class="pe-phone-checkbox-tree-label ${this.required ? 'required' : ''}">${this.label}</div>` : ''}
                <div class="pe-phone-checkbox-tree-box">
                    <pe-phone-tree
                        .data=${this.data || []}
                        .nodeKey=${this.nodeKey}
                        .props=${props}
                        .checkedKeys=${this._checkedKeys}
                        .checkable=${true}
                        .disabled=${this.disabled}
                        .defaultExpandAll=${this.defaultExpandAll}
                        @pe-check-change=${this._handleCheck}
                    ></pe-phone-tree>
                </div>
                ${this.help ? html`<div class="pe-phone-checkbox-tree-help">${this.help}</div>` : ''}
                ${this.error ? html`<div class="pe-phone-checkbox-tree-error">${this.error}</div>` : ''}
            </div>
        `;
    }
}

Pe.define('pe-phone-checkbox-tree', PePhoneCheckboxTree);
