// components/base/pe-tree.js
import {html, css} from 'lit';

class PeTreeNode extends Pe.LitElement {
    static properties = {
        node: {type: Object},
        nodeKey: {type: String},
        props: {type: Object},
        level: {type: Number},
        multiple: {type: Boolean},
        checkable: {type: Boolean},
        selectedKeys: {type: Array},
        checkedKeys: {type: Array},
        expandedKeys: {type: Array},

        // 内部状态
        _isExpanded: {type: Boolean, state: true},
    };

    static styles = css`
        :host {
            display: block;
            font-family: var(--pe-font-family, sans-serif);
            font-size: var(--pe-font-size, 14px);
        }

        .pe-tree-node {
            display: flex;
            align-items: center;
            padding: 4px 0;
            cursor: pointer;
            border-radius: var(--pe-border-radius, 4px);
            transition: background 0.15s;
        }

        .pe-tree-node:hover {
            background: var(--pe-bg-hover, #f3f4f6);
        }

        .pe-tree-node.selected {
            background: var(--pe-color-primary-light, #eef2ff);
        }

        .pe-tree-node.disabled {
            color: var(--pe-text-disabled, #9ca3af);
            cursor: not-allowed;
        }

        .pe-tree-node.disabled:hover {
            background: transparent;
        }

        /* 展开箭头 */

        .pe-tree-node__expand {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 20px;
            height: 20px;
            flex-shrink: 0;
            transition: transform 0.2s;
            color: var(--pe-text-secondary, #6b7280);
            font-size: 10px;
            transform: rotate(90deg);
            margin-left: 10px;
        }

        .pe-tree-node__expand.expanded {
            transform: rotate(180deg);
        }

        .pe-tree-node__expand.leaf {
            visibility: hidden;
        }

        /* 复选框 */

        .pe-tree-node__checkbox {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 16px;
            height: 16px;
            border: 1px solid var(--pe-border-color, #d1d5db);
            border-radius: 3px;
            margin-right: 6px;
            flex-shrink: 0;
            background: var(--pe-bg-color, #fff);
            transition: all 0.15s;
        }

        .pe-tree-node__checkbox.checked {
            background: var(--pe-color-primary, #4f46e5);
            border-color: var(--pe-color-primary, #4f46e5);
            color: #fff;
            font-size: 10px;
        }

        .pe-tree-node__checkbox.indeterminate {
            border-color: var(--pe-color-primary, #4f46e5);
            background: var(--pe-color-primary, #4f46e5);
            color: #fff;
            font-size: 10px;
        }

        /* 节点标签 */

        .pe-tree-node__label {
            flex: 1;
            min-width: 0;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
            padding: 2px 4px;
        }

        /* 子节点容器 */

        .pe-tree-node__children {
            padding-left: 20px;
        }

        .pe-tree-node__children.collapsed {
            display: none;
        }
    `;

    constructor() {
        super();
        this.node = null;
        this.nodeKey = 'id';
        this.props = null;
        this.level = 0;
        this.multiple = false;
        this.checkable = false;
        this.selectedKeys = [];
        this.checkedKeys = [];
        this.expandedKeys = [];
        this._isExpanded = false;
    }

    get _key() {
        return this.node?.[this.nodeKey];
    }

    get _childrenField() {
        return this.props?.children || 'children';
    }

    get _labelField() {
        return this.props?.label || 'label';
    }

    get _children() {
        return this.node?.[this._childrenField] || [];
    }

    get _hasChildren() {
        return this._children.length > 0;
    }

    get _isDisabled() {
        return !!this.node?.disabled;
    }

    get _isSelected() {
        return this.selectedKeys.includes(this._key);
    }

    get _isChecked() {
        return this.checkedKeys.includes(this._key);
    }

    /**
     * 判断是否为半选状态（子节点部分选中）
     */
    get _isIndeterminate() {
        if (!this._hasChildren || !this.checkable) return false;
        const childKeys = this._getAllChildKeys(this._children);
        if (childKeys.length === 0) return false;
        const checkedCount = childKeys.filter(k => this.checkedKeys.includes(k)).length;
        return checkedCount > 0 && checkedCount < childKeys.length;
    }

    updated(changed) {
        if (changed.has('expandedKeys') || changed.has('node')) {
            const key = this.node?.[this.nodeKey];
            this._isExpanded = key != null && this.expandedKeys.includes(key);
        }
    }

    /**
     * 递归获取所有后代节点的 key
     */
    _getAllChildKeys(children) {
        const keys = [];
        const childField = this._childrenField;
        const traverse = (nodes) => {
            for (const n of nodes) {
                keys.push(n[this.nodeKey]);
                if (n[childField] && n[childField].length > 0) {
                    traverse(n[childField]);
                }
            }
        };
        traverse(children);
        return keys;
    }

