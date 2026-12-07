// components/phone/pe-phone-cascader.js
// 手机端级联选择器：底部弹层逐级下钻，选中叶子节点后回填。
// options 约定与 base/pe-cascader 一致，props 可映射 label/value/children 字段。
// 事件 pe-change（detail 为 value 数组）。

import {html, css} from 'lit';
import './pe-phone-sheet.js';

class PePhoneCascader extends Pe.LitElement {
    static properties = {
        options: {type: Array},
        value: {type: Array, attribute: false},
        props: {type: Object, attribute: false},
        placeholder: {type: String},
        title: {type: String},
        disabled: {type: Boolean, reflect: true},
        clearable: {type: Boolean, reflect: true},
        changeOnSelect: {type: Boolean, attribute: 'change-on-select'},

        _open: {state: true},
        _path: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
            font-size: 14px;
            color: var(--pe-text-color, #1f2937);
        }

        .pe-phone-cascader-wrap {
            display: flex;
            flex-direction: column;
            gap: 6px;
        }

        .pe-phone-cascader-trigger {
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

        .pe-phone-cascader-trigger:active {
            border-color: var(--pe-color-primary, #1677ff);
        }

        :host([disabled]) .pe-phone-cascader-trigger {
            background: #f5f7fa;
            color: var(--pe-text-disabled, #c9cdd4);
            cursor: not-allowed;
        }

        .pe-phone-cascader-value {
            flex: 1;
            min-width: 0;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-phone-cascader-placeholder {
            color: var(--pe-text-placeholder, #a8b0bd);
        }

        .pe-phone-cascader-arrow {
            color: var(--pe-text-placeholder, #a8b0bd);
            font-size: 20px;
            line-height: 20px;
            transform: rotate(90deg);
        }

        .pe-phone-cascader-clear {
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

        .pe-phone-cascader-crumb {
            display: flex;
            align-items: center;
            gap: 6px;
            min-height: 34px;
            padding: 0 2px 8px;
            overflow-x: auto;
            white-space: nowrap;
            scrollbar-width: none;
            border-bottom: 1px solid #f1f3f6;
        }

        .pe-phone-cascader-crumb::-webkit-scrollbar {
            display: none;
        }

        .pe-phone-cascader-crumb-item {
            border: 0;
            background: transparent;
            color: var(--pe-color-primary, #1677ff);
            font: inherit;
            font-size: 13px;
            padding: 4px 2px;
            cursor: pointer;
        }

        .pe-phone-cascader-crumb-item.muted {
            color: var(--pe-text-secondary, #8a94a6);
            cursor: default;
        }

        .pe-phone-cascader-list {
            max-height: 52vh;
            overflow-y: auto;
            padding: 6px 0 8px;
            -webkit-overflow-scrolling: touch;
        }

        .pe-phone-cascader-option {
            display: flex;
            align-items: center;
            gap: 8px;
            width: 100%;
            min-height: 48px;
            padding: 0 2px;
            border: 0;
            border-radius: 8px;
            background: transparent;
            color: var(--pe-text-color, #1f2937);
            font: inherit;
            font-size: 15px;
            text-align: left;
            cursor: pointer;
            box-sizing: border-box;
        }

        .pe-phone-cascader-option.selected {
            color: var(--pe-color-primary, #1677ff);
            font-weight: 600;
        }

        .pe-phone-cascader-option.disabled {
            color: var(--pe-text-disabled, #c9cdd4);
            pointer-events: none;
        }

        .pe-phone-cascader-option-label {
            flex: 1;
            min-width: 0;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-phone-cascader-option-next {
            color: var(--pe-text-placeholder, #a8b0bd);
            font-size: 18px;
        }

        .pe-phone-cascader-empty {
            padding: 32px 0;
            color: var(--pe-text-secondary, #8a94a6);
            text-align: center;
            font-size: 14px;
        }

        .pe-phone-cascader-footer {
            display: flex;
            gap: 10px;
            padding: 8px 0 env(safe-area-inset-bottom, 0px);
        }

        .pe-phone-cascader-btn {
            flex: 1;
            height: 42px;
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: 10px;
            background: #fff;
            color: var(--pe-text-color, #1f2937);
            font: inherit;
            cursor: pointer;
        }

        .pe-phone-cascader-btn.primary {
            border-color: var(--pe-color-primary, #1677ff);
            background: var(--pe-color-primary, #1677ff);
            color: #fff;
            font-weight: 600;
        }
    `;

    constructor() {
        super();
        this.options = [];
        this.value = [];
        this.props = {label: 'label', value: 'value', children: 'children'};
        this.placeholder = '请选择';
        this.title = '请选择';
        this.disabled = false;
        this.clearable = false;
        this.changeOnSelect = false;
        this._open = false;
        this._path = [];
    }

    _keys() {
        return {
            label: this.props?.label || 'label',
            value: this.props?.value || 'value',
            children: this.props?.children || 'children',
        };
    }

    _nodeLabel(node) {
        return node?.[this._keys().label] ?? '';
    }

    _nodeValue(node) {
        return node?.[this._keys().value];
    }

    _children(node) {
        const list = node?.[this._keys().children];
        return Array.isArray(list) ? list : [];
    }

    _currentList() {
        let list = Array.isArray(this.options) ? this.options : [];
        for (const node of this._path) {
            list = this._children(node);
        }
        return list;
    }

    _selectedNodes() {
        const target = Array.isArray(this.value) ? this.value : [];
        const result = [];
        let list = Array.isArray(this.options) ? this.options : [];
        for (const value of target) {
            const node = list.find(item => String(this._nodeValue(item)) === String(value));
            if (!node) break;
            result.push(node);
            list = this._children(node);
        }
        return result;
    }

    _selectedLabels() {
        const nodes = this._selectedNodes();
        if (nodes.length === (Array.isArray(this.value) ? this.value.length : 0)) {
            return nodes.map(node => this._nodeLabel(node));
        }
        return (Array.isArray(this.value) ? this.value : []).map(value => String(value));
    }

    _openPicker() {
        if (this.disabled) return;
        const selected = this._selectedNodes();
        this._path = selected.length ? selected.slice(0, -1) : [];
        this._open = true;
    }

    _back() {
        if (!this._path.length) return;
        this._path = this._path.slice(0, -1);
    }

    _goLevel(index) {
        this._path = this._path.slice(0, index + 1);
    }

    _handleOption(node) {
        if (!node || node.disabled) return;
        if (this._children(node).length) {
            this._path = [...this._path, node];
            return;
        }
        this._commit([...this._path, node]);
    }

    _commit(path) {
        const value = path.map(node => this._nodeValue(node));
        this.value = value;
        this._open = false;
        Pe.emit(this, 'pe-change', value);
    }

    _confirmCurrent() {
        if (!this._path.length) return;
        this._commit(this._path);
    }

    _handleSheetClose() {
        if (!this._open) return;
        this._open = false;
    }

    _clear(event) {
        event.stopPropagation();
        if (this.disabled) return;
        this.value = [];
        this._path = [];
        Pe.emit(this, 'pe-change', []);
    }

    render() {
        const list = this._currentList();
        const labels = this._selectedLabels();
        const hasValue = labels.length > 0;
        return html`
            <div class="pe-phone-cascader-wrap">
                <div class="pe-phone-cascader-trigger" @click=${this._openPicker}>
                    <div class="pe-phone-cascader-value ${hasValue ? '' : 'pe-phone-cascader-placeholder'}">
                        ${hasValue ? labels.join(' / ') : this.placeholder}
                    </div>
                    ${this.clearable && hasValue ? html`
                        <button type="button" class="pe-phone-cascader-clear" @click=${this._clear}>×</button>
                    ` : html`<span class="pe-phone-cascader-arrow">›</span>`}
                </div>
            </div>

            <pe-phone-sheet
                .open=${this._open}
                .title=${this.title}
                @pe-close=${this._handleSheetClose}
            >
                <div class="pe-phone-cascader-crumb">
                    ${this._path.length ? html`
                        <button type="button" class="pe-phone-cascader-crumb-item" @click=${() => this._back()}>返回上一级</button>
                        ${this._path.map((node, index) => html`
                            <span class="pe-phone-cascader-crumb-item muted" @click=${() => this._goLevel(index)}>
                                ${index ? ' / ' : ''}${this._nodeLabel(node)}
                            </span>
                        `)}
                    ` : html`<span class="pe-phone-cascader-crumb-item muted">全部分类</span>`}
                </div>

                <div class="pe-phone-cascader-list">
                    ${list.length ? list.map(node => {
                        const selected = this._selectedNodes().some(item => item === node);
                        return html`
                            <button
                                type="button"
                                class="pe-phone-cascader-option ${selected ? 'selected' : ''} ${node.disabled ? 'disabled' : ''}"
                                @click=${() => this._handleOption(node)}
                            >
                                <span class="pe-phone-cascader-option-label">${this._nodeLabel(node)}</span>
                                ${this._children(node).length ? html`<span class="pe-phone-cascader-option-next">›</span>` : ''}
                            </button>
                        `;
                    }) : html`<div class="pe-phone-cascader-empty">暂无可选项</div>`}
                </div>

                ${this.changeOnSelect && this._path.length ? html`
                    <div slot="footer" class="pe-phone-cascader-footer">
                        <button type="button" class="pe-phone-cascader-btn primary" @click=${this._confirmCurrent}>
                            选择当前项
                        </button>
                    </div>
                ` : ''}
            </pe-phone-sheet>
        `;
    }
}

Pe.define('pe-phone-cascader', PePhoneCascader);
