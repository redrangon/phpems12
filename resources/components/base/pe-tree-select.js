// components/form/pe-tree-select.js
import {html, css} from 'lit';

class PeTreeSelect extends Pe.LitElement {
    static properties = {
        options: {type: Array},
        // value 仍然声明为 Array；实际存取通过下面的 getter/setter 做形态归一化
        value: {type: Array, attribute: false},
        multiple: {type: Boolean},
        showCheckbox: {type: Boolean},
        filterable: {type: Boolean},
        disabled: {type: Boolean},
        placeholder: {type: String},
        clearable: {type: Boolean},
        props: {type: Object},

        // ===== 与 pe-input 对齐的 label / 校验属性 =====
        name: {type: String},
        label: {type: String},
        labelPosition: {type: String, reflect: true, attribute: 'label-position'},
        labelWidth: {type: String, attribute: 'label-width'},
        required: {type: Boolean, reflect: true},
        help: {type: String},
        error: {type: String, reflect: true},
        rules: {type: String},

        // 内部状态
        _opened: {state: true},
        _searchText: {state: true},
        _filteredOptions: {state: true},
    };

    constructor() {
        super();
        this.options = [];
        this._value = [];
        this.multiple = false;
        this.showCheckbox = false;
        this.filterable = false;
        this.disabled = false;
        this.placeholder = '请选择';
        this.clearable = false;
        this.props = {label: 'label', value: 'value', children: 'children'};

        // ===== label / 校验 =====
        this.name = '';
        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.required = false;
        this.help = '';
        this.error = '';
        this.rules = '';

        // 内部状态
        this._opened = false;
        this._searchText = '';
        this._filteredOptions = [];

        this._handleGlobalClick = this._handleGlobalClick.bind(this);
        this._toggleDropdown = this._toggleDropdown.bind(this);
        this._handleNodeSelect = this._handleNodeSelect.bind(this);
        this._handleTreeChange = this._handleTreeChange.bind(this);
    }

    // ==================== value 归一化 getter / setter ====================
    // 保证 this.value 永远是数组；标量会被包成 [标量]，空值变成 []
    get value() {
        return this._value;
    }

    set value(v) {
        let next;
        if (Array.isArray(v)) {
            next = v;
        } else if (v === null || v === undefined || v === '') {
            next = [];
        } else {
            next = [v];
        }
        const old = this._value;
        this._value = next;
        this.requestUpdate('value', old);
    }

    connectedCallback() {
        super.connectedCallback();
        // 兜底：若在 upgrade 前就设置了标量 value，这里再归一化一次
        if (!Array.isArray(this._value)) {
            this.value = this._value;
        }
        this._filteredOptions = this._deepClone(this.options);
        document.addEventListener('click', this._handleGlobalClick);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('click', this._handleGlobalClick);
    }

    // pe-tree-select.js
    getValue() {
        if (this.multiple) {
            return this._value;                      // 多选：数组
        }
        return this._value.length > 0 ? this._value[0] : null;   // 单选：标量或 null
    }

    updated(changedProperties) {
        super.updated(changedProperties);

        // labelWidth -> CSS 变量（与 pe-input 一致）
        if (changedProperties.has('labelWidth')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-tree-select-label-width', this.labelWidth);
            } else {
                this.style.removeProperty('--pe-tree-select-label-width');
            }
        }

