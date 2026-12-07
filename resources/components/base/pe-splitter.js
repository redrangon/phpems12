// components/layout/pe-splitter.js
import { html, css } from 'lit';

export class PeSplitter extends Pe.LitElement {
  static properties = {
    // 【关键修复】添加 reflect: true，确保 JS 默认值同步到 DOM 标签
    direction: { type: String, reflect: true }, 
    min: { type: Number },
    _size: { state: true },
    _dragging: { state: true }
  };

  static styles = css`
    :host {
      display: flex;
      width: 100%;
      height: 100%;
      overflow: hidden;
      position: relative;
      box-sizing: border-box;
      user-select: none;
      /* 默认即为水平布局的基础样式 */
      flex-direction: row; 
    }

    /* 面板通用样式 */
    .pane {
      position: relative;
      overflow: auto;
      min-width: 0; 
      min-height: 0;
      z-index: 1; 
    }

    /* 拖拽把手容器 */
    .bar-container {
      flex-shrink: 0;
      position: relative;
      z-index: 100; 
      display: flex;
      align-items: center;
      justify-content: center;
      background: transparent;
      /* 默认水平布局下的把手样式 */
      width: 12px; 
      height: 100%;
      cursor: col-resize;
    }

    /* 视觉线条 */
    .bar-line {
      background: var(--pe-border-color, #e4e7ed);
      transition: all 0.2s;
      /* 默认水平布局下的线条样式 */
      width: 1px; 
      height: 100%;
    }

    /* --- 垂直布局覆盖样式 --- */
    :host([direction='vertical']) { 
      flex-direction: column; 
    }
    
    :host([direction='vertical']) .bar-container {
      width: 100%;
      height: 12px;
      cursor: row-resize;
    }
    
    :host([direction='vertical']) .bar-line {
      width: 100%;
      height: 1px;
    }

    /* 激活/悬停状态 */
    .bar-container:hover .bar-line,
    .bar-container.active .bar-line {
      background: var(--pe-color-primary, #409eff);
    }
    :host([direction='horizontal']) .bar-container:hover .bar-line { width: 2px; }
    :host([direction='vertical']) .bar-container:hover .bar-line { height: 2px; }

    /* 全局遮罩层 */
    .mask {
      position: fixed;
      top: 0; left: 0; right: 0; bottom: 0;
      z-index: 9999;
      display: none;
    }
    .mask.active { display: block; }
    :host([direction='horizontal']) .mask.active { cursor: col-resize; }
    :host([direction='vertical']) .mask.active { cursor: row-resize; }
  `;

  constructor() {
    super();
    // 这里的赋值现在会通过 reflect: true 自动变成 <pe-splitter direction="horizontal">
    this.direction = 'horizontal'; 
    this.min = 50;
    this._size = 50; 
    this._dragging = false;
    
    this._onMove = this._onMove.bind(this);
    this._onUp = this._onUp.bind(this);
  }

  connectedCallback() {
    super.connectedCallback();
    this._observer = new ResizeObserver(() => this.requestUpdate());
    this._observer.observe(this);
  }

  disconnectedCallback() {
    super.disconnectedCallback();
    if (this._observer) this._observer.disconnect();
    this._cleanupEvents();
  }

  _cleanupEvents() {
    window.removeEventListener('mousemove', this._onMove);
    window.removeEventListener('mouseup', this._onUp);
  }

  _onDown(e) {
    e.preventDefault();
    e.stopPropagation();
    this._dragging = true;
    this.requestUpdate();
    window.addEventListener('mousemove', this._onMove);
    window.addEventListener('mouseup', this._onUp);
  }

  _onMove(e) {
    if (!this._dragging) return;
    const rect = this.getBoundingClientRect();
    if (rect.width === 0 || rect.height === 0) return;

    let newSize = 0;
    if (this.direction === 'horizontal') {
      newSize = ((e.clientX - rect.left) / rect.width) * 100;
    } else {
      newSize = ((e.clientY - rect.top) / rect.height) * 100;
    }

    const totalSize = this.direction === 'horizontal' ? rect.width : rect.height;
    const minPercent = Math.max(0, (this.min / totalSize) * 100);
    const maxPercent = 100 - minPercent;
    this._size = Math.min(Math.max(newSize, minPercent), maxPercent);
  }

  _onUp() {
    if (this._dragging) {
      this._dragging = false;
      this.requestUpdate();
      this._cleanupEvents();
      this.dispatchEvent(new CustomEvent('pe-resize', {
        detail: { size: this._size },
        bubbles: true,
        composed: true
      }));
    }
  }

  render() {
    const isH = this.direction === 'horizontal';
    const firstStyle = isH 
      ? `flex: 0 0 ${this._size}%; max-width: ${this._size}%;` 
      : `flex: 0 0 ${this._size}%; max-height: ${this._size}%;`;

    return html`
      <div class="pane" style="${firstStyle}">
        <slot name="first"></slot>
      </div>
      <div class="bar-container ${this._dragging ? 'active' : ''}" @mousedown=${this._onDown}>
        <div class="bar-line"></div>
      </div>
      <div class="pane" style="flex: 1;">
        <slot name="second"></slot>
      </div>
      <div class="mask ${this._dragging ? 'active' : ''}"></div>
    `;
  }
}

Pe.define('pe-splitter', PeSplitter);