// components/pe-radio.js
import {html, css} from 'lit';

class PeRadio extends Pe.LitElement {
    static properties = {
        checked: {type: Boolean, reflect: true},
        value: {type: String},
        label: {type: String},
        disabled: {type: Boolean, reflect: true},
        name: {type: String},

        // 不显示圆圈，仅保留可点击区域和文字（用于标签式/卡片式单选）
        noCircle: {type: Boolean, reflect: true, attribute: 'no-circle'},
    };

    static styles = css`
        :host {
            display: inline-flex;
            align-items: center;
            min-height: 24px;
            line-height: 24px;
            font-size: var(--pe-font-size, 14px);
            color: #374151;
        }

        :host([disabled]) {
            cursor: not-allowed;
            opacity: 0.6;
        }

        .pe-radio-control {
            display: inline-flex;
            align-items: center;
            cursor: pointer;
            user-select: none;
            line-height: 1.4;
            width: 100%;
        }

        :host([disabled]) .pe-radio-control {
            cursor: not-allowed;
        }

        input[type='radio'] {
            position: absolute;
            opacity: 0;
            width: 0;
            height: 0;
            pointer-events: none;
        }

        .pe-radio-box {
            width: 16px;
            height: 16px;
            border: 1px solid #d1d5db;
            border-radius: 50%;
            margin-right: 6px;
            display: flex;
            align-items: center;
            justify-content: center;
            transition: all 0.2s;
            background: #fff;
            flex-shrink: 0;
            box-sizing: border-box;
        }

        :host([checked]) .pe-radio-box {
            border-color: var(--pe-color-primary, #3b82f6);
        }

        .pe-radio-dot {
            width: 8px;
            height: 8px;
            border-radius: 50%;
            background: var(--pe-color-primary, #3b82f6);
            opacity: 0;
            transform: scale(0.5);
            transition: all 0.2s;
        }

        :host([checked]) .pe-radio-dot {
            opacity: 1;
            transform: scale(1);
        }

        :host([disabled]) .pe-radio-box {
            background: #e5e7eb;
            border-color: #e5e7eb;
        }

        .pe-radio-text {
            line-height: 1.4;
        }

        /* ===== 隐藏圆圈模式 ===== */
        :host([no-circle]) .pe-radio-control {
            padding: var(--pe-radio-padding, 4px 12px);
            border: var(--pe-radio-border, 0);
            border-radius: var(--pe-radio-radius, 6px);
            background: var(--pe-radio-bg, transparent);
            color: var(--pe-radio-color, inherit);
            justify-content: var(--pe-radio-justify-content, flex-start);
            box-sizing: border-box;
            transition: background 0.2s, color 0.2s, border-color 0.2s;
        }

        :host([no-circle][checked]) .pe-radio-control {
            border-color: var(--pe-radio-checked-border, transparent);
            background: var(--pe-radio-checked-bg, transparent);
            color: var(--pe-radio-checked-color, currentColor);
        }

        :host([no-circle][disabled]) .pe-radio-control {
            cursor: not-allowed;
            opacity: 0.6;
        }
    `;

    constructor() {
        super();
        this.checked = false;
        this.value = '';
        this.label = '';
        this.disabled = false;
        this.name = '';
        this.noCircle = false;
    }

    get group() {
        return this.closest('pe-radio-group');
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

    _onChange(e) {
        if (this.disabled) return;
        if (this.group && this.group.disabled) return;

        if (!e.target.checked) return;

        this.checked = true;
        this._emit('pe-change', {
            name: this.name,
            value: this.value,
            checked: true,
        });
    }

    render() {
        return html`
            <label class="pe-radio-control">
                <input
                        type="radio"
                        .checked=${this.checked}
                        ?disabled=${this.disabled}
                        name=${this.name || ''}
                        value=${this.value || ''}
                        @change=${this._onChange}
                />
                ${!this.noCircle ? html`
                    <span class="pe-radio-box">
                        <span class="pe-radio-dot"></span>
                    </span>
                ` : ''}
                <span class="pe-radio-text">
                    ${this.label}
                    <slot></slot>
                </span>
            </label>
        `;
    }
}

Pe.define('pe-radio', PeRadio);