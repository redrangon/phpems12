// components/base/pe-tag.js
import { html, css } from 'lit';

export class PeTag extends Pe.LitElement {
  static properties = {
    type: { type: String, reflect: true },
    closable: { type: Boolean, reflect: true },
    disabled: { type: Boolean, reflect: true },
  };

  static styles = css`
    :host {
      display: inline-flex;
    }

    :host([disabled]) {
      opacity: 0.6;
      pointer-events: none;
    }

    .pe-tag {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      padding: 2px 10px;
      font-size: 12px;
      line-height: 20px;
      border-radius: var(--pe-border-radius, 4px);
      border: 1px solid var(--pe-border-color, #e5e7eb);
      background: var(--pe-bg-color, #f3f4f6);
      color: var(--pe-text-color, #1f2937);
      white-space: nowrap;
    }

    :host([type='primary']) .pe-tag {
      background: #eff6ff;
      border-color: #bfdbfe;
      color: #1d4ed8;
    }

    :host([type='success']) .pe-tag {
      background: #f0fdf4;
      border-color: #bbf7d0;
      color: #15803d;
    }

    :host([type='warning']) .pe-tag {
      background: #fffbeb;
      border-color: #fde68a;
      color: #b45309;
    }

    :host([type='danger']) .pe-tag {
      background: #fef2f2;
      border-color: #fecaca;
      color: #b91c1c;
    }

    .pe-tag-close {
      border: none;
      background: transparent;
      padding: 0;
      font-size: 14px;
      line-height: 1;
      color: inherit;
      opacity: 0.7;
      cursor: pointer;
    }

    .pe-tag-close:hover {
      opacity: 1;
    }
  `;

  constructor() {
    super();
    this.type = '';
    this.closable = false;
    this.disabled = false;
  }

  handleClose(e) {
    if (this.disabled) return;

    e.stopPropagation();

    this.dispatchEvent(
      new CustomEvent('pe-close', {
        bubbles: true,
        composed: true,
      })
    );
  }

  render() {
    return html`
      <span class="pe-tag">
        <slot></slot>

        ${this.closable
          ? html`
              <button
                type="button"
                class="pe-tag-close"
                @click=${this.handleClose}
              >
                ×
              </button>
            `
          : ''}
      </span>
    `;
  }
}

Pe.define('pe-tag', PeTag);