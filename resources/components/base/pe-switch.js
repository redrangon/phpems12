// components/pe-switch.js
import { html, css, LitElement } from 'lit';

class PeSwitch extends LitElement {
  static properties = {
    checked: { type: Boolean, reflect: true },
    disabled: { type: Boolean, reflect: true },
    size: { type: String }, // 'small' | 'default'
  };

  static styles = css`
    :host {
      display: inline-block;
      vertical-align: middle;
    }

    .switch {
      position: relative;
      display: inline-block;
      width: 44px;
      height: 24px;
      background-color: #e5e7eb;
      border-radius: 24px;
      transition: background-color 0.3s;
      cursor: pointer;
    }

    /* 小尺寸 */
    :host([size="small"]) .switch {
      width: 36px;
      height: 20px;
    }

    /* 激活状态背景 */
    :host([checked]) .switch {
      background-color: #3b82f6;
    }

    /* 禁用状态 */
    :host([disabled]) .switch {
      opacity: 0.5;
      cursor: not-allowed;
    }

    /* 滑块圆点 */
    .switch::after {
      content: '';
      position: absolute;
      top: 2px;
      left: 2px;
      width: 20px;
      height: 20px;
      background-color: #fff;
      border-radius: 50%;
      box-shadow: 0 2px 4px rgba(0,0,0,0.2);
      transition: transform 0.3s cubic-bezier(0.4, 0.0, 0.2, 1);
    }

    /* 小尺寸滑块 */
    :host([size="small"]) .switch::after {
      width: 16px;
      height: 16px;
    }

    /* 激活时滑块移动 */
    :host([checked]) .switch::after {
      transform: translateX(20px);
    }
    
    :host([size="small"][checked]) .switch::after {
      transform: translateX(16px);
    }

    input {
      display: none;
    }
  `;

  constructor() {
    super();
    this.checked = false;
    this.size = 'default';
  }

  _toggle() {
    if (this.disabled) return;
    this.checked = !this.checked;
    this.dispatchEvent(new CustomEvent('pe-change', {
      detail: { checked: this.checked },
      bubbles: true,
      composed: true
    }));
  }

  render() {
    return html`
      <div class="switch" role="switch" aria-checked=${this.checked} @click=${this._toggle}></div>
    `;
  }
}

customElements.define('pe-switch', PeSwitch);
