// components/form/pe-slider.js
import { html, css, nothing } from 'lit';
import { classMap } from 'lit/directives/class-map.js';

/**
 * pe-slider 滑块
 *
 * @prop {Number}  value        - 当前值
 * @prop {Number}  min          - 最小值
 * @prop {Number}  max          - 最大值
 * @prop {Number}  step         - 步长
 * @prop {Boolean} disabled     - 是否禁用
 * @prop {Boolean} showTooltip  - 是否显示 tooltip
 * @prop {Boolean} showInput    - 是否显示输入框
 *
 * @event pe-change - detail: { value }
 */
export class PeSlider extends Pe.LitElement {
  static properties = {
    value: { type: Number },
    min: { type: Number },
    max: { type: Number },
    step: { type: Number },
    disabled: { type: Boolean, reflect: true },
    showTooltip: { type: Boolean },
    showInput: { type: Boolean },

    _dragging: { state: true },
    _hovering: { state: true }
  };

  static styles = css`
    :host {
      display: block;
      width: 100%;
      font-family: inherit;
      font-size: 14px;
      color: var(--pe-text-color, #606266);
      user-select: none;
    }

    :host([disabled]) {
      opacity: 0.6;
      pointer-events: none;
    }

    .pe-slider {
      display: flex;
      align-items: center;
      gap: 16px;
    }

    .pe-slider__runway {
      position: relative;
      flex: 1;
      height: 6px;
      background: var(--pe-slider-bg, #e4e7ed);
      border-radius: 3px;
      cursor: pointer;
    }

    .pe-slider__bar {
      position: absolute;
      left: 0;
      top: 0;
      height: 100%;
      background: var(--pe-color-primary, #409eff);
      border-radius: 3px;
    }

    .pe-slider__thumb-wrapper {
      position: absolute;
      top: 50%;
      transform: translate(-50%, -50%);
      z-index: 1;
    }

    .pe-slider__thumb {
      width: 16px;
      height: 16px;
      border-radius: 50%;
      background: #fff;
      border: 2px solid var(--pe-color-primary, #409eff);
      cursor: grab;
      transition: transform 0.15s;
    }

    .pe-slider__thumb:hover,
    .pe-slider__thumb--dragging {
      transform: scale(1.2);
    }

    .pe-slider__thumb--dragging {
      cursor: grabbing;
    }

    .pe-slider__tooltip {
      position: absolute;
      bottom: calc(100% + 8px);
      left: 50%;
      transform: translateX(-50%);
      background: var(--pe-tooltip-bg, #303133);
      color: #fff;
      font-size: 12px;
      padding: 2px 8px;
      border-radius: 3px;
      white-space: nowrap;
      pointer-events: none;
    }

    .pe-slider__input {
      width: 130px;
      flex-shrink: 0;
    }

    .pe-slider__input input {
      width: 100%;
      height: 32px;
      border: 1px solid var(--pe-border-color, #dcdfe6);
      border-radius: 4px;
      padding: 0 10px;
      font-size: 14px;
      outline: none;
      box-sizing: border-box;
    }

    .pe-slider__input input:focus {
      border-color: var(--pe-color-primary, #409eff);
    }
  `;

  constructor() {
    super();
    this.value = 0;
    this.min = 0;
    this.max = 100;
    this.step = 1;
    this.disabled = false;
    this.showTooltip = true;
    this.showInput = false;

    this._dragging = false;
    this._hovering = false;

    this._onDocumentMouseMove = this._onDocumentMouseMove.bind(this);
    this._onDocumentMouseUp = this._onDocumentMouseUp.bind(this);
  }

  connectedCallback() {
    super.connectedCallback();
    document.addEventListener('mousemove', this._onDocumentMouseMove);
    document.addEventListener('mouseup', this._onDocumentMouseUp);
  }

  disconnectedCallback() {
    super.disconnectedCallback();
    document.removeEventListener('mousemove', this._onDocumentMouseMove);
    document.removeEventListener('mouseup', this._onDocumentMouseUp);
  }

