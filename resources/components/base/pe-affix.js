// components/affix/pe-affix.js
import { html, css } from 'lit';

class PeAffix extends Pe.LitElement {
  static properties = {
    offset: { type: Number },
    position: { type: String },
    target: { type: String },
    zIndex: { type: Number },
    // 内部状态
    _fixed: { state: true },
    _rootStyle: { state: true },
    _affixStyle: { state: true }
  };

  constructor() {
    super();
    this.offset = 0;
    this.position = 'top';
    this.target = '';
    this.zIndex = 100;

    this._fixed = false;
    this._rootStyle = {};
    this._affixStyle = {};

    this._scrollContainer = null;
    this._targetElement = null;
    this._handleScroll = this._handleScroll.bind(this);
  }

  connectedCallback() {
    super.connectedCallback();
    this._initTarget();
    this._initScrollContainer();
    this._addScrollListener();
    // 初始计算一次
    requestAnimationFrame(() => this._updatePosition());
  }

  disconnectedCallback() {
    super.disconnectedCallback();
    this._removeScrollListener();
  }

  updated(changedProperties) {
    super.updated(changedProperties);
    if (changedProperties.has('target') || changedProperties.has('offset') || changedProperties.has('position')) {
      this._initTarget();
      this._initScrollContainer();
      this._updatePosition();
    }
  }

  // ==================== 初始化 ====================

  _initTarget() {
    if (this.target) {
      this._targetElement = document.querySelector(this.target);
      if (!this._targetElement) {
        console.warn(`pe-affix: target "${this.target}" not found, fallback to documentElement`);
        this._targetElement = document.documentElement;
      }
    } else {
      this._targetElement = document.documentElement;
    }
  }

  _initScrollContainer() {
    // 向上查找最近的可滚动容器
    this._scrollContainer = this._getScrollContainer(this) || window;
  }

  _getScrollContainer(el) {
    let parent = el.parentElement;
    while (parent) {
      const { overflow, overflowY, overflowX } = getComputedStyle(parent);
      if (/(auto|scroll|overlay)/.test(overflow + overflowY + overflowX)) {
        return parent;
      }
      parent = parent.parentElement;
    }
    return null;
  }

  _addScrollListener() {
    const container = this._scrollContainer;
    if (container && container.addEventListener) {
      container.addEventListener('scroll', this._handleScroll, { passive: true });
    }
    window.addEventListener('resize', this._handleScroll, { passive: true });
  }

  _removeScrollListener() {
    const container = this._scrollContainer;
    if (container && container.removeEventListener) {
      container.removeEventListener('scroll', this._handleScroll);
    }
    window.removeEventListener('resize', this._handleScroll);
  }

  // ==================== 核心逻辑 ====================

  _handleScroll() {
    this._updatePosition();
  }

  _updatePosition() {
    const rootEl = this.shadowRoot?.querySelector('.pe-affix-root');
    if (!rootEl) return;

    const rect = rootEl.getBoundingClientRect();
    const isTop = this.position === 'top';

    let scrollTop;
    let clientHeight;

    if (this._scrollContainer === window) {
      scrollTop = document.documentElement.scrollTop || document.body.scrollTop;
      clientHeight = window.innerHeight;
    } else {
      scrollTop = this._scrollContainer.scrollTop;
      clientHeight = this._scrollContainer.clientHeight;
    }

    let shouldFix = false;

    if (isTop) {
      shouldFix = rect.top <= this.offset;
    } else {
      shouldFix = (window.innerHeight - rect.bottom) <= this.offset;
    }

    // 处理 target 容器约束
    if (this._targetElement && this._targetElement !== document.documentElement) {
      const targetRect = this._targetElement.getBoundingClientRect();
      if (isTop) {
        shouldFix = shouldFix && rect.bottom > targetRect.top + this.offset;
      } else {
        shouldFix = shouldFix && rect.top < targetRect.bottom - this.offset;
      }
    }

    const wasFixed = this._fixed;

    if (shouldFix) {
      this._fixed = true;
      this._rootStyle = {
        width: rect.width + 'px',
        height: rect.height + 'px'
      };
      this._affixStyle = {
        position: 'fixed',
        zIndex: this.zIndex,
        width: rect.width + 'px',
        ...(isTop
          ? { top: this.offset + 'px' }
          : { bottom: this.offset + 'px' })
      };
    } else {
      this._fixed = false;
      this._rootStyle = {};
      this._affixStyle = {};
    }

    // 状态变化时触发 change 事件
    if (wasFixed !== this._fixed) {
      this.dispatchEvent(new CustomEvent('pe-change', {
        detail: { fixed: this._fixed },
        bubbles: true,
        composed: true
      }));
    }

    // 每次滚动都触发 scroll 事件
    this.dispatchEvent(new CustomEvent('pe-scroll', {
      detail: {
        scrollTop,
        fixed: this._fixed,
        rect
      },
      bubbles: true,
      composed: true
    }));
  }

  // ==================== 公开方法 ====================

  update() {
    this._updatePosition();
  }

  // ==================== 渲染 ====================

  render() {
    return html`
      <div class="pe-affix-root" style="${this._styleMap(this._rootStyle)}">
        <div class="pe-affix-content ${this._fixed ? 'is-fixed' : ''}" style="${this._styleMap(this._affixStyle)}">
          <slot></slot>
        </div>
      </div>
    `;
  }

  _styleMap(styles) {
    if (!styles || Object.keys(styles).length === 0) return '';
    return Object.entries(styles).map(([k, v]) => `${k}: ${v}`).join('; ');
  }

  // ==================== 样式 ====================

  static styles = css`
    :host {
      display: block;
    }
    .pe-affix-root {
      transition: none;
    }
    .pe-affix-content {
      transition: none;
    }
  `;
}

Pe.define('pe-affix', PeAffix);