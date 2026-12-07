// components/phone/pe-phone-tree.js
// 手机端树形列表：逐级展开、单选、多选/复选（含父子级联）。
// data 约定与 base/pe-tree 一致，props 可映射 label/children/disabled 字段。
// 事件 pe-node-click / pe-expand-change / pe-check-change。

import {html, css} from 'lit';

class PePhoneTree extends Pe.LitElement {
    static properties = {
        data: {type: Array},
        nodeKey: {type: String, attribute: 'node-key'},
        props: {type: Object, attribute: false},
        selectedKeys: {type: Array, attribute: false},
        checkedKeys: {type: Array, attribute: false},
        expandedKeys: {type: Array, attribute: false},
        defaultExpandAll: {type: Boolean, attribute: 'default-expand-all'},
        defaultExpandedKeys: {type: Array, attribute: false},
        multiple: {type: Boolean, reflect: true},
        checkable: {type: Boolean, reflect: true},
        disabled: {type: Boolean, reflect: true},
        emptyText: {type: String, attribute: 'empty-text'},

        _metaVersion: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
            font-size: 14px;
            color: var(--pe-text-color, #1f2937);
        }

        .pe-phone-tree {
            display: flex;
            flex-direction: column;
            gap: 1px;
            padding: 2px 0;
        }

        .pe-phone-tree-node {
            display: flex;
            align-items: center;
            gap: 6px;
            min-height: 42px;
            padding: 0 2px;
            border-radius: 8px;
            box-sizing: border-box;
        }

        .pe-phone-tree-node:active {
            background: var(--pe-phone-fill, #f5f7fa);
        }

        .pe-phone-tree-node.selected {
            background: #f0f7ff;
            color: var(--pe-color-primary, #1677ff);
        }

        .pe-phone-tree-node.disabled {
            color: var(--pe-text-disabled, #c9cdd4);
            pointer-events: none;
        }

        :host([disabled]) .pe-phone-tree {
            opacity: 0.65;
            pointer-events: none;
        }

        .pe-phone-tree-toggle {
            width: 24px;
            height: 24px;
            flex: 0 0 24px;
            border: 0;
            border-radius: 6px;
            background: transparent;
            color: var(--pe-text-secondary, #8a94a6);
            font-size: 15px;
            line-height: 22px;
            text-align: center;
            cursor: pointer;
            padding: 0;
        }

        .pe-phone-tree-toggle.leaf {
            visibility: hidden;
            pointer-events: none;
        }

        .pe-phone-tree-check {
            width: 18px;
            height: 18px;
            flex: 0 0 18px;
            accent-color: var(--pe-color-primary, #1677ff);
        }

        .pe-phone-tree-label {
            flex: 1;
            min-width: 0;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
            line-height: 22px;
        }

        .pe-phone-tree-empty {
            padding: 32px 0;
            color: var(--pe-text-secondary, #8a94a6);
            text-align: center;
        }
    `;

    constructor() {
        super();
        this.data = [];
        this.nodeKey = 'id';
        this.props = {label: 'label', children: 'children', disabled: 'disabled'};
        this.selectedKeys = [];
        this.checkedKeys = [];
        this.expandedKeys = [];
        this.defaultExpandAll = false;
        this.defaultExpandedKeys = [];
        this.multiple = false;
        this.checkable = false;
        this.disabled = false;
        this.emptyText = '暂无数据';
        this._metaVersion = 0;
        this._defaultApplied = false;
    }

    updated(changed) {
        if (changed.has('data')) {
            this._defaultApplied = false;
            this._metaVersion += 1;
        }
        if (!this._defaultApplied && (this.defaultExpandAll || this.defaultExpandedKeys.length)) {
            const keys = new Set((this.expandedKeys || []).map(key => String(key)));
            if (this.defaultExpandAll) {
                this._walk(this.data, node => {
                    if (this._children(node).length) keys.add(String(this._key(node)));
                });
            }
            (this.defaultExpandedKeys || []).forEach(key => keys.add(String(key)));
            this.expandedKeys = [...keys];
            this._defaultApplied = true;
        }
    }

    _keys() {
        return {
            label: this.props?.label || 'label',
            children: this.props?.children || 'children',
            disabled: this.props?.disabled || 'disabled',
        };
    }

    _key(node) {
        return node?.[this.nodeKey];
    }

    _label(node) {
        return node?.[this._keys().label] ?? '';
    }

    _children(node) {
        const list = node?.[this._keys().children];
        return Array.isArray(list) ? list : [];
    }

    _disabled(node) {
        return !!node?.[this._keys().disabled];
    }

    _walk(list, fn, parent = null, out = []) {
        (list || []).forEach(node => {
            out.push({node, parent});
            fn(node, parent);
            const children = this._children(node);
            if (children.length) this._walk(children, fn, node, out);
        });
        return out;
    }

    _allNodes() {
        return this._walk(this.data, () => {});
    }

    _nodeMap() {
        const nodes = new Map();
        this._allNodes().forEach(({node}) => nodes.set(String(this._key(node)), node));
        return nodes;
    }

    _parentMap() {
        const parents = new Map();
        this._allNodes().forEach(({node, parent}) => {
            if (parent) parents.set(String(this._key(node)), parent);
        });
        return parents;
    }

    _isExpanded(node) {
        return (this.expandedKeys || []).some(key => String(key) === String(this._key(node)));
    }

    _isSelected(node) {
        return (this.selectedKeys || []).some(key => String(key) === String(this._key(node)));
    }

    _isChecked(node) {
        return (this.checkedKeys || []).some(key => String(key) === String(this._key(node)));
    }

    _descendantKeys(node) {
        const result = [];
        this._children(node).forEach(child => {
            result.push(this._key(child));
            result.push(...this._descendantKeys(child));
        });
        return result;
    }

    _checkState(node) {
        const descendants = this._descendantKeys(node);
        const all = [this._key(node), ...descendants];
        const checked = all.filter(key => (this.checkedKeys || []).some(item => String(item) === String(key))).length;
        if (!checked) return 0;
        if (checked === all.length) return 1;
        return 2;
    }

    _toggleExpand(node) {
        if (this.disabled || !this._children(node).length) return;
        const key = String(this._key(node));
        const expanded = !this._isExpanded(node);
        const keys = (this.expandedKeys || []).filter(item => String(item) !== key);
        if (expanded) keys.push(this._key(node));
        this.expandedKeys = keys;
        Pe.emit(this, 'pe-expand-change', {
            key: this._key(node),
            node,
            expanded,
        });
    }

    _handleSelect(node) {
        if (this.disabled || this._disabled(node)) return;
        if (this.checkable) {
            this._toggleCheck(node);
            return;
        }
        const key = this._key(node);
        let keys;
        if (this.multiple) {
            keys = (this.selectedKeys || []).slice();
            const at = keys.findIndex(item => String(item) === String(key));
            if (at > -1) keys.splice(at, 1);
            else keys.push(key);
        } else {
            keys = this._isSelected(node) ? [] : [key];
        }
        this.selectedKeys = keys;
        Pe.emit(this, 'pe-node-click', {
            key,
            node,
            selected: keys.some(item => String(item) === String(key)),
        });
    }

    _toggleCheck(node) {
        if (this.disabled || this._disabled(node)) return;
        const key = String(this._key(node));
        const willCheck = this._checkState(node) !== 1;
        const affected = [key, ...this._descendantKeys(node).map(item => String(item))];
        const checked = new Set((this.checkedKeys || []).map(item => String(item)));
        affected.forEach(item => {
            if (willCheck) checked.add(item);
            else checked.delete(item);
        });

        const parents = this._parentMap();
        let parent = parents.get(key);
        while (parent) {
            const parentKey = String(this._key(parent));
            const childKeys = this._children(parent).map(child => String(this._key(child)));
            if (childKeys.length && childKeys.every(childKey => checked.has(childKey))) checked.add(parentKey);
            else checked.delete(parentKey);
            parent = parents.get(parentKey);
        }

        const nodes = this._nodeMap();
        this.checkedKeys = [...checked].map(item => {
            const found = nodes.get(item);
            return found ? this._key(found) : item;
        });
        Pe.emit(this, 'pe-check-change', {
            key: this._key(node),
            node,
            checked: willCheck,
            checkedKeys: this.checkedKeys,
        });
    }

    _renderNodes(list, level = 0) {
        return (list || []).map(node => {
            const children = this._children(node);
            const expanded = this._isExpanded(node);
            const state = this.checkable ? this._checkState(node) : 0;
            return html`
                <div
                    class="pe-phone-tree-node ${this._isSelected(node) ? 'selected' : ''} ${this._disabled(node) ? 'disabled' : ''}"
                    style="padding-left:${level * 16 + 2}px"
                    role="treeitem"
                    aria-expanded=${children.length ? String(expanded) : 'false'}
                    @click=${() => this._handleSelect(node)}
                >
                    <button
                        type="button"
                        class="pe-phone-tree-toggle ${children.length ? '' : 'leaf'}"
                        @click=${event => {
                            event.stopPropagation();
                            this._toggleExpand(node);
                        }}
                    >${expanded ? '▾' : '▸'}</button>
                    ${this.checkable ? html`
                        <input
                            type="checkbox"
                            class="pe-phone-tree-check"
                            .checked=${state === 1}
                            .indeterminate=${state === 2}
                            @click=${event => event.stopPropagation()}
                            @change=${() => this._toggleCheck(node)}
                        />
                    ` : ''}
                    <span class="pe-phone-tree-label">${this._label(node)}</span>
                </div>
                ${expanded && children.length ? this._renderNodes(children, level + 1) : ''}
            `;
        });
    }

    render() {
        if (!(this.data || []).length) {
            return html`<div class="pe-phone-tree-empty">${this.emptyText}</div>`;
        }
        return html`<div class="pe-phone-tree" role="tree">${this._renderNodes(this.data)}</div>`;
    }
}

Pe.define('pe-phone-tree', PePhoneTree);