  get _percent() {
    const range = this.max - this.min;
    if (!range) return 0;

    const value = this._clamp(this.value ?? this.min, this.min, this.max);
    return ((value - this.min) / range) * 100;
  }

  get _currentValue() {
    return this._clamp(this.value ?? this.min, this.min, this.max);
  }

  _clamp(value, min, max) {
    return Math.min(max, Math.max(min, value));
  }

  _roundByStep(value) {
    const step = this.step || 1;
    const rounded = Math.round((value - this.min) / step) * step + this.min;

    // 修正浮点精度
    const precision = this._getPrecision(step);
    return Number(rounded.toFixed(precision));
  }

  _getPrecision(num) {
    const str = String(num);
    const dotIndex = str.indexOf('.');
    return dotIndex === -1 ? 0 : str.length - dotIndex - 1;
  }

  _setValue(nextValue) {
    const clamped = this._clamp(nextValue, this.min, this.max);
    const value = this._roundByStep(clamped);

    if (value === this.value) return;

    this.value = value;

    this.dispatchEvent(
      new CustomEvent('pe-change', {
        detail: { value: this.value },
        bubbles: true,
        composed: true
      })
    );
  }

  _getValueFromClientX(clientX) {
    const runway = this.renderRoot.querySelector('.pe-slider__runway');
    if (!runway) return this._currentValue;

    const rect = runway.getBoundingClientRect();
    const percent = (clientX - rect.left) / rect.width;

    return this.min + (this.max - this.min) * percent;
  }

  _onRunwayClick(e) {
    if (this.disabled) return;

    const value = this._getValueFromClientX(e.clientX);
    this._setValue(value);
  }

  _onThumbMouseDown(e) {
    if (this.disabled) return;

    e.preventDefault();
    e.stopPropagation();

    this._dragging = true;
  }

  _onDocumentMouseMove(e) {
    if (!this._dragging || this.disabled) return;

    const value = this._getValueFromClientX(e.clientX);
    this._setValue(value);
  }

  _onDocumentMouseUp() {
    if (!this._dragging) return;

    this._dragging = false;
  }

  _onInputInput(e) {
    const raw = e.target.value;

    if (raw === '' || raw === '-') return;

    const num = Number(raw);
    if (Number.isNaN(num)) return;

    this._setValue(num);
  }

  _onInputBlur(e) {
    const num = Number(e.target.value);

    if (Number.isNaN(num)) {
      e.target.value = this._currentValue;
      return;
    }

    this._setValue(num);
    e.target.value = this._currentValue;
  }

  render() {
    const percent = this._percent;
    const value = this._currentValue;
    const showTooltip = this.showTooltip && (this._dragging || this._hovering);

    return html`
      <div class="pe-slider">
        <div
          class="pe-slider__runway"
          @click=${this._onRunwayClick}
        >
          <div
            class="pe-slider__bar"
            style="width: ${percent}%;"
          ></div>

          <div
            class="pe-slider__thumb-wrapper"
            style="left: ${percent}%;"
            @mouseenter=${() => (this._hovering = true)}
            @mouseleave=${() => (this._hovering = false)}
          >
            ${showTooltip
              ? html`<div class="pe-slider__tooltip">${value}</div>`
              : nothing}

            <div
              class=${classMap({
                'pe-slider__thumb': true,
                'pe-slider__thumb--dragging': this._dragging
              })}
              @mousedown=${this._onThumbMouseDown}
            ></div>
          </div>
        </div>

        ${this.showInput
          ? html`
              <div class="pe-slider__input">
                <input
                  type="number"
                  .value=${value}
                  min=${this.min}
                  max=${this.max}
                  step=${this.step}
                  ?disabled=${this.disabled}
                  @input=${this._onInputInput}
                  @blur=${this._onInputBlur}
                />
              </div>
            `
          : nothing}
      </div>
    `;
  }
}

Pe.define('pe-slider', PeSlider);