    _toggleExpand(e) {
        e.stopPropagation();
        if (!this._hasChildren) return;

        const newExpanded = !this._isExpanded;
        this._isExpanded = newExpanded;

        Pe.emit(this, 'pe-expand-change', {
            key: this._key,
            node: this.node,
            expanded: newExpanded,
        });
    }

    _handleClick(e) {
        if (this._isDisabled) return;

        Pe.emit(this, 'pe-node-click', {
            key: this._key,
            node: this.node,
            selected: !this._isSelected,
        });
    }

    _handleCheck(e) {
        e.stopPropagation();
        if (this._isDisabled) return;

        const willCheck = !this._isChecked;
        // 收集当前节点及所有后代节点的 key
        const affectedKeys = [this._key, ...this._getAllChildKeys(this._children)];

        Pe.emit(this, 'pe-check-change', {
            key: this._key,
            node: this.node,
            checked: willCheck,
            affectedKeys,
        });
    }

    render() {
        const indent = this.level * 0; // 缩进由外层 padding-left 控制

        return html`
            <div
                    class="pe-tree-node ${this._isSelected ? 'selected' : ''} ${this._isDisabled ? 'disabled' : ''}"
                    @click=${this._handleClick}
            >
                <!-- 展开箭头 -->
                <span
                        class="pe-tree-node__expand ${this._isExpanded ? 'expanded' : ''} ${!this._hasChildren ? 'leaf' : ''}"
                        @click=${this._toggleExpand}
                ><pe-icon name="collapse"></pe-icon></span>

                <!-- 复选框 -->
                ${this.checkable ? html`
                    <span
                            class="pe-tree-node__checkbox ${this._isChecked ? 'checked' : ''} ${this._isIndeterminate ? 'indeterminate' : ''}"
                            @click=${this._handleCheck}
                    >
            ${this._isChecked ? '✓' : (this._isIndeterminate ? '–' : '')}
          </span>
                ` : ''}

                <!-- 标签 -->
                <span class="pe-tree-node__label">${this.node?.[this._labelField] ?? ''}</span>
            </div>

            <!-- 子节点 -->
            ${this._hasChildren ? html`
                <div class="pe-tree-node__children ${this._isExpanded ? '' : 'collapsed'}">
                    ${this._children.map(child => html`
                        <pe-tree-node
                                .node=${child}
                                .nodeKey=${this.nodeKey}
                                .props=${this.props}
                                .level=${this.level + 1}
                                .multiple=${this.multiple}
                                .checkable=${this.checkable}
                                .selectedKeys=${this.selectedKeys}
                                .checkedKeys=${this.checkedKeys}
                                .expandedKeys=${this.expandedKeys}
                        ></pe-tree-node>
                    `)}
                </div>
            ` : ''}
        `;
    }
}

class PeTree extends Pe.LitElement {
    static properties = {
        data: {type: Array},
        nodeKey: {type: String},
        props: {type: Object, attribute: false},
        multiple: {type: Boolean, reflect: true},
        checkable: {type: Boolean, reflect: true},
        showCheckbox: {type: Boolean, attribute: 'show-checkbox', reflect: true},
        checkedKeys: {type: Array, attribute: false},
        defaultExpandAll: {type: Boolean, attribute: 'default-expand-all'},
        defaultExpandedKeys: {type: Array, attribute: false},
        defaultCheckedKeys: {type: Array, attribute: false},
        defaultSelectedKeys: {type: Array, attribute: false},

        // 内部状态
        _selectedKeys: {type: Array, state: true},
        _checkedKeys: {type: Array, state: true},
        _expandedKeys: {type: Array, state: true},
    };

    static styles = css`
        :host {
            display: block;
            font-family: var(--pe-font-family, sans-serif);
            font-size: var(--pe-font-size, 14px);
            color: var(--pe-text-color, #1f2937);
        }

        .pe-tree {
            padding: 4px 0;
        }
    `;

    constructor() {
        super();
        this.data = [];
        this.nodeKey = 'id';
        this.props = null;
        this.multiple = false;
        this.checkable = false;
        this.showCheckbox = false;
        this.checkedKeys = null;
        this.defaultExpandAll = false;
        this.defaultExpandedKeys = [];
        this.defaultCheckedKeys = [];
        this.defaultSelectedKeys = [];

        this._selectedKeys = [];
        this._checkedKeys = [];
        this._expandedKeys = [];

        this._handleNodeClick = this._handleNodeClick.bind(this);
        this._handleCheckChange = this._handleCheckChange.bind(this);
        this._handleExpandChange = this._handleExpandChange.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        this.addEventListener('pe-node-click', this._handleNodeClick);
        this.addEventListener('pe-check-change', this._handleCheckChange);
        this.addEventListener('pe-expand-change', this._handleExpandChange);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this.removeEventListener('pe-node-click', this._handleNodeClick);
        this.removeEventListener('pe-check-change', this._handleCheckChange);
        this.removeEventListener('pe-expand-change', this._handleExpandChange);
    }