        if (changedProperties.has('options')) {
            this._filteredOptions = this._filterTree(this.options, this._searchText);
        }
        if (changedProperties.has('value')) {
            if (!Array.isArray(this._value)) {
                this.value = this._value;
            }
        }
        if (changedProperties.has('_searchText')) {
            this._filteredOptions = this._filterTree(this.options, this._searchText);
        }
    }

    // ==================== 工具方法 ====================

    _deepClone(data) {
        if (!data || !Array.isArray(data)) return [];
        try {
            return JSON.parse(JSON.stringify(data));
        } catch {
            return data;
        }
    }

    _filterTree(data, keyword) {
        if (!data || data.length === 0) return [];
        if (!keyword || keyword.trim() === '') {
            return this._deepClone(data);
        }
        const lowerKey = keyword.toLowerCase().trim();
        const {label, children} = this.props;
        const result = [];

        for (const node of data) {
            const labelValue = node[label];
            const hasChildren = node[children] && node[children].length > 0;
            const isMatch = String(labelValue).toLowerCase().includes(lowerKey);
            let newChildren = [];

            if (hasChildren) {
                newChildren = this._filterTree(node[children], keyword);
            }

            if (isMatch || newChildren.length > 0) {
                result.push({
                    ...node,
                    [children]: newChildren.length > 0 ? newChildren : (hasChildren ? node[children] : []),
                });
            }
        }
        return result;
    }

    // 统一转字符串比较，解决 number / string 混用
    _normalize(v) {
        return v === null || v === undefined ? '' : String(v);
    }

    _isSame(a, b) {
        return this._normalize(a) === this._normalize(b);
    }

    /**
     * 把 this.value 映射成树里实际存在的 key（类型跟随节点 key）。
     * 解决"显示文本对、但 pe-tree 不勾选"的问题。
     */
    _normalizeCheckedKeys(source = this._value) {
        const nodeKeyMap = new Map(); // String(key) -> 原始 key
        const walk = (nodes) => {
            if (!Array.isArray(nodes)) return;
            for (const n of nodes) {
                const k = n[this.props.value];
                if (k !== undefined && k !== null) {
                    nodeKeyMap.set(String(k), k);
                }
                if (n[this.props.children]) walk(n[this.props.children]);
            }
        };
        walk(this.options);

        const result = [];
        for (const v of source) {
            const s = String(v);
            if (nodeKeyMap.has(s)) {
                const original = nodeKeyMap.get(s);
                // 去重（按字符串判重）
                if (!result.some((x) => this._isSame(x, original))) {
                    result.push(original);
                }
            } else {
                // 树里找不到的 key 也保留（可能选项异步加载中），按原值
                if (!result.some((x) => this._isSame(x, v))) {
                    result.push(v);
                }
            }
        }
        return result;
    }

    // ==================== 核心逻辑 ====================

    _toggleDropdown(e) {
        if (this.disabled) return;
        if (e) e.stopPropagation();
        this._opened = !this._opened;
        if (this._opened) {
            setTimeout(() => {
                const input = this.shadowRoot?.querySelector('.search-input');
                if (input) input.focus();
            }, 50);
        }
    }

    _handleGlobalClick(e) {
        if (this._opened && !this.contains(e.target)) {
            this._opened = false;
        }
    }

    _handleNodeSelect(e) {
        e.stopPropagation();
        // 复选框模式下勾选态由 pe-change 统一驱动，行点击不再改 value
        if (this.showCheckbox || this.multiple) return;

        const detail = e.detail;
        const node = detail.node || detail;
        if (!node) return;

        const val = node[this.props.value];
        if (val === undefined || val === null) return;

        this.value = [val];
        this._opened = false;
        this._searchText = '';

        this._dispatchChange();
    }

    _handleTreeChange(e) {
        e.stopPropagation();
        if (!this.showCheckbox && !this.multiple) return;

        const detail = e.detail;
        if (!detail || !Array.isArray(detail.checkedKeys)) return;

        const next = this._normalizeCheckedKeys(detail.checkedKeys);
        const cur = this._value;
        if (next.length === cur.length && next.every((v, i) => this._isSame(v, cur[i]))) {
            return;
        }
        this.value = next;
        this._dispatchChange();
    }

    _handleClear(e) {
        e.stopPropagation();
        this.value = [];
        this._dispatchChange();
    }

    _dispatchChange() {
        const outValue = this.multiple
            ? this._value
            : (this._value && this._value.length > 0 ? this._value[0] : null);

        this.dispatchEvent(new CustomEvent('pe-change', {
            detail: {value: outValue, rawValue: this._value},
            bubbles: true,
            composed: true,
        }));
    }

    _getDisplayText() {
        const valArray = Array.isArray(this._value) ? this._value : [];
        if (valArray.length === 0) return '';

        const props = this.props;
        const options = this.options;

        const findLabel = (data, targetVal) => {
            if (!data || data.length === 0) return null;
            for (const item of data) {
                if (this._isSame(item[props.value], targetVal)) {
                    return item[props.label];
                }
                if (item[props.children] && item[props.children].length > 0) {
                    const res = findLabel(item[props.children], targetVal);
                    if (res) return res;
                }
            }
            return null;
        };

        const labels = valArray
            .map((v) => findLabel(options, v))
            .filter((label) => label !== null);

        return labels.length > 0 ? labels.join(', ') : '';
    }

    // ==================== label / message ====================

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label class="pe-tree-select__label ${this.required ? 'is-required' : ''}">
                ${this.label}
            </label>
        `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;
        return html`
            <div class="pe-tree-select__msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    // ==================== 渲染模板 ====================

    render() {
        const displayText = this._getDisplayText();
        const showClear = this.clearable && this._value.length > 0 && !this.disabled;
        const isOpened = this._opened;
        const isEmpty = !displayText || displayText === '';
        const checkedKeys = this._normalizeCheckedKeys();

        return html`
            <div class="pe-tree-select ${this.disabled ? 'is-disabled' : ''} ${this.error ? 'is-error' : ''}">
                ${this.renderLabel()}

                <div class="pe-tree-select__field">
                    <div class="select-input" @click="${this._toggleDropdown}">
                        <div class="select-value">
                            <span class="text-value ${isEmpty ? 'placeholder' : ''}">
                                ${isEmpty ? this.placeholder : displayText}
                            </span>
                            ${this.filterable ? html`
                                <input
                                        class="search-input"
                                        type="text"
                                        placeholder="${isEmpty ? this.placeholder : ''}"
                                        .value="${this._searchText}"
                                        @input="${(e) => this._searchText = e.target.value}"
                                        @click="${(e) => e.stopPropagation()}"
                                        ?disabled="${this.disabled}"
                                />
                            ` : ''}
                        </div>
                        ${showClear ? html`
                            <span class="icon-clear" @click="${this._handleClear}">
                                <pe-icon name="close"></pe-icon>
                            </span>
                        ` : ''}
                        <span class="icon-arrow ${isOpened ? 'is-reverse' : ''}" @click="${this._toggleDropdown}">
                            <pe-icon name="collapse"></pe-icon>
                        </span>
                    </div>

                    ${isOpened ? html`
                        <div class="dropdown-panel" @click="${(e) => e.stopPropagation()}">
                            <pe-tree
                                    .data="${this._filteredOptions}"
                                    .props="${this.props}"
                                    .checkedKeys="${checkedKeys}"
                                    .nodeKey="${this.props.value}"
                                    ?multiple="${this.multiple}"
                                    ?show-checkbox="${this.showCheckbox || this.multiple}"
                                    @pe-node-click="${this._handleNodeSelect}"
                                    @pe-change="${this._handleTreeChange}"
                            ></pe-tree>
                        </div>
                    ` : ''}

                    ${this.renderMessage()}
                </div>
            </div>
        `;
    }

    // ==================== 样式 ====================

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: inherit;
            font-size: 14px;
            color: var(--pe-text-color, #1f2937);
            --pe-tree-select-label-width: auto;
            --pe-tree-select-control-height: 36px;
        }

        :host([label-position='left']) {
            display: inline-flex;
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-tree-select {
            position: relative;
            width: 100%;
            font-size: 14px;
            display: flex;
            flex-direction: column;
        }

        :host([label-position='left']) .pe-tree-select {
            flex-direction: row;
            align-items: flex-start;
            width: 100%;
        }

        .pe-tree-select__label {
            display: inline-flex;
            align-items: center;
            min-height: var(--pe-tree-select-control-height);
            margin-bottom: 4px;
            color: var(--pe-text-color, #1f2937);
            font-size: var(--pe-font-size, 14px);
            line-height: 42px;
            cursor: default;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-tree-select__label {
            flex: 0 0 var(--pe-tree-select-label-width, auto);
            width: var(--pe-tree-select-label-width, auto);
            max-width: var(--pe-tree-select-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .pe-tree-select__label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
            flex-shrink: 0;
        }

        .pe-tree-select__field {
            position: relative;
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        .is-disabled .select-input {
            background-color: #f5f7fa;
            border-color: #e4e7ed;
            cursor: not-allowed;
            color: #c0c4cc;
        }

        .is-disabled .select-input:hover {
            border-color: #e4e7ed;
        }

        .select-input {
            display: flex;
            align-items: center;
            min-height: var(--pe-tree-select-control-height);
            padding: 3px 8px;
            border: 1px solid #dcdfe6;
            border-radius: 4px;
            background: #fff;
            cursor: pointer;
            transition: all 0.2s;
            box-sizing: border-box;
        }

        .select-input:hover {
            border-color: #c0c4cc;
        }

        .select-input:focus-within {
            border-color: var(--pe-color-primary, #409eff);
            box-shadow: 0 0 0 2px rgba(64, 158, 255, 0.1);
        }

        .pe-tree-select.is-error .select-input {
            border-color: var(--pe-color-danger, #ef4444);
        }

        .select-value {
            flex: 1;
            display: flex;
            align-items: center;
            overflow: hidden;
            min-height: calc(var(--pe-tree-select-control-height) - 2px);
            gap: 4px;
        }

        .text-value {
            flex: 1;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
            color: #606266;
            min-height: calc(var(--pe-tree-select-control-height) - 2px);
            line-height: calc(var(--pe-tree-select-control-height) - 2px);
        }

        .text-value.placeholder {
            color: #c0c4cc;
        }

        .search-input {
            flex: 1;
            border: none;
            outline: none;
            background: transparent;
            color: #606266;
            font-size: 14px;
            height: calc(var(--pe-tree-select-control-height) - 2px);
            min-width: 50px;
            padding: 0;
        }

        .search-input::placeholder {
            color: #c0c4cc;
        }

        .search-input:disabled {
            cursor: not-allowed;
            color: #c0c4cc;
        }

        .icon-arrow {
            margin-left: 4px;
            color: #c0c4cc;
            font-size: 12px;
            transition: transform 0.3s;
            user-select: none;
            display: flex;
            align-items: center;
            flex-shrink: 0;
            transform: rotate(180deg);
        }

        .icon-arrow.is-reverse {
            transform: rotate(180deg);
        }

        .icon-clear {
            margin-left: 4px;
            color: #c0c4cc;
            cursor: pointer;
            display: flex;
            align-items: center;
            flex-shrink: 0;
            font-size: 14px;
        }

        .icon-clear:hover {
            color: #909399;
        }

        .dropdown-panel {
            position: absolute;
            top: calc(100% + 4px);
            left: 0;
            width: 100%;
            max-height: 300px;
            overflow-y: auto;
            background: #fff;
            border: 1px solid #e4e7ed;
            border-radius: 4px;
            box-shadow: 0 2px 12px 0 rgba(0, 0, 0, 0.1);
            z-index: 2000;
            box-sizing: border-box;
            padding: 4px 0;
        }

        .dropdown-panel::-webkit-scrollbar {
            width: 6px;
        }

        .dropdown-panel::-webkit-scrollbar-track {
            background: #f5f7fa;
            border-radius: 4px;
        }

        .dropdown-panel::-webkit-scrollbar-thumb {
            background: #dcdfe6;
            border-radius: 4px;
        }

        .dropdown-panel::-webkit-scrollbar-thumb:hover {
            background: #c0c4cc;
        }

        .pe-tree-select__msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-tree-select__msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }
    `;
}

Pe.define('pe-tree-select', PeTreeSelect);