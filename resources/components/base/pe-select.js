// components/base/pe-select.js
import {html, css} from 'lit';
import {classMap} from 'lit/directives/class-map.js';

let _uid = 0;
const nextId = () => `pe-select-${++_uid}`;

const DEFAULT_LABEL_WIDTH = '80px';

export class PeSelect extends Pe.LitElement {
    static properties = {
        multiple: {type: Boolean, reflect: true},
        disabled: {type: Boolean, reflect: true},
        clearable: {type: Boolean, reflect: true},
        filterable: {type: Boolean, reflect: true},
        required: {type: Boolean, reflect: true},
        placeholder: {type: String},
        size: {type: String, reflect: true},
        name: {type: String},

        label: {type: String},
        labelPosition: {type: String, reflect: true, attribute: 'label-position'},
        labelWidth: {type: String, attribute: 'label-width'},
        help: {type: String},
        error: {type: String},

        options: {type: Array, attribute: false},
        value: {type: Array, attribute: false},
        filterMethod: {type: Function, attribute: false},

        rules: {type: String},

        _isOpen: {type: Boolean, state: true},
        _searchKeyword: {type: String, state: true},
        _highlightIndex: {type: Number, state: true},
    };

    static styles = css`
        :host {
            display: inline-block;
            position: relative;
            width: 100%;
            font-family: var(--pe-font-family, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif);
            font-size: var(--pe-font-size, 14px);
            color: var(--pe-text-color, #1f2937);
            --select-height: 42px;
            --select-font-size: 14px;
            --select-padding: 0 32px 0 12px;
            --pe-select-label-width: auto;
        }

        :host([size='small']) {
            --select-height: 28px;
            --select-font-size: 12px;
            --select-padding: 0 28px 0 8px;
        }

        :host([size='large']) {
            --select-height: 44px;
            --select-font-size: 16px;
            --select-padding: 0 36px 0 16px;
        }

        :host([disabled]) {
            opacity: 0.5;
            pointer-events: none;
        }

        /* ---- 外层容器：label + field ---- */

        .pe-select__wrap {
            display: flex;
            flex-direction: column;
            width: 100%;
        }

        :host([label-position='left']) .pe-select__wrap {
            flex-direction: row;
            align-items: flex-start;
        }

        /* ---- label ---- */

        .pe-select__label {
            display: inline-flex;
            align-items: center;
            min-height: var(--select-height);
            margin-bottom: 4px;
            color: var(--pe-text-color, #1f2937);
            font-size: var(--pe-font-size, 14px);
            line-height: 42px;
            cursor: default;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-select__label {
            flex: 0 0 var(--pe-select-label-width, auto);
            width: var(--pe-select-label-width, auto);
            max-width: var(--pe-select-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .pe-select__label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
            flex-shrink: 0;
        }

        /* ---- field：定位参照，触发器 + 下拉 + msg ---- */

        .pe-select__field {
            position: relative;
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        /* ---- 触发器 ---- */

        .pe-select__trigger {
            display: flex;
            align-items: center;
            min-height: var(--select-height);
            padding: var(--select-padding);
            border: 1px solid var(--pe-border-color, #d1d5db);
            border-radius: var(--pe-border-radius, 4px);
            background: var(--pe-bg-color, #fff);
            cursor: pointer;
            transition: border-color 0.15s, box-shadow 0.15s;
            position: relative;
            user-select: none;
            box-sizing: border-box;
        }

        .pe-select__trigger:hover {
            border-color: var(--pe-color-primary, #4f46e5);
        }

        :host([disabled]) .pe-select__trigger:hover {
            border-color: var(--pe-border-color, #d1d5db);
        }

        .pe-select__trigger--open {
            border-color: var(--pe-color-primary, #4f46e5);
            box-shadow: 0 0 0 2px var(--pe-color-primary-light, rgba(79, 70, 229, 0.1));
        }

        :host([error]) .pe-select__trigger {
            border-color: var(--pe-color-danger, #ef4444);
        }

        .pe-select__value-wrapper {
            flex: 1;
            min-width: 0;
            display: flex;
            align-items: center;
        }

        .pe-select__placeholder {
            color: var(--pe-text-placeholder, #9ca3af);
            flex: 1;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
            font-size: var(--select-font-size);
        }

        .pe-select__value {
            flex: 1;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
            font-size: var(--select-font-size);
        }

        .pe-select__tags {
            display: flex;
            flex-wrap: wrap;
            gap: 4px;
            flex: 1;
            min-width: 0;
            padding: 4px 0;
        }

        .pe-select__tag {
            display: inline-flex;
            align-items: center;
            gap: 4px;
            padding: 0 8px;
            height: 22px;
            background: var(--pe-bg-secondary, #f3f4f6);
            border-radius: 3px;
            font-size: 12px;
            color: var(--pe-text-color, #1f2937);
            max-width: 200px;
        }

        .pe-select__tag-label {
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-select__tag-close {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 14px;
            height: 14px;
            border-radius: 50%;
            cursor: pointer;
            font-size: 10px;
            color: var(--pe-text-secondary, #6b7280);
            transition: background 0.15s, color 0.15s;
            flex-shrink: 0;
        }

        .pe-select__tag-close:hover {
            background: var(--pe-text-secondary, #6b7280);
            color: #fff;
        }

        .pe-select__suffix {
            position: absolute;
            right: 8px;
            top: 50%;
            transform: translateY(-50%);
            display: flex;
            align-items: center;
            gap: 4px;
        }

        .pe-select__arrow {
            width: 16px;
            height: 16px;
            color: var(--pe-text-placeholder, #9ca3af);
            transition: transform 0.2s;
            transform: rotate(180deg);
        }

        .pe-select__arrow--open {
            transform: rotate(180deg);
        }

        .pe-select__clear {
            width: 16px;
            height: 16px;
            color: var(--pe-text-placeholder, #9ca3af);
            cursor: pointer;
            display: none;
        }

        .pe-select__trigger:hover .pe-select__clear--visible {
            display: block;
        }

        .pe-select__clear:hover {
            color: var(--pe-text-color, #1f2937);
        }

        /* ---- 下拉面板：相对 .pe-select__field 定位 ---- */

        .pe-select__dropdown {
            position: absolute;
            top: calc(100% + 4px);
            left: 0;
            right: 0;
            width: 100%;
            background: var(--pe-bg-color, #fff);
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 4px);
            box-shadow: 0 4px 12px rgba(0, 0, 0, 0.1);
            z-index: var(--pe-z-index-dropdown, 1000);
            max-height: 260px;
            display: flex;
            flex-direction: column;
            overflow: hidden;
            box-sizing: border-box;
        }

        .pe-select__search {
            padding: 8px 12px;
            border-bottom: 1px solid var(--pe-border-color, #e5e7eb);
            flex-shrink: 0;
        }

        .pe-select__search-input {
            width: 100%;
            padding: 6px 10px;
            border: 1px solid var(--pe-border-color, #d1d5db);
            border-radius: var(--pe-border-radius, 4px);
            font-size: var(--pe-font-size, 14px);
            outline: none;
            transition: border-color 0.15s;
            background: var(--pe-bg-color, #fff);
            color: var(--pe-text-color, #1f2937);
            box-sizing: border-box;
        }

        .pe-select__search-input:focus {
            border-color: var(--pe-color-primary, #4f46e5);
            box-shadow: 0 0 0 2px var(--pe-color-primary-light, rgba(79, 70, 229, 0.1));
        }

        .pe-select__search-input::placeholder {
            color: var(--pe-text-placeholder, #9ca3af);
        }

        .pe-select__options {
            list-style: none;
            margin: 0;
            padding: 4px 0;
            overflow-y: auto;
            flex: 1;
        }

        .pe-select__option {
            padding: 8px 12px;
            cursor: pointer;
            font-size: var(--pe-font-size, 14px);
            transition: background 0.1s;
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .pe-select__option:hover,
        .pe-select__option--highlight {
            background: var(--pe-bg-hover, #f3f4f6);
        }

        .pe-select__option--selected {
            color: var(--pe-color-primary, #4f46e5);
            font-weight: 500;
        }

        .pe-select__option--disabled {
            color: var(--pe-text-disabled, #d1d5db);
            cursor: not-allowed;
        }

        .pe-select__option--disabled:hover {
            background: transparent;
        }

        .pe-select__option-check {
            width: 16px;
            height: 16px;
            flex-shrink: 0;
            color: var(--pe-color-primary, #4f46e5);
        }

        .pe-select__option-label {
            flex: 1;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-select__group-title {
            padding: 8px 12px 4px;
            font-size: 12px;
            color: var(--pe-text-secondary, #6b7280);
            font-weight: 500;
        }

        .pe-select__empty {
            padding: 16px;
            text-align: center;
            color: var(--pe-text-secondary, #6b7280);
            font-size: 13px;
        }

        .pe-select__msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-select__msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }

        .pe-select__native {
            position: absolute;
            width: 0;
            height: 0;
            opacity: 0;
            pointer-events: none;
        }
    `;

