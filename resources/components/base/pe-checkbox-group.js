// components/pe-checkbox-group.js
import {html, css} from 'lit';

class PeCheckboxGroup extends Pe.LitElement {
    static properties = {
        value: {type: Array},
        name: {type: String},
        disabled: {type: Boolean, reflect: true},
        required: {type: Boolean, reflect: true},

        label: {type: String},
        labelPosition: {type: String, reflect: true, attribute: 'label-position'},
        labelWidth: {type: String, attribute: 'label-width'},
        help: {type: String},
        error: {type: String},
        rules: {type: String},

        direction: {type: String, reflect: true},
    };

    static styles = css`
        :host {
            display: inline-flex;
            flex-direction: column;
            width: 100%;
            box-sizing: border-box;
            font-family: inherit;
            font-size: 14px;
            color: #374151;
            --pe-checkbox-label-width: auto;
            --pe-checkbox-line-height: 24px;
        }

        :host([label-position='left']) {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-checkbox-group-label {
            display: inline-flex;
            align-items: center;
            min-height: var(--pe-checkbox-line-height);
            line-height: var(--pe-checkbox-line-height);
            margin-bottom: 4px;
            font-size: 14px;
            color: #303133;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-checkbox-group-label {
            flex: 0 0 var(--pe-checkbox-label-width, auto);
            width: var(--pe-checkbox-label-width, auto);
            max-width: var(--pe-checkbox-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
            align-self: flex-start;
        }

        /* 必填星号：用属性选择器，和 pe-radio-group 一致 */

        :host([required]) .pe-checkbox-group-label::after {
            content: '*';
            color: #ef4444;
            margin-left: 2px;
            flex-shrink: 0;
        }

        .pe-checkbox-group-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        .pe-checkbox-group-items {
            display: flex;
            flex-wrap: wrap;
            gap: 8px 16px;
            min-height: var(--pe-checkbox-line-height);
            align-items: center;
        }

        :host([direction='vertical']) .pe-checkbox-group-items {
            flex-direction: column;
            gap: 8px;
            align-items: flex-start;
        }

        .pe-checkbox-group-msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: #6b7280;
        }

        .pe-checkbox-group-msg.is-error {
            color: #ef4444;
        }
    `;

    constructor() {
        super();
        this.value = [];
        this.name = '';
        this.disabled = false;
        this.required = false;

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';
        this.rules = '';

        this.direction = 'horizontal';

        this._onSlotChange = this._onSlotChange.bind(this);
        this._onCheckboxChange = this._onCheckboxChange.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        this.addEventListener('pe-change', this._onCheckboxChange);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this.removeEventListener('pe-change', this._onCheckboxChange);
    }

    firstUpdated() {
        this._syncCheckboxes();
        const slot = this.renderRoot.querySelector('slot');
        if (slot) slot.addEventListener('slotchange', this._onSlotChange);
    }

    updated(changed) {
        if (changed.has('labelWidth') || changed.has('labelPosition')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-checkbox-label-width', this.labelWidth);
            } else if (this.labelPosition === 'left') {
                this.style.setProperty('--pe-checkbox-label-width', '80px');
            } else {
                this.style.removeProperty('--pe-checkbox-label-width');
            }
        }

        if (changed.has('value') || changed.has('disabled')) {
            this._syncCheckboxes();
        }
    }

    get _checkboxes() {
        return Array.from(this.querySelectorAll('pe-checkbox'));
    }

    _syncCheckboxes() {
        const vals = Array.isArray(this.value) ? this.value : [];
        this._checkboxes.forEach((cb) => {
            cb.checked = vals.includes(cb.value);
            if (this.disabled) cb.disabled = true;
            else if (!this.disabled) cb.disabled = false;
        });
    }

    _onSlotChange() {
        this._syncCheckboxes();
    }

    _onCheckboxChange(e) {
        const cb = e.target;
        if (!cb || cb.tagName !== 'PE-CHECKBOX') return;
        if (cb.group !== this) return;

        const vals = Array.isArray(this.value) ? [...this.value] : [];
        const idx = vals.indexOf(cb.value);
        if (cb.checked) {
            if (idx === -1) vals.push(cb.value);
        } else {
            if (idx > -1) vals.splice(idx, 1);
        }
        this.value = vals;

        this._emit('pe-change', {
            name: this.name,
            value: this.value,
        });
    }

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

    validate() {
        if (this.required && (!Array.isArray(this.value) || this.value.length === 0)) {
            return {valid: false, message: '请至少选择一项'};
        }
        return {valid: true, message: ''};
    }

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label class="pe-checkbox-group-label ${this.required ? 'is-required' : ''}">
                ${this.label}
            </label>
        `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;
        return html`
            <div class="pe-checkbox-group-msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    render() {
        return html`
            ${this.renderLabel()}

            <div class="pe-checkbox-group-field">
                <div class="pe-checkbox-group-items">
                    <slot></slot>
                </div>
                ${this.renderMessage()}
            </div>
        `;
    }
}

Pe.define('pe-checkbox-group', PeCheckboxGroup);