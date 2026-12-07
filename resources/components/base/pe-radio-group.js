// components/pe-radio-group.js
import {html, css} from 'lit';

class PeRadioGroup extends Pe.LitElement {
    static properties = {
        value: {type: String},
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
            font-size: var(--pe-font-size, 14px);
            color: #374151;
            --pe-radio-label-width: auto;
            --pe-radio-line-height: 24px;
        }

        :host([label-position='left']) {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-radio-group-label {
            display: inline-flex;
            align-items: center;
            min-height: var(--pe-radio-line-height);
            line-height: var(--pe-radio-line-height);
            margin-bottom: 4px;
            font-size: var(--pe-font-size, 14px);
            color: #303133;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-radio-group-label {
            flex: 0 0 var(--pe-radio-label-width, auto);
            width: var(--pe-radio-label-width, auto);
            max-width: var(--pe-radio-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
            align-self: flex-start;
        }

        /* 必填星号 */

        :host([required]) .pe-radio-group-label::after {
            content: '*';
            color: #ef4444;
            margin-left: 2px;
            flex-shrink: 0;
        }

        .pe-radio-group-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        .pe-radio-group-items {
            display: flex;
            flex-wrap: wrap;
            gap: 8px 16px;
            min-height: var(--pe-radio-line-height);
            align-items: center;
        }

        :host([direction='vertical']) .pe-radio-group-items {
            flex-direction: column;
            gap: 8px;
            align-items: flex-start;
        }

        .pe-radio-group-msg {
            margin-top: 4px;
            font-size: var(--pe-font-size-sm, 12px);
            line-height: 1.4;
            color: #6b7280;
        }

        .pe-radio-group-msg.is-error {
            color: #ef4444;
        }
    `;

    constructor() {
        super();
        this.value = '';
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
        this._onRadioChange = this._onRadioChange.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        this.addEventListener('pe-change', this._onRadioChange);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this.removeEventListener('pe-change', this._onRadioChange);
    }

    firstUpdated() {
        this._syncRadios();
        const slot = this.renderRoot.querySelector('slot');
        if (slot) slot.addEventListener('slotchange', this._onSlotChange);
    }

    updated(changed) {
        if (changed.has('labelWidth') || changed.has('labelPosition')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-radio-label-width', this.labelWidth);
            } else if (this.labelPosition === 'left') {
                this.style.setProperty('--pe-radio-label-width', '80px');
            } else {
                this.style.removeProperty('--pe-radio-label-width');
            }
        }

        if (changed.has('value') || changed.has('disabled')) {
            this._syncRadios();
        }
    }

    get _radios() {
        return Array.from(this.querySelectorAll('pe-radio'));
    }

    _syncRadios() {
        const current = this._normalize(this.value);
        this._radios.forEach((radio) => {
            radio.checked = this._normalize(radio.value) === current;
            if (this.disabled) radio.disabled = true;
            else radio.disabled = false;
        });
    }

    _normalize(v) {
        return v === null || v === undefined ? '' : String(v);
    }

    _onSlotChange() {
        this._syncRadios();
    }

    _onRadioChange(e) {
        const radio = e.target;
        if (!radio || radio.tagName !== 'PE-RADIO') return;
        if (radio.group !== this) return;

        if (radio.checked) {
            this.value = radio.value;
            this._syncRadios();
            this._emit('pe-change', {
                name: this.name,
                value: this.value,
            });
        }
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
        if (this.required && !this.value) {
            return {valid: false, message: '请选择'};
        }
        return {valid: true, message: ''};
    }

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label class="pe-radio-group-label ${this.required ? 'is-required' : ''}">
                ${this.label}
            </label>
        `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;
        return html`
            <div class="pe-radio-group-msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    render() {
        return html`
            ${this.renderLabel()}

            <div class="pe-radio-group-field">
                <div class="pe-radio-group-items" role="radiogroup" aria-label=${this.label || ''}>
                    <slot></slot>
                </div>
                ${this.renderMessage()}
            </div>
        `;
    }
}

Pe.define('pe-radio-group', PeRadioGroup);