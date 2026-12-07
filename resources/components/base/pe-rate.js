// components/form/pe-rate.js
import {html, css} from 'lit';
import {classMap} from 'lit/directives/class-map.js';

/**
 * pe-rate 评分
 *
 * @prop {Number}  value        - 当前分值
 * @prop {Number}  max          - 最大分值
 * @prop {Boolean} disabled     - 是否禁用
 * @prop {Boolean} allowHalf    - 是否允许半星
 * @prop {Boolean} showText     - 是否显示辅助文字
 * @prop {Array}   texts        - 辅助文字数组
 *
 * @event pe-change - detail: { value }
 */
export class PeRate extends Pe.LitElement {
    static properties = {
        value: {type: Number},
        max: {type: Number},
        disabled: {type: Boolean, reflect: true},
        allowHalf: {type: Boolean},
        showText: {type: Boolean},
        texts: {type: Array},

        _hoverValue: {state: true},
    };

    static styles = css`
        :host {
            display: inline-flex;
            align-items: center;
            font-size: 20px;
            font-family: inherit;
        }

        :host([disabled]) {
            opacity: 0.6;
            pointer-events: none;
        }

        .pe-rate__stars {
            display: inline-flex;
            align-items: center;
            gap: 4px;
        }

        .pe-rate__item {
            position: relative;
            cursor: pointer;
            color: var(--pe-rate-void-color, #c0c4cc);
            line-height: 1;
        }

        .pe-rate__star {
            display: inline-block;
            user-select: none;
        }

        .pe-rate__star--full {
            color: var(--pe-rate-fill-color, #f7ba2a);
        }

        .pe-rate__half {
            position: absolute;
            left: 0;
            top: 0;
            width: 50%;
            overflow: hidden;
            color: var(--pe-rate-fill-color, #f7ba2a);
        }

        .pe-rate__text {
            margin-left: 10px;
            font-size: 14px;
            color: var(--pe-text-color, #606266);
        }
    `;

    constructor() {
        super();
        this.value = 0;
        this.max = 5;
        this.disabled = false;
        this.allowHalf = false;
        this.showText = false;
        this.texts = ['极差', '失望', '一般', '满意', '惊喜'];
        this._hoverValue = 0;
    }

    get _displayValue() {
        return this._hoverValue || this.value || 0;
    }

    _getStarState(starIndex) {
        const current = this._displayValue;
        if (current >= starIndex) return 'full';
        if (this.allowHalf && current >= starIndex - 0.5) return 'half';
        return 'void';
    }

    _handleMove(starIndex, isLeftHalf) {
        if (this.disabled) return;

        if (this.allowHalf && isLeftHalf) {
            this._hoverValue = starIndex - 0.5;
        } else {
            this._hoverValue = starIndex;
        }
    }

    _handleLeave() {
        if (this.disabled) return;
        this._hoverValue = 0;
    }

    _handleClick(starIndex, isLeftHalf) {
        if (this.disabled) return;

        let nextValue;

        if (this.allowHalf && isLeftHalf) {
            nextValue = starIndex - 0.5;
        } else {
            nextValue = starIndex;
        }

        // 再次点击同一分值可清零
        if (nextValue === this.value) {
            nextValue = 0;
        }

        this.value = nextValue;

        this.dispatchEvent(new CustomEvent('pe-change', {
            detail: {value: this.value},
            bubbles: true,
            composed: true,
        }));
    }

    _getText() {
        const val = this._displayValue;
        if (!val) return '';
        const index = Math.ceil(val) - 1;
        return this.texts?.[index] || '';
    }

    render() {
        const stars = [];

        for (let i = 1; i <= this.max; i++) {
            const state = this._getStarState(i);

            stars.push(html`
                <span
                        class="pe-rate__item"
                        @mousemove=${e => {
                            const rect = e.currentTarget.getBoundingClientRect();
                            const isLeftHalf = e.clientX - rect.left < rect.width / 2;
                            this._handleMove(i, isLeftHalf);
                        }}
                        @mouseleave=${this._handleLeave}
                        @click=${e => {
                            const rect = e.currentTarget.getBoundingClientRect();
                            const isLeftHalf = e.clientX - rect.left < rect.width / 2;
                            this._handleClick(i, isLeftHalf);
                        }}
                >
          <span class="pe-rate__star">★</span>

          ${state === 'half' ? html`
              <span class="pe-rate__half">
              <span class="pe-rate__star pe-rate__star--full">★</span>
            </span>
          ` : nothing}

          ${state === 'full' ? html`
              <span class="pe-rate__star pe-rate__star--full" style="position:absolute;left:0;top:0;">★</span>
          ` : nothing}
        </span>
            `);
        }

        return html`
            <div class="pe-rate__stars">
                ${stars}
            </div>

            ${this.showText ? html`
                <span class="pe-rate__text">${this._getText()}</span>
            ` : nothing}
        `;
    }
}

Pe.define('pe-rate', PeRate);