// components/pe-checkbox-tree.js
import {html, css} from 'lit';

class PeCheckboxTree extends Pe.LitElement {
    static properties = {
        data: {type: Array},
        value: {type: Array},
        name: {type: String},
        rules: {type: String},

        // ===== 与 pe-input 对齐的 label / help / error =====
        label: {type: String},
        labelPosition: {type: String, reflect: true, attribute: 'label-position'},
        labelWidth: {type: String, attribute: 'label-width'},
        help: {type: String},
        error: {type: String},
        required: {type: Boolean, reflect: true},

        // ===== 树自身属性 =====
        defaultExpandAll: {type: Boolean, attribute: 'default-expand-all'},
        collectMode: {type: String, attribute: 'collect-mode', reflect: true},
        showLine: {type: Boolean, attribute: 'show-line'},
        disabled: {type: Boolean, reflect: true},
        nodeKey: {type: String, attribute: 'node-key'},
        nodeLabel: {type: String, attribute: 'node-label'},

        // 子节点横向排列（默认开启）
        horizontal: {type: Boolean, reflect: true},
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

            --pe-tree-label-width: auto;
        }

        /* label 在左：整体横向排列 */
        :host([label-position='left']) {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-tree-label {
            display: inline-flex;
            align-items: center;
            min-height: 28px;
            margin-bottom: 4px;
            color: var(--pe-text-color, #1f2937);
            font-size: var(--pe-font-size, 14px);
            line-height: 1.4;
            cursor: default;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-tree-label {
            flex: 0 0 var(--pe-tree-label-width, auto);
            width: var(--pe-tree-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
        }

        .pe-tree-label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
        }

        /* 树主体：包含节点列表 + 提示信息 */
        .pe-tree-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        .pe-tree-body {
            display: flex;
            flex-direction: column;
        }

        .pe-tree-node {
            display: flex;
            align-items: center;
            padding: 2px 0;
        }

        .pe-tree-toggle {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 18px;
            height: 18px;
            margin-right: 2px;
            cursor: pointer;
            user-select: none;
            color: #6b7280;
            transition: transform 0.15s ease;
            flex-shrink: 0;
            transform: rotate(180deg);
        }

        .pe-tree-toggle.collapsed {
            transform: rotate(90deg);
        }

        .pe-tree-toggle.leaf {
            visibility: hidden;            
        }

        .pe-tree-toggle:hover {
            color: #374151;
        }

        /* ===== 子节点容器：横向排列 ===== */
        .pe-tree-children {
            display: flex;
            flex-wrap: wrap;
            align-items: flex-start;
            gap: 4px 16px;
            padding-left: 20px;
        }

        /* 每个子节点是「节点行 + 它的子节点块」的竖向组合 */
        .pe-tree-child-item {
            display: flex;
            flex-direction: column;
            min-width: 0;
        }

        /* 开启 horizontal 时，children 横向并排 */
        :host([horizontal]) .pe-tree-children {
            flex-direction: row;
            flex-wrap: wrap;
        }

        /* 未开启 horizontal 时保持竖向 */
        :host(:not([horizontal])) .pe-tree-children {
            flex-direction: column;
            gap: 0;
        }

        /* show-line 仅在竖向排列时显示连接线，避免横向时错乱 */
        :host([show-line]:not([horizontal])) .pe-tree-children {
            border-left: 1px solid var(--pe-tree-line-color, #e5e7eb);
            margin-left: 9px;
            padding-left: 11px;
        }

        /* ===== 提示信息 ===== */
        .pe-tree-msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-tree-msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }

        :host([error]) .pe-tree-body {
            /* 可选：出错时给整体一个视觉提示 */
        }
    `;

    constructor() {
        super();
        this.data = [];
        this.value = [];
        this.name = '';
        this.rules = '';

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';
        this.required = false;

        this.defaultExpandAll = false;
        this.collectMode = 'leaf';
        this.showLine = false;
        this.disabled = false;
        this.nodeKey = 'id';
        this.nodeLabel = 'label';
        this.horizontal = true;

        // 内部状态
        this._initialized = false;
        this._lastDataRef = null;
        this._internalValueUpdate = false;
        this._parentMap = new WeakMap();
    }

    connectedCallback() {
        super.connectedCallback();
        this._boundOnChange = this._onCheckboxChange.bind(this);
        this.addEventListener('pe-change', this._boundOnChange);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this.removeEventListener('pe-change', this._boundOnChange);
    }

    /**
     * labelWidth 变化时同步到 host 的 CSS 变量（与 pe-input 一致）
     */
    updated(changed) {
        if (changed.has('labelWidth')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-tree-label-width', this.labelWidth);
            } else {
                this.style.removeProperty('--pe-tree-label-width');
            }
        }
    }

    willUpdate(changed) {
        if (changed.has('data') && this.data !== this._lastDataRef) {
            this._lastDataRef = this.data;
            this._initTree();
        } else if (changed.has('value') && !this._internalValueUpdate) {
            this._syncFromValue();
        } else if (changed.has('collectMode') && this._initialized) {
            // 模式切换后按新规则重新收集
            this._updateValue();
        }
    }

    // ==================== 树初始化 ====================

    _initTree() {
        if (Array.isArray(this.data)) {
            this.data = JSON.parse(JSON.stringify(this.data));
        } else {
            this.data = [];
        }

        this._buildParentMap(this.data);
        this._initExpandState(this.data);
        this._syncFromValue();
    }

    _buildParentMap(nodes, parent = null) {
        if (!nodes) return;
        const map = this._parentMap;
        nodes.forEach(node => {
            map.set(node, parent);
            if (node.children && node.children.length) {
                this._buildParentMap(node.children, node);
            }
        });
    }

    _initExpandState(nodes) {
        if (!nodes) return;
        nodes.forEach(node => {
            if (node.expanded === undefined) {
                node.expanded = !!this.defaultExpandAll;
            }
            if (node.children && node.children.length) {
                this._initExpandState(node.children);
            }
        });
    }

    _syncFromValue() {
        if (!this.data || !Array.isArray(this.data)) return;

        const valueSet = new Set(
            (Array.isArray(this.value) ? this.value : []).map(v => String(v))
        );

        const resetAll = (nodes) => {
            if (!nodes) return;
            nodes.forEach(node => {
                node.checked = false;
                node.indeterminate = false;
                if (node.children) resetAll(node.children);
            });
        };
        resetAll(this.data);

        const checkNode = (nodes, key) => {
            if (!nodes) return false;
            for (const node of nodes) {
                if (String(node[this.nodeKey]) === key) {
                    node.checked = true;
                    if (node.children) {
                        const checkAllDescendants = (children) => {
                            children.forEach(child => {
                                child.checked = true;
                                child.indeterminate = false;
                                if (child.children) checkAllDescendants(child.children);
                            });
                        };
                        checkAllDescendants(node.children);
                    }
                    return true;
                }
                if (node.children && checkNode(node.children, key)) {
                    return true;
                }
            }
            return false;
        };

        valueSet.forEach(key => checkNode(this.data, key));
        this._computeParentStates(this.data);
        this._updateValue();
        this.requestUpdate();
    }

    _computeParentStates(nodes) {
        if (!nodes) return;
        nodes.forEach(node => {
            if (node.children && node.children.length > 0) {
                this._computeParentStates(node.children);
                this._updateParentState(node);
            }
        });
    }

    _updateParentState(parent) {
        if (!parent.children || parent.children.length === 0) return;

        const checkedCount = parent.children.filter(c => c.checked === true).length;
        const totalCount = parent.children.length;

        if (checkedCount === totalCount) {
            parent.checked = true;
            parent.indeterminate = false;
        } else if (checkedCount === 0) {
            parent.checked = false;
            parent.indeterminate = false;
        } else {
            parent.checked = false;
            parent.indeterminate = true;
        }
    }

    // ==================== 事件处理 ====================

    _onCheckboxChange(e) {
        if (e.__peTreeHandled) return;
        e.__peTreeHandled = true;

        const detail = e.detail;
        if (!detail || detail.value === undefined) return;

        const nodeId = detail.value;
        const checked = detail.checked;

        if (nodeId === undefined || nodeId === null) return;

        const node = this._findNode(this.data, nodeId);
        if (!node) return;

        node.checked = checked;
        node.indeterminate = false;

        if (node.children && node.children.length > 0) {
            this._setDescendantsChecked(node, checked);
        }

        this._syncAncestors(node);
        this._updateValue();

        this._emit('pe-change', {
            name: this.name,
            value: this.getValue(),
        });

        this.requestUpdate();
    }

    _onToggleExpand(node, e) {
        e.stopPropagation();
        node.expanded = !node.expanded;
        this.requestUpdate();
    }

    // ==================== 辅助方法 ====================

    _findNode(nodes, key) {
        if (!nodes) return null;
        const keyStr = String(key);
        for (const node of nodes) {
            if (String(node[this.nodeKey]) === keyStr) return node;
            const found = this._findNode(node.children, key);
            if (found) return found;
        }
        return null;
    }

    _setDescendantsChecked(node, checked) {
        if (!node.children) return;
        node.children.forEach(child => {
            child.checked = checked;
            child.indeterminate = false;
            this._setDescendantsChecked(child, checked);
        });
    }

    _syncAncestors(node) {
        let parent = this._parentMap.get(node);
        while (parent) {
            this._updateParentState(parent);
            parent = this._parentMap.get(parent);
        }
    }

    /**
     * 收集选中节点 key。
     *
     * collectMode:
     *   'leaf'（默认）—— 只收集叶子节点 key，父节点 checkbox 仅用于全选控制
     *   'all'         —— 父子都收集（选中父节点时父 key 与所有后代 key 都进 value）
     */
    _updateValue() {
        const collectAll = this.collectMode === 'all';
        const checkedKeys = [];

        const collect = (nodes) => {
            if (!nodes) return;
            nodes.forEach(node => {
                const isLeaf = !node.children || node.children.length === 0;
                const shouldCollect = collectAll || isLeaf;
                if (shouldCollect && node.checked === true && !node.indeterminate) {
                    checkedKeys.push(node[this.nodeKey]);
                }
                if (node.children) collect(node.children);
            });
        };
        collect(this.data);

        this._internalValueUpdate = true;
        this.value = checkedKeys;
        this._internalValueUpdate = false;
    }

    // ==================== 事件派发 ====================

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

    // ==================== 表单集成 ====================

    getValue() {
        return this.value;
    }

    // ==================== 渲染 ====================

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label class="pe-tree-label ${this.required ? 'is-required' : ''}">
                ${this.label}
            </label>
        `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;
        return html`
            <div class="pe-tree-msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    _renderNode(node) {
        const hasChildren = node.children && node.children.length > 0;
        const expanded = node.expanded === true || (node.expanded === undefined && this.defaultExpandAll);

        return html`
            <div class="pe-tree-child-item">
                <div class="pe-tree-node">
                    <span
                        class="pe-tree-toggle ${hasChildren ? '' : 'leaf'} ${expanded ? '' : 'collapsed'}"
                        @click=${(e) => hasChildren && this._onToggleExpand(node, e)}
                    ><pe-icon name="collapse"></pe-icon></span>
                    <pe-checkbox
                        .checked=${node.checked}
                        .indeterminate=${node.indeterminate}
                        .disabled=${this.disabled || node.disabled}
                        .value=${node[this.nodeKey]}
                        .label=${node[this.nodeLabel] || ''}
                        name=${this.name || ''}
                    ></pe-checkbox>
                </div>
                ${hasChildren && expanded
            ? html`<div class="pe-tree-children">
                            ${node.children.map(child => this._renderNode(child))}
                          </div>`
            : ''}
            </div>
        `;
    }

    render() {
        return html`
            ${this.renderLabel()}
            <div class="pe-tree-field">
                <div class="pe-tree-body">
                    ${this.data.map(node => this._renderNode(node))}
                </div>
                ${this.renderMessage()}
            </div>
        `;
    }
}

Pe.define('pe-checkbox-tree', PeCheckboxTree);