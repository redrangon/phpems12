// components/data/pe-carousel.js
import { html, css, nothing } from 'lit';
import { classMap } from 'lit/directives/class-map.js';

/**
 * pe-carousel 走马灯
 *
 * @prop {Number}  activeIndex - 当前激活项索引
 * @prop {Boolean} autoplay    - 是否自动播放
 * @prop {Number}  interval    - 自动播放间隔（ms）
 * @prop {Boolean} loop        - 是否循环
 * @prop {Boolean} showArrows  - 是否显示箭头
 * @prop {Boolean} showDots    - 是否显示指示器
 * @prop {String}  trigger     - 指示器触发方式：hover | click
 *
 * @event pe-change - detail: { index }
 */
export class PeCarousel extends Pe.LitElement {
  static properties = {
    activeIndex: { type: Number },
    autoplay: { type: Boolean },
    interval: { type: Number },
    loop: { type: Boolean },
    showArrows: { type: Boolean },
    showDots: { type: Boolean },
    trigger: { type: String },

    _paused: { state: true }
  };

  static styles = css`
    :host {
      display: block;
      position: relative;
      width: 100%;
      overflow: hidden;
      font-family: inherit;
    }

    .pe-carousel__viewport {
      position: relative;
      width: 100%;
      overflow: hidden;
    }

    .pe-carousel__track {
      display: flex;
      transition: transform 0.4s ease;
      will-change: transform;
    }

    .pe-carousel__item {
      flex: 0 0 100%;
      width: 100%;
      min-width: 0;
    }

    .pe-carousel__arrow {
      position: absolute;
      top: 50%;
      transform: translateY(-50%);
      width: 36px;
      height: 36px;
      border-radius: 50%;
      border: none;
      background: rgba(0, 0, 0, 0.3);
      color: #fff;
      font-size: 20px;
      line-height: 1;
      cursor: pointer;
      display: flex;
      align-items: center;
      justify-content: center;
      opacity: 0;
      transition: opacity 0.2s;
      z-index: 1;
    }

    :host(:hover) .pe-carousel__arrow {
      opacity: 1;
    }

    .pe-carousel__arrow--prev {
      left: 12px;
    }

    .pe-carousel__arrow--next {
      right: 12px;
    }

    .pe-carousel__arrow:disabled {
      opacity: 0.3;
      cursor: not-allowed;
    }

    .pe-carousel__dots {
      position: absolute;
      bottom: 12px;
      left: 50%;
      transform: translateX(-50%);
      display: flex;
      gap: 8px;
      z-index: 1;
    }

    .pe-carousel__dot {
      width: 8px;
      height: 8px;
      border-radius: 50%;
      border: none;
      background: rgba(255, 255, 255, 0.5);
      cursor: pointer;
      padding: 0;
      transition: background 0.2s, transform 0.2s;
    }

    .pe-carousel__dot--active {
      background: #fff;
      transform: scale(1.3);
    }
  `;

  constructor() {
    super();
    this.activeIndex = 0;
    this.autoplay = false;
    this.interval = 3000;
    this.loop = true;
    this.showArrows = true;
    this.showDots = true;
    this.trigger = 'hover';

    this._paused = false;
    this._timer = null;
  }

  connectedCallback() {
    super.connectedCallback();
    this._startAutoplay();
  }

  disconnectedCallback() {
    super.disconnectedCallback();
    this._stopAutoplay();
  }

  updated(changed) {
    if (changed.has('autoplay') || changed.has('interval')) {
      this._stopAutoplay();
      this._startAutoplay();
    }
  }

  get _count() {
    return this._getItems().length;
  }

  get _safeIndex() {
    const count = this._count;
    if (!count) return 0;

    const index = Number(this.activeIndex) || 0;

    if (this.loop) {
      return ((index % count) + count) % count;
    }

    return Math.min(Math.max(index, 0), count - 1);
  }

  _getItems() {
    const slot = this.renderRoot.querySelector('slot');
    if (!slot) return [];

    return slot
      .assignedElements({ flatten: true })
      .filter((el) => el.slot === '' || !el.slot);
  }

  _setActiveIndex(index) {
    const count = this._count;
    if (!count) return;

    let next = index;

    if (this.loop) {
      next = ((next % count) + count) % count;
    } else {
      next = Math.min(Math.max(next, 0), count - 1);
    }

    if (next === this.activeIndex) return;

    this.activeIndex = next;

    this.dispatchEvent(
      new CustomEvent('pe-change', {
        detail: { index: this.activeIndex },
        bubbles: true,
        composed: true
      })
    );
  }

  _startAutoplay() {
    if (!this.autoplay || this.interval <= 0) return;

    this._stopAutoplay();

    this._timer = setInterval(() => {
      if (this._paused) return;
      this.next();
    }, this.interval);
  }

  _stopAutoplay() {
    if (this._timer) {
      clearInterval(this._timer);
      this._timer = null;
    }
  }

  prev() {
    this._setActiveIndex(this._safeIndex - 1);
  }

  next() {
    this._setActiveIndex(this._safeIndex + 1);
  }

  goTo(index) {
    this._setActiveIndex(index);
  }

  _onPrevClick(e) {
    e.stopPropagation();
    this.prev();
  }

  _onNextClick(e) {
    e.stopPropagation();
    this.next();
  }

  _onDotActivate(index) {
    this._setActiveIndex(index);
  }

  _onMouseEnter() {
    this._paused = true;
  }

  _onMouseLeave() {
    this._paused = false;
  }

  render() {
    const count = this._count;
    const index = this._safeIndex;
    const offset = -index * 100;

    const canPrev = this.loop || index > 0;
    const canNext = this.loop || index < count - 1;

    return html`
      <div
        class="pe-carousel__viewport"
        @mouseenter=${this._onMouseEnter}
        @mouseleave=${this._onMouseLeave}
      >
        <div
          class="pe-carousel__track"
          style="transform: translateX(${offset}%);"
        >
          <slot></slot>
        </div>

        ${this.showArrows && count > 1
          ? html`
              <button
                type="button"
                class="pe-carousel__arrow pe-carousel__arrow--prev"
                ?disabled=${!canPrev}
                @click=${this._onPrevClick}
                aria-label="上一项"
              >
                ‹
              </button>

              <button
                type="button"
                class="pe-carousel__arrow pe-carousel__arrow--next"
                ?disabled=${!canNext}
                @click=${this._onNextClick}
                aria-label="下一项"
              >
                ›
              </button>
            `
          : nothing}

        ${this.showDots && count > 1
          ? html`
              <div class="pe-carousel__dots">
                ${Array.from({ length: count }).map(
                  (_, i) => html`
                    <button
                      type="button"
                      class=${classMap({
                        'pe-carousel__dot': true,
                        'pe-carousel__dot--active': i === index
                      })}
                      aria-label="切换到第 ${i + 1} 项"
                      @click=${() => this._onDotActivate(i)}
                      @mouseenter=${() => {
                        if (this.trigger === 'hover') {
                          this._onDotActivate(i);
                        }
                      }}
                    ></button>
                  `
                )}
              </div>
            `
          : nothing}
      </div>
    `;
  }
}

Pe.define('pe-carousel', PeCarousel);