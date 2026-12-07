// components/pe-date-picker.js
import { html, css, LitElement } from 'lit';

class PeDatePicker extends LitElement {
  static properties = {
    value: { type: String },
    label: { type: String },
    placeholder: { type: String },
    disabled: { type: Boolean, reflect: true },
    min: { type: String }, // 最小日期 YYYY-MM-DD
    max: { type: String }, // 最大日期 YYYY-MM-DD
    error: { type: String },
  };

  static styles = css`
    :host {
      display: inline-block;
      width: 100%;
      font-family: inherit;
    }

    .wrapper {
      display: flex;
      flex-direction: column;
      gap: 4px;
    }

    label {
      font-size: 14px;
      color: #374151;
      font-weight: 500;
    }

    /* 核心：隐藏原生 input 的默认样式并重新绘制 */
    input[type="date"] {
      appearance: none;
      -webkit-appearance: none;
      width: 100%;
      padding: 8px 12px;
      font-size: 14px;
      border: 1px solid #d1d5db;
      border-radius: 6px;
      outline: none;
      color: #1f2937;
      background-color: #fff;
      transition: border-color 0.2s, box-shadow 0.2s;
      box-sizing: border-box;
      cursor: pointer;
    }

    /* 聚焦状态 */
    input[type="date"]:focus {
      border-color: #3b82f6;
      box-shadow: 0 0 0 3px rgba(59, 130, 246, 0.2);
    }

    /* 错误状态 */
    :host([error]) input {
      border-color: #ef4444;
    }

    /* 禁用状态 */
    :host([disabled]) input {
      background-color: #f3f4f6;
      cursor: not-allowed;
      color: #9ca3af;
    }

    .error-msg {
      font-size: 12px;
      color: #ef4444;
      min-height: 18px;
    }
    
    /* 自定义日历图标 (可选，利用伪元素覆盖原生图标) */
    input[type="date"]::-webkit-calendar-picker-indicator {
      cursor: pointer;
      opacity: 0.6;
      transition: 0.2s;
    }
    input[type="date"]::-webkit-calendar-picker-indicator:hover {
      opacity: 1;
    }
  `;

  constructor() {
    super();
    this.value = '';
    this.placeholder = '请选择日期';
    this.disabled = false;
  }

  _handleChange(e) {
    this.value = e.target.value;
    this.dispatchEvent(new CustomEvent('pe-change', {
      detail: { value: this.value },
      bubbles: true,
      composed: true
    }));
  }

  render() {
    return html`
      <div class="wrapper">
        ${this.label ? html`<label>${this.label}</label>` : ''}
        <input 
          type="date" 
          .value=${this.value}
          ?disabled=${this.disabled}
          min=${this.min || ''}
          max=${this.max || ''}
          placeholder=${this.placeholder}
          @change=${this._handleChange}
        />
        <div class="error-msg">${this.error}</div>
      </div>
    `;
  }
}

customElements.define('pe-date-picker', PeDatePicker);