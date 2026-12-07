// components/base/pe-collapse.js
import { html, css } from 'lit';

export class PeCollapse extends Pe.LitElement {
  static properties = {
    open: { type: Boolean, reflect: true },
    disabled: { type: Boolean, reflect: true },
  };

  static styles = css`
    :host {
      display: block;
      border: 1px solid var(--pe-border-color, #e5e7eb);
      border-radius: var(--pe-border-radius, 6px);
      background: var(--pe-bg-color, #fff);
      overflow: hidden;
    }

    :host([disabled]) {
      opacity: 0.6;
    }

    .pe-collapse-header {
      display: flex;
      align-items: center;
      justify-content: space-between;
      padding: 12px 16px;
      cursor: pointer;
      user-select: none;
    }

    :host([disabled]) .pe-collapse-header {
      cursor: not-allowed;
    }

    .pe-collapse-title {
      font-weight: 600;
      color: var(--pe-text-color, #1f2937);
    }

    .pe-collapse-arrow {
      transition: transform 0.2s ease;
      color: var(--pe-text-secondary, #6b7280);
    }

    :host([open]) .pe-collapse-arrow {
      transform: rotate(90deg);
    }

    .pe-collapse-body {
      display: none;
      padding: 0 16px 16px;
      color: var(--pe-text-color, #1f2937);
    }

    :host([open]) .pe-collapse-body {
      display: block;
    }
  `;

  constructor() {
    super();
    this.open = false;
    this.disabled = false;
  }

  toggle() {
    if (this.disabled) return;

    this.open = !this.open;

    this.dispatchEvent(
      new CustomEvent('pe-change', {
        bubbles: true,
        composed: true,
        detail: { open: this.open },
      })
    );
  }

  handleHeaderClick() {
    this.toggle();
  }

  handleHeaderKeydown(e) {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      this.toggle();
    }
  }

  render() {
    return html`
      <div
        class="pe-collapse-header"
        role="button"
        tabindex=${this.disabled ? -1 : 0}
        @click=${this.handleHeaderClick}
        @keydown=${this.handleHeaderKeydown}
      >
        <div class="pe-collapse-title">
          <slot name="title">标题</slot>
        </div>

        <span class="pe-collapse-arrow">▶</span>
      </div>

      <div class="pe-collapse-body">
        <slot></slot>
      </div>
    `;
  }
}
Pe.define('pe-collapse', PeCollapse);