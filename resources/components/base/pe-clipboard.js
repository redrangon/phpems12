// components/data/pe-clipboard.js
import { html, css, nothing } from 'lit';

/**
 * pe-clipboard 剪贴板
 *
 * @prop {String}  text     - 要复制的文本内容
 * @prop {String}  target   - 复制目标元素选择器（优先级低于 text）
 * @prop {String}  action   - 操作类型：copy | cut
 * @prop {Boolean} disabled - 是否禁用
 *
 * @event pe-copy   - detail: { text, success }
 * @event pe-change - detail: { text, success }
 */
export class PeClipboard extends Pe.LitElement {
  static properties = {
    text: { type: String },
    target: { type: String },
    action: { type: String },
    disabled: { type: Boolean },

    _copied: { state: true }
  };

  static styles = css`
    :host {
      display: inline-block;
      font-family: inherit;
    }

    .pe-clipboard {
      display: inline-flex;
      align-items: center;
      gap: 8px;
      cursor: pointer;
    }

    :host([disabled]) .pe-clipboard {
      cursor: not-allowed;
      opacity: 0.6;
    }

    .pe-clipboard__feedback {
      font-size: 12px;
      color: var(--pe-color-success, #67c23a);
      opacity: 0;
      transition: opacity 0.3s;
      white-space: nowrap;
    }

    .pe-clipboard__feedback--visible {
      opacity: 1;
    }
  `;

  constructor() {
    super();
    this.text = '';
    this.target = '';
    this.action = 'copy';
    this.disabled = false;

    this._copied = false;
    this._feedbackTimer = null;
  }

  disconnectedCallback() {
    super.disconnectedCallback();
    if (this._feedbackTimer) {
      clearTimeout(this._feedbackTimer);
      this._feedbackTimer = null;
    }
  }

  _getCopyText() {
    if (this.text) return this.text;

    if (this.target) {
      const el = document.querySelector(this.target);
      if (el) {
        if (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA') {
          return el.value;
        }
        return el.textContent || '';
      }
    }

    const slot = this.renderRoot.querySelector('slot');
    if (slot) {
      const nodes = slot.assignedNodes({ flatten: true });
      const text = nodes
        .map((node) => {
          if (node.nodeType === Node.TEXT_NODE) return node.textContent;
          if (node.nodeType === Node.ELEMENT_NODE) {
            if (node.tagName === 'INPUT' || node.tagName === 'TEXTAREA') {
              return node.value;
            }
            return node.textContent || '';
          }
          return '';
        })
        .join('');
      return text;
    }

    return '';
  }

  async _copyToClipboard(text) {
    if (navigator.clipboard && window.isSecureContext) {
      try {
        await navigator.clipboard.writeText(text);
        return true;
      } catch (e) {
        // fallback
      }
    }

    // Fallback: textarea + execCommand
    const textarea = document.createElement('textarea');
    textarea.value = text;
    textarea.style.position = 'fixed';
    textarea.style.left = '-9999px';
    textarea.style.top = '-9999px';
    textarea.setAttribute('readonly', '');

    document.body.appendChild(textarea);
    textarea.select();

    let success = false;
    try {
      success = document.execCommand(this.action === 'cut' ? 'cut' : 'copy');
    } catch (e) {
      success = false;
    }

    document.body.removeChild(textarea);
    return success;
  }

  async copy() {
    if (this.disabled) return;

    const text = this._getCopyText();
    if (!text) {
      this._emitEvent('', false);
      return;
    }

    const success = await this._copyToClipboard(text);

    if (success) {
      this._copied = true;

      if (this._feedbackTimer) {
        clearTimeout(this._feedbackTimer);
      }

      this._feedbackTimer = setTimeout(() => {
        this._copied = false;
        this._feedbackTimer = null;
      }, 2000);
    }

    this._emitEvent(text, success);
  }

  _emitEvent(text, success) {
    this.dispatchEvent(
      new CustomEvent('pe-copy', {
        detail: { text, success },
        bubbles: true,
        composed: true
      })
    );

    this.dispatchEvent(
      new CustomEvent('pe-change', {
        detail: { text, success },
        bubbles: true,
        composed: true
      })
    );
  }

  _onClick(e) {
    e.preventDefault();
    this.copy();
  }

  render() {
    return html`
      <div
        class="pe-clipboard"
        @click=${this._onClick}
        role="button"
        tabindex=${this.disabled ? -1 : 0}
        @keydown=${(e) => {
          if (e.key === 'Enter' || e.key === ' ') {
            e.preventDefault();
            this.copy();
          }
        }}
      >
        <slot></slot>

        <span
          class=${this._copied
            ? 'pe-clipboard__feedback pe-clipboard__feedback--visible'
            : 'pe-clipboard__feedback'}
        >
          已复制
        </span>
      </div>
    `;
  }
}

Pe.define('pe-clipboard', PeClipboard);