    firstUpdated() {
        this._initState();
    }

    get _checkable() {
        return this.checkable || this.showCheckbox;
    }

    willUpdate(changed) {
        if (changed.has('checkedKeys')) {
            this._applyControlledChecked();
        }
        if (changed.has('data') && this.data.length > 0) {
            this._initState();
        }
    }

    /**
     * 初始化内部状态
     */
    _initState() {
        // 默认展开
        if (this.defaultExpandAll) {
            this._expandedKeys = this._getAllKeys(this.data);
        } else if (this.defaultExpandedKeys.length > 0) {
            this._expandedKeys = [...this.defaultExpandedKeys];
        }

        // 默认选中
        if (this.defaultSelectedKeys.length > 0) {
            this._selectedKeys = [...this.defaultSelectedKeys];
        }

        // 默认勾选
        if (this.defaultCheckedKeys.length > 0) {
            this._checkedKeys = [...this.defaultCheckedKeys];
        }

        // 受控勾选优先于默认值
        this._applyControlledChecked();
    }

    /**
     * 受控模式：checkedKeys 为数组时以外部值为准（空数组同样生效，可用于清空）
     */
    _applyControlledChecked() {
        if (!Array.isArray(this.checkedKeys)) return;
        const next = this.checkedKeys;
        const cur = this._checkedKeys;
        if (next.length === cur.length && next.every((k, i) => String(k) === String(cur[i]))) {
            return;
        }
        this._checkedKeys = [...next];
    }

    /**
     * 递归获取所有节点 key
     */
    _getAllKeys(nodes) {
        const keys = [];
        const childField = this.props?.children || 'children';
        const traverse = (list) => {
            for (const n of list) {
                keys.push(n[this.nodeKey]);
                if (n[childField] && n[childField].length > 0) {
                    traverse(n[childField]);
                }
            }
        };
        traverse(nodes);
        return keys;
    }

    /**
     * 处理节点点击
     */
    _handleNodeClick(e) {
        e.stopPropagation();
        const {key, selected} = e.detail;

        if (this.multiple) {
            if (selected) {
                if (!this._selectedKeys.includes(key)) {
                    this._selectedKeys = [...this._selectedKeys, key];
                }
            } else {
                this._selectedKeys = this._selectedKeys.filter(k => k !== key);
            }
        } else {
            this._selectedKeys = selected ? [key] : [];
        }

        Pe.emit(this, 'pe-change', {
            selectedKeys: this._selectedKeys,
            checkedKeys: this._checkedKeys,
        });
    }

    /**
     * 处理勾选变化
     */
    _handleCheckChange(e) {
        e.stopPropagation();
        const {checked, affectedKeys} = e.detail;

        if (checked) {
            // 添加所有受影响的 key
            const newKeys = new Set([...this._checkedKeys, ...affectedKeys]);
            this._checkedKeys = [...newKeys];
        } else {
            // 移除所有受影响的 key
            const removeSet = new Set(affectedKeys);
            this._checkedKeys = this._checkedKeys.filter(k => !removeSet.has(k));
        }

        Pe.emit(this, 'pe-change', {
            selectedKeys: this._selectedKeys,
            checkedKeys: this._checkedKeys,
        });
    }

    /**
     * 处理展开变化
     */
    _handleExpandChange(e) {
        e.stopPropagation();
        const {key, expanded} = e.detail;

        if (expanded) {
            if (!this._expandedKeys.includes(key)) {
                this._expandedKeys = [...this._expandedKeys, key];
            }
        } else {
            this._expandedKeys = this._expandedKeys.filter(k => k !== key);
        }
    }

    // ---- 公开方法 ----

    /** 获取当前选中的 keys */
    getSelectedKeys() {
        return [...this._selectedKeys];
    }

    /** 获取当前勾选的 keys */
    getCheckedKeys() {
        return [...this._checkedKeys];
    }

    /** 设置勾选的 keys */
    setCheckedKeys(keys) {
        this._checkedKeys = [...keys];
    }

    /** 展开全部 */
    expandAll() {
        this._expandedKeys = this._getAllKeys(this.data);
    }

    /** 折叠全部 */
    collapseAll() {
        this._expandedKeys = [];
    }

    render() {
        return html`
            <div class="pe-tree" role="tree">
                ${this.data.map(node => html`
                    <pe-tree-node
                            .node=${node}
                            .nodeKey=${this.nodeKey}
                            .props=${this.props}
                            .level=${0}
                            .multiple=${this.multiple}
                            .checkable=${this._checkable}
                            .selectedKeys=${this._selectedKeys}
                            .checkedKeys=${this._checkedKeys}
                            .expandedKeys=${this._expandedKeys}
                    ></pe-tree-node>
                `)}
            </div>
        `;
    }
}

Pe.define('pe-tree-node', PeTreeNode);
Pe.define('pe-tree', PeTree);