    constructor() {
        super();
        this.multiple = false;
        this.disabled = false;
        this.clearable = false;
        this.filterable = false;
        this.required = false;
        this.placeholder = '请选择';
        this.size = 'default';
        this.name = '';

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';

        this.options = [];
        this.value = this.multiple ? [] : '';
        this.filterMethod = null;

        this._isOpen = false;
        this._searchKeyword = '';
        this._highlightIndex = -1;
        this._triggerId = nextId();

        this._flatCache = null;
        this._flatCacheSource = null;
        this._filteredCache = null;
        this._filteredCacheKey = null;

        this._handleDocumentClick = this._handleDocumentClick.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        document.addEventListener('click', this._handleDocumentClick, true);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('click', this._handleDocumentClick, true);
    }

    updated(changedProperties) {
        super.updated(changedProperties);

        if (changedProperties.has('labelWidth') || changedProperties.has('labelPosition')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-select-label-width', this.labelWidth);
            } else if (this.labelPosition === 'left') {
                this.style.setProperty('--pe-select-label-width', DEFAULT_LABEL_WIDTH);
            } else {
                this.style.removeProperty('--pe-select-label-width');
            }
        }
        if (changedProperties.has('multiple')) {
            if (this.multiple && !Array.isArray(this.value)) {
                this.value = this.value ? [this.value] : [];
            } else if (!this.multiple && Array.isArray(this.value)) {
                this.value = this.value[0] || '';
            }
        }
    }

    get _flatOptions() {
        if (this._flatCache && this._flatCacheSource === this.options) {
            return this._flatCache;
        }
        const result = [];
        for (const opt of this.options) {
            if (opt.children) {
                for (const child of opt.children) {
                    result.push({...child, _group: opt.group});
                }
            } else {
                result.push(opt);
            }
        }
        this._flatCache = result;
        this._flatCacheSource = this.options;
        return result;
    }

    get _filteredOptions() {
        const keyword = this._searchKeyword.trim().toLowerCase();
        const cacheKey = keyword + '|' + (this.filterMethod ? 'custom' : 'default');
        if (this._filteredCache && this._filteredCacheKey === cacheKey) {
            return this._filteredCache;
        }
        let result;
        if (!keyword) {
            result = this._flatOptions;
        } else if (this.filterMethod) {
            result = this.filterMethod(keyword, this._flatOptions);
        } else {
            result = this._flatOptions.filter((opt) => {
                const label = String(opt.label || '').toLowerCase();
                return label.includes(keyword);
            });
        }
        this._filteredCache = result;
        this._filteredCacheKey = cacheKey;
        return result;
    }

    get _selectedLabelList() {
        const flat = this._flatOptions;
        const vals = Array.isArray(this.value) ? this.value : [];
        return vals.map(v => {
            const target = this._normalize(v);
            const opt = flat.find(o => this._normalize(o.value) === target);
            return opt ? opt.label : v;
        });
    }

    get _selectedLabel() {
        const target = this._normalize(this.value);
        const opt = this._flatOptions.find(o => this._normalize(o.value) === target);
        return opt ? opt.label : '';
    }

    _normalize(v) {
        return v === null || v === undefined ? '' : String(v);
    }

    _isSelected(optValue) {
        const v = this._normalize(optValue);
        if (this.multiple) {
            return Array.isArray(this.value) && this.value.map(x => this._normalize(x)).includes(v);
        }
        return this._normalize(this.value) === v;
    }

    get _hasValue() {
        if (this.multiple) {
            return Array.isArray(this.value) && this.value.length > 0;
        }
        return this.value !== '' && this.value !== null && this.value !== undefined;
    }

    _handleDocumentClick(e) {
        if (!this._isOpen) return;
        const path = e.composedPath ? e.composedPath() : [];
        if (!path.includes(this)) {
            this._close();
        }
    }

    _handleTriggerClick() {
        if (this.disabled) return;
        if (this._isOpen) {
            this._close();
        } else {
            this._open();
        }
    }

    _open() {
        this._isOpen = true;
        this._searchKeyword = '';
        this._highlightIndex = -1;
        Pe.emit(this, 'pe-visible-change', {visible: true});

        if (this.filterable) {
            this.updateComplete.then(() => {
                const input = this.renderRoot.querySelector('.pe-select__search-input');
                if (input) input.focus();
            });
        }
    }

    _close() {
        this._isOpen = false;
        this._searchKeyword = '';
        this._highlightIndex = -1;
        Pe.emit(this, 'pe-visible-change', {visible: false});
    }

    _handleSearchInput(e) {
        this._searchKeyword = e.target.value;
        this._highlightIndex = -1;
        Pe.emit(this, 'pe-search', {keyword: this._searchKeyword});
    }

    _handleOptionClick(opt) {
        if (opt.disabled) return;
        if (this.multiple) {
            const current = Array.isArray(this.value) ? [...this.value] : [];
            const idx = current.indexOf(opt.value);
            if (idx > -1) current.splice(idx, 1);
            else current.push(opt.value);
            this.value = current;
            Pe.emit(this, 'pe-change', this.value);
        } else {
            this.value = opt.value;
            Pe.emit(this, 'pe-change', this.value);
            this._close();
        }
    }

    _handleTagRemove(e, val) {
        e.stopPropagation();
        if (this.disabled) return;
        const current = Array.isArray(this.value) ? [...this.value] : [];
        const idx = current.indexOf(val);
        if (idx > -1) {
            current.splice(idx, 1);
            this.value = current;
            Pe.emit(this, 'pe-change', this.value);
        }
    }

    _handleClear(e) {
        e.stopPropagation();
        if (this.disabled) return;
        this.value = this.multiple ? [] : '';
        this._searchKeyword = '';
        Pe.emit(this, 'pe-change', this.value);
    }

    _handleKeydown(e) {
        if (!this._isOpen) {
            if (e.key === 'Enter' || e.key === ' ' || e.key === 'ArrowDown') {
                e.preventDefault();
                this._open();
            }
            return;
        }
        const filtered = this._filteredOptions;
        switch (e.key) {
            case 'ArrowDown':
                e.preventDefault();
                if (filtered.length === 0) return;
                this._highlightIndex = Math.min(this._highlightIndex + 1, filtered.length - 1);
                this._scrollToHighlight();
                break;
            case 'ArrowUp':
                e.preventDefault();
                if (filtered.length === 0) return;
                this._highlightIndex = Math.max(this._highlightIndex - 1, 0);
                this._scrollToHighlight();
                break;
            case 'Enter':
                e.preventDefault();
                if (this._highlightIndex >= 0 && this._highlightIndex < filtered.length) {
                    this._handleOptionClick(filtered[this._highlightIndex]);
                }
                break;
            case 'Escape':
                e.preventDefault();
                this._close();
                break;
        }
    }

    _scrollToHighlight() {
        this.updateComplete.then(() => {
            const el = this.renderRoot.querySelector('.pe-select__option--highlight');
            if (el) el.scrollIntoView({block: 'nearest'});
        });
    }

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label
                    class="pe-select__label ${this.required ? 'is-required' : ''}"
                    for=${this._triggerId}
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
            <div class="pe-select__msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    render() {
        return html`
            ${this.name ? this._renderNativeSelect() : ''}

            <div class="pe-select__wrap">
                ${this.renderLabel()}

                <div class="pe-select__field">
                    <div
                            id=${this._triggerId}
                            class="pe-select__trigger ${classMap({
                                'pe-select__trigger--open': this._isOpen,
                            })}"
                            role="combobox"
                            aria-expanded="${this._isOpen}"
                            aria-haspopup="listbox"
                            tabindex="${this.disabled ? '-1' : '0'}"
                            @click="${this._handleTriggerClick}"
                            @keydown="${this._handleKeydown}"
                    >
                        <div class="pe-select__value-wrapper">
                            ${this._renderValueContent()}
                        </div>

                        <div class="pe-select__suffix">
                            ${this.clearable && this._hasValue
                                    ? html`
                                        <span class="pe-select__clear pe-select__clear--visible" @click="${this._handleClear}">
                                            <pe-icon name="close"></pe-icon>
                                        </span>
                                    `
                                    : ''}
                            <span class="pe-select__arrow ${classMap({
                                'pe-select__arrow--open': this._isOpen,
                            })}">
                                <pe-icon name="collapse"></pe-icon>
                            </span>
                        </div>
                    </div>

                    <!-- 下拉面板放在 field 内部，相对 field 定位 -->
                    ${this._renderDropdown()}

                    ${this.renderMessage()}
                </div>
            </div>
        `;
    }

    _renderValueContent() {
        if (this.multiple) {
            const labels = this._selectedLabelList;
            if (labels.length === 0) {
                return html`<span class="pe-select__placeholder">${this.placeholder}</span>`;
            }
            const vals = Array.isArray(this.value) ? this.value : [];
            return html`
                <div class="pe-select__tags">
                    ${labels.map(
                            (label, index) => html`
                                <span class="pe-select__tag">
                <span class="pe-select__tag-label">${label}</span>
                <span
                        class="pe-select__tag-close"
                        @click="${(e) => this._handleTagRemove(e, vals[index])}"
                >
                  <svg viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg">
                    <path d="M512 64a448 448 0 1 0 0 896 448 448 0 0 0 0-896zM288 288l224 224 224-224 64 64-224 224 224 224-64 64-224-224-224 224-64-64 224-224-224-224z"
                          fill="currentColor"/>
                  </svg>
                </span>
              </span>
                            `
                    )}
                </div>
            `;
        }
        const label = this._selectedLabel;
        if (!label) {
            return html`<span class="pe-select__placeholder">${this.placeholder}</span>`;
        }
        return html`<span class="pe-select__value">${label}</span>`;
    }

    _renderDropdown() {
        if (!this._isOpen) return '';
        const filtered = this._filteredOptions;
        return html`
            <div class="pe-select__dropdown" @click="${(e) => e.stopPropagation()}">
                ${this.filterable
                        ? html`
                            <div class="pe-select__search">
                                <input
                                        class="pe-select__search-input"
                                        type="text"
                                        placeholder="搜索..."
                                        .value="${this._searchKeyword}"
                                        @input="${this._handleSearchInput}"
                                        @keydown="${this._handleKeydown}"
                                />
                            </div>
                        `
                        : ''}
                ${this._renderOptionsList(filtered)}
            </div>
        `;
    }

    _renderOptionsList(options) {
        if (options.length === 0) {
            return html`
                <div class="pe-select__empty">无匹配数据</div>`;
        }

        const renderOption = (opt, index) => html`
            <li
                    class="pe-select__option ${classMap({
                        'pe-select__option--selected': this._isSelected(opt.value),
                        'pe-select__option--highlight': index === this._highlightIndex,
                        'pe-select__option--disabled': opt.disabled,
                    })}"
                    @click="${() => this._handleOptionClick(opt)}"
                    title="${opt.label}"
            >
                ${this.multiple
                        ? html`
                            <svg
                                    class="pe-select__option-check"
                                    viewBox="0 0 1024 1024"
                                    xmlns="http://www.w3.org/2000/svg"
                                    style="visibility: ${this._isSelected(opt.value) ? 'visible' : 'hidden'}"
                            >
                                <path d="M912 190L384 718 112 446l64-64 208 208 464-464z" fill="currentColor"/>
                            </svg>
                        `
                        : ''}
                <span class="pe-select__option-label">${opt.label}</span>
            </li>
        `;

        const hasGroups = options.some((opt) => opt._group);
        if (!hasGroups) {
            return html`
                <ul class="pe-select__options">${options.map(renderOption)}</ul>`;
        }

        const groups = {};
        options.forEach((opt) => {
            const groupName = opt._group || 'default';
            if (!groups[groupName]) groups[groupName] = [];
            groups[groupName].push(opt);
        });

        return html`
            <ul class="pe-select__options">
                ${Object.entries(groups).map(
                        ([groupName, groupOptions]) => html`
                            ${groupName !== 'default'
                                    ? html`
                                        <li class="pe-select__group-title">${groupName}</li>`
                                    : ''}
                            ${groupOptions.map((opt) => {
                                const flatIndex = options.indexOf(opt);
                                return renderOption(opt, flatIndex);
                            })}
                        `
                )}
            </ul>
        `;
    }

    _renderNativeSelect() {
        const flat = this._flatOptions;
        if (this.multiple) {
            const vals = Array.isArray(this.value) ? this.value : [];
            return html`
                <select
                        class="pe-select__native"
                        name="${this.name}"
                        ?disabled="${this.disabled}"
                        ?required="${this.required}"
                        multiple
                >
                    ${flat.map(
                            (opt) => html`
                                <option value="${opt.value}" ?selected="${vals.includes(opt.value)}">
                                    ${opt.label}
                                </option>
                            `
                    )}
                </select>
            `;
        }
        return html`
            <select
                    class="pe-select__native"
                    name="${this.name}"
                    ?disabled="${this.disabled}"
                    ?required="${this.required}"
            >
                <option value="">${this.placeholder}</option>
                ${flat.map(
                        (opt) => html`
                            <option value="${opt.value}" ?selected="${this.value === opt.value}">
                                ${opt.label}
                            </option>
                        `
                )}
            </select>
        `;
    }

    open() {
        this._open();
    }

    close() {
        this._close();
    }

    clear() {
        this._handleClear(new Event('click'));
    }

    focus() {
        const trigger = this.renderRoot.querySelector('.pe-select__trigger');
        if (trigger) trigger.focus();
    }

    blur() {
        const trigger = this.renderRoot.querySelector('.pe-select__trigger');
        if (trigger) trigger.blur();
    }
}

Pe.define('pe-select', PeSelect);