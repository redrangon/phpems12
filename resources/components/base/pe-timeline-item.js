// components/data/pe-timeline-item.js
import { html, css, nothing } from 'lit';
import { classMap } from 'lit/directives/class-map.js';

/**
 * pe-timeline-item 时间线项
 *
 * @prop {String}  timestamp - 时间戳文本
 * @prop {String}  type      - 节点类型：primary | success | warning | danger | info
 * @prop {String}  color     - 自定义节点颜色
 * @prop {String}  size      - 节点尺寸：normal | large
 * @prop {Boolean} hollow    - 是否空心
 * @prop {Boolean} center    - 是否垂直居中对齐内容
 * @prop {String}  placement - 时间戳位置：top | bottom
 *
 * @slot default - 内容
 * @slot dot     - 自定义节点图标
 */
export class PeTimelineItem extends Pe.LitElement {
  static properties = {
    timestamp: { type: String },
    type: { type: String },
    color: { type: String },
    size: { type: String },
    hollow: { type: Boolean },
    center: { type: Boolean },
    placement: { type: String },

    _isLast: { state: true },
    _mode: { state: true },
    _index: { state: true }
  };

  static styles = css`
    :host {
      display: block;
      position: relative;
      padding-bottom: 24px;
      font-family: inherit;
      font-size: 14px;
      color: var(--pe-text-color, #606266);
    }

    :host([data-last='true']) {
      padding-bottom: 0;
    }

    /* ---- 左侧模式（默认） ---- */
    .pe-timeline-item__wrapper {
      display: flex;
      gap: 16px;
      align-items: stretch;
    }

    /* ---- 右侧模式 ---- */
    :host([data-mode='right']) .pe-timeline-item__wrapper {
      flex-direction: row-reverse;
      text-align: right;
    }

    /* ---- 交替模式 ---- */
    :host([data-mode='alternate']) .pe-timeline-item__wrapper--reverse {
      flex-direction: row-reverse;
      text-align: right;
    }

    /* ---- 连接线 ---- */
    .pe-timeline-item__tail {
      position: absolute;
      left: 5px;
      top: 14px;
      bottom: 0;
      width: 2px;
      background: var(--pe-border-color, #e4e7ed);
    }

    :host([data-mode='right']) .pe-timeline-item__tail {
      left: auto;
      right: 5px;
    }

    :host([data-mode='alternate']) .pe-timeline-item__tail {
      left: 50%;
      transform: translateX(-50%);
    }

    :host([data-last='true']) .pe-timeline-item__tail {
      display: none;
    }

    /* ---- 节点 ---- */
    .pe-timeline-item__node {
      position: relative;
      flex-shrink: 0;
      width: 12px;
      height: 12px;
      border-radius: 50%;
      background: var(--pe-color-primary, #409eff);
      border: 2px solid var(--pe-color-primary, #409eff);
      box-sizing: border-box;
      margin-top: 4px;
      z-index: 1;
    }

    .pe-timeline-item__node--large {
      width: 16px;
      height: 16px;
    }

    .pe-timeline-item__node--hollow {
      background: #fff;
    }

    .pe-timeline-item__node--primary {
      background: var(--pe-color-primary, #409eff);
      border-color: var(--pe-color-primary, #409eff);
    }

    .pe-timeline-item__node--primary.pe-timeline-item__node--hollow {
      background: #fff;
    }

    .pe-timeline-item__node--success {
      background: var(--pe-color-success, #67c23a);
      border-color: var(--pe-color-success, #67c23a);
    }

    .pe-timeline-item__node--success.pe-timeline-item__node--hollow {
      background: #fff;
    }

    .pe-timeline-item__node--warning {
      background: var(--pe-color-warning, #e6a23c);
      border-color: var(--pe-color-warning, #e6a23c);
    }

    .pe-timeline-item__node--warning.pe-timeline-item__node--hollow {
      background: #fff;
    }

    .pe-timeline-item__node--danger {
      background: var(--pe-color-danger, #f56c6c);
      border-color: var(--pe-color-danger, #f56c6c);
    }

    .pe-timeline-item__node--danger.pe-timeline-item__node--hollow {
      background: #fff;
    }

    .pe-timeline-item__node--info {
      background: var(--pe-color-info, #909399);
      border-color: var(--pe-color-info, #909399);
    }

    .pe-timeline-item__node--info.pe-timeline-item__node--hollow {
      background: #fff;
    }

    /* ---- 内容区 ---- */
    .pe-timeline-item__content {
      flex: 1;
      min-width: 0;
    }

    .pe-timeline-item__content--center {
      display: flex;
      align-items: center;
    }

    /* ---- 时间戳 ---- */
    .pe-timeline-item__timestamp {
      font-size: 12px;
      color: var(--pe-text-secondary, #909399);
      line-height: 1.4;
    }

    .pe-timeline-item__timestamp--top {
      margin-bottom: 6px;
    }

    .pe-timeline-item__timestamp--bottom {
      margin-top: 6px;
    }

    /* ---- 自定义 dot 插槽 ---- */
    ::slotted([slot='dot']) {
      display: flex;
      align-items: center;
      justify-content: center;
    }
  `;

  constructor() {
    super();
    this.timestamp = '';
    this.type = '';
    this.color = '';
    this.size = 'normal';
    this.hollow = false;
    this.center = false;
    this.placement = 'bottom';

    this._isLast = false;
    this._mode = 'left';
    this._index = 0;
  }

  /** 根据 data-index 和 data-mode 判断是否反转（alternate 模式下奇数项反转） */
  get _shouldReverse() {
    if (this._mode !== 'alternate') return false;
    return Number(this._index) % 2 === 1;
  }

  get _nodeStyle() {
    if (!this.color) return '';
    return `background:${this.hollow ? '#fff' : this.color};border-color:${this.color};`;
  }

  _renderTimestamp() {
    if (!this.timestamp) return nothing;

    return html`
      <div
        class=${classMap({
          'pe-timeline-item__timestamp': true,
          'pe-timeline-item__timestamp--top': this.placement === 'top',
          'pe-timeline-item__timestamp--bottom': this.placement === 'bottom'
        })}
      >
        ${this.timestamp}
      </div>
    `;
  }

  render() {
    const nodeClasses = {
      'pe-timeline-item__node': true,
      'pe-timeline-item__node--large': this.size === 'large',
      'pe-timeline-item__node--hollow': this.hollow,
      'pe-timeline-item__node--primary': this.type === 'primary',
      'pe-timeline-item__node--success': this.type === 'success',
      'pe-timeline-item__node--warning': this.type === 'warning',
      'pe-timeline-item__node--danger': this.type === 'danger',
      'pe-timeline-item__node--info': this.type === 'info'
    };

    return html`
      <div
        class=${classMap({
          'pe-timeline-item__wrapper': true,
          'pe-timeline-item__wrapper--reverse': this._shouldReverse
        })}
      >
        <div class="pe-timeline-item__tail"></div>

        <div
          class=${classMap(nodeClasses)}
          style=${this._nodeStyle}
        >
          <slot name="dot"></slot>
        </div>

        <div
          class=${classMap({
            'pe-timeline-item__content': true,
            'pe-timeline-item__content--center': this.center
          })}
        >
          ${this.placement === 'top' ? this._renderTimestamp() : nothing}

          <slot></slot>

          ${this.placement === 'bottom' ? this._renderTimestamp() : nothing}
        </div>
      </div>
    `;
  }
}

Pe.define('pe-timeline-item', PeTimelineItem);