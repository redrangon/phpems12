// components/back-top/pe-back-top.js
import { html, css } from 'lit';

class PeBackTop extends Pe.LitElement {
  static properties = {
    visibilityHeight: { type: Number },
    right: { type: Number },
    bottom: { type: Number },
    target: { type: String },
    duration: { type: Number },
    // 内部状态
    _visible: { state: true }
  };

  constructor() {
    super();
    this.visibilityHeight = 200;
    this.right = 40;
    this.bottom = 40;
    this.target = '';
    this.duration = 500;

    this._visible = false;
    this._scrollContainer = null;

    this._handleScroll = this._throttle(this._checkScroll.bind(this), 100);
  }

  connectedCallback() {
    super.connectedCallback();
    this._initScrollContainer();
    this._addScrollListener();
    // 初始检查一次
    this._checkScroll();
  }

  disconnectedCallback() {
    super.disconnectedCallback();
    this._removeScrollListener();
  }

  updated(changedProperties) {
    super.updated(changedProperties);
    if (changedProperties.has('target')) {
      this._initScrollContainer();
      this._removeScrollListener();
      this._addScrollListener();
      this._checkScroll();
    }
  }

  // ==================== 初始化 ====================

  _initScrollContainer() {
    if (this.target) {
      this._scrollContainer = document.querySelector(this.target);
      if (!this._scrollContainer) {
        console.warn(`pe-back-top: target "${this.target}" not found, fallback to window`);
        this._scrollContainer = window;
      }
    } else {
      this._scrollContainer = window;
    }
  }

  _addScrollListener() {
    const container = this._scrollContainer;
    if (container && container.addEventListener) {
      container.addEventListener('scroll', this._handleScroll, { passive: true });
    }
  }

  _removeScrollListener() {
    const container = this._scrollContainer;
    if (container && container.removeEventListener) {
      container.removeEventListener('scroll', this._handleScroll);
    }
  }

  // ==================== 核心逻辑 ====================

  _checkScroll() {
    let scrollTop;
    if (this._scrollContainer === window) {
      scrollTop = document.documentElement.scrollTop || document.body.scrollTop;
    } else {
      scrollTop = this._scrollContainer.scrollTop;
    }
    this._visible = scrollTop >= this.visibilityHeight;
  }

  _handleClick(e) {
    e.stopPropagation();
    this._scrollToTop();

    this.dispatchEvent(new CustomEvent('pe-click', {
      bubbles: true,
      composed: true
    }));
  }

  _scrollToTop() {
    const container = this._scrollContainer;
    const isWindow = container === window;

    const startTop = isWindow
      ? (document.documentElement.scrollTop || document.body.scrollTop)
      : container.scrollTop;

    if (startTop === 0) return;

    const startTime = performance.now();
    const duration = this.duration;

    const easeInOutCubic = (t) => {
      return t < 0.5
        ? 4 * t * t * t
        : (t - 1) * (2 * t - 2) * (2 * t - 2) + 1;
    };

    const animate = (currentTime) => {
      const elapsed = currentTime - startTime;
      const progress = Math.min(elapsed / duration, 1);
      const easedProgress = easeInOutCubic(progress);
      const currentTop = startTop * (1 - easedProgress);

      if (isWindow) {
        window.scrollTo(0, currentTop);
      } else {
        container.scrollTop = currentTop;
      }

      if (progress < 1) {
        requestAnimationFrame(animate);
      }
    };

    requestAnimationFrame(animate);
  }

  // ==================== 工具方法 ====================

  _throttle(fn, delay) {
    let lastTime = 0;
    return function (...args) {
      const now = Date.now();
      if (now - lastTime >= delay) {
        lastTime = now;
        fn.apply(this, args);
      }
    };
  }

  // ==================== 渲染 ====================

  render() {
    return html`
      <div
        class="pe-back-top ${this._visible ? 'is-visible' : ''}"
        style="right: ${this.right}px; bottom: ${this.bottom}px;"
        @click="${this._handleClick}"
        title="回到顶部"
      >
        <slot>
          <div class="pe-back-top-default">
            <svg viewBox="0 0 1024 1024" width="22" height="22" fill="currentColor">
              <path d="M512 256l320 384H192z"></path>
            </svg>
          </div>
        </slot>
      </div>
    `;
  }

  // ==================== 样式 ====================

  static styles = css`
    :host {
      display: block;
    }
    .pe-back-top {
      position: fixed;
      z-index: 1000;
      cursor: pointer;
      opacity: 0;
      transform: scale(0.8);
      transition: opacity 0.3s ease, transform 0.3s ease;
      pointer-events: none;
    }
    .pe-back-top.is-visible {
      opacity: 1;
      transform: scale(1);
      pointer-events: auto;
    }
    .pe-back-top:hover {
      opacity: 0.85;
    }
    .pe-back-top:active {
      transform: scale(0.95);
    }
    .pe-back-top-default {
      width: 40px;
      height: 40px;
      border-radius: 50%;
      background-color: #409eff;
      color: #fff;
      display: flex;
      align-items: center;
      justify-content: center;
      box-shadow: 0 2px 12px 0 rgba(0, 0, 0, 0.15);
      transition: background-color 0.2s;
    }
    .pe-back-top-default:hover {
      background-color: #66b1ff;
    }
  `;
}

Pe.define('pe-back-top', PeBackTop);