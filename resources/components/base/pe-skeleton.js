// components/feedback/pe-skeleton.js
import { html, css, nothing } from 'lit';
import { classMap } from 'lit/directives/class-map.js';

/**
 * pe-skeleton 骨架屏
 *
 * @prop {Boolean} loading  - 是否处于加载状态
 * @prop {Boolean} animated - 是否使用动画
 * @prop {Number}  rows     - 默认文本行数
 * @prop {Boolean} avatar   - 是否显示头像占位
 *
 * @slot default   - loading 为 false 时显示的真实内容
 * @slot template  - 自定义骨架内容
 */
export class PeSkeleton extends Pe.LitElement {
  static properties = {
    loading: { type: Boolean, reflect: true },
    animated: { type: Boolean },
    rows: { type: Number },
    avatar: { type: Boolean }
  };

  static styles = css`
    :host {
      display: block;
      font-family: inherit;
      font-size: 14px;
      color: var(--pe-text-color, #606266);
    }

    .pe-skeleton__template {
      display: flex;
      gap: 16px;
    }

    .pe-skeleton__avatar {
      width: 40px;
      height: 40px;
      border-radius: 50%;
      background: var(--pe-skeleton-bg, #f2f6fc);
      flex-shrink: 0;
    }

    .pe-skeleton__content {
      flex: 1;
      display: flex;
      flex-direction: column;
      gap: 12px;
    }

    .pe-skeleton__row {
      height: 16px;
      background: var(--pe-skeleton-bg, #f2f6fc);
      border-radius: 4px;
    }

    .pe-skeleton__row--last {
      width: 60%;
    }

    .pe-skeleton__animated {
      background-image: linear-gradient(
        90deg,
        var(--pe-skeleton-bg, #f2f6fc) 0%,
        var(--pe-skeleton-highlight, #e6ebf5) 50%,
        var(--pe-skeleton-bg, #f2f6fc) 100%
      );
      background-size: 200% 100%;
    }

    :host([animated]) .pe-skeleton__animated {
      animation: pe-skeleton-shimmer 1.5s infinite ease-in-out;
    }

    @keyframes pe-skeleton-shimmer {
      0% {
        background-position: 200% 0;
      }
      100% {
        background-position: -200% 0;
      }
    }
  `;

  constructor() {
    super();
    this.loading = true;
    this.animated = true;
    this.rows = 3;
    this.avatar = false;
  }

  _renderDefaultTemplate() {
    const rows = Math.max(0, Number(this.rows) || 0);

    return html`
      <div class="pe-skeleton__template">
        ${this.avatar
          ? html`<div class="pe-skeleton__avatar pe-skeleton__animated"></div>`
          : nothing}

        <div class="pe-skeleton__content">
          ${Array.from({ length: rows }).map(
            (_, index) => html`
              <div
                class=${classMap({
                  'pe-skeleton__row': true,
                  'pe-skeleton__row--last': index === rows - 1,
                  'pe-skeleton__animated': true
                })}
              ></div>
            `
          )}
        </div>
      </div>
    `;
  }

  render() {
    if (this.loading) {
      return html`
        <div class="pe-skeleton">
          <slot name="template">
            ${this._renderDefaultTemplate()}
          </slot>
        </div>
      `;
    }

    return html`<slot></slot>`;
  }
}

Pe.define('pe-skeleton', PeSkeleton);