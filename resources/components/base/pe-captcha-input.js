// components/base/pe-captcha-input.js

import {html, css} from 'lit';
import './pe-input.js';

class PeCaptchaInput extends Pe.LitElement {
    static properties = {
        // 输入框属性
        type: {type: String},
        placeholder: {type: String},
        value: {type: String},
        disabled: {type: Boolean, reflect: true},
        required: {type: Boolean, reflect: true},
        name: {type: String},

        label: {type: String},
        labelPosition: {type: String, reflect: true, attribute: 'label-position'},
        labelWidth: {type: String, attribute: 'label-width'},
        help: {type: String},
        error: {type: String},
        rules: {type: String},

        // 验证码特有属性
        captchaUrl: {type: String, attribute: 'captcha-url'},       // 接口地址
        captchaId: {type: String, attribute: 'captcha-id'},        // 只读：当前验证码 id
        captchaWidth: {type: String, attribute: 'captcha-width'},
        captchaHeight: {type: String, attribute: 'captcha-height'},
        captchaLoading: {type: Boolean, attribute: false},         // 内部状态
    };

    static styles = css`
        :host {
            display: inline-flex;
            flex-direction: column;
            width: 100%;
            box-sizing: border-box;
            font-family: var(--pe-font-family, sans-serif);
            font-size: var(--pe-font-size, 14px);
            color: var(--pe-text-color, #1f2937);

            --pe-input-label-width: auto;
            --pe-input-control-height: 40px;
            --pe-captcha-width: 110px;
        }

        :host([label-position='left']) {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-captcha-label {
            display: inline-flex;
            align-items: center;
            min-height: var(--pe-input-control-height);
            margin-bottom: 4px;
            color: var(--pe-text-color, #1f2937);
            font-size: var(--pe-font-size, 14px);
            line-height: 1.4;
            cursor: default;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-captcha-label {
            flex: 0 0 var(--pe-input-label-width, auto);
            width: var(--pe-input-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
        }

        .pe-captcha-label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
        }

        .pe-captcha-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        .pe-captcha-row {
            display: flex;
            align-items: center;
            gap: 8px;
        }

        pe-input {
            flex: 1 1 auto;
            min-width: 0;
        }

        .pe-captcha-image {
            flex: 0 0 auto;
            height: var(--pe-input-control-height,40px);
            width: var(--pe-captcha-width, 120px);
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            background: var(--pe-bg-active, #f3f4f6);
            cursor: pointer;
            overflow: hidden;
            display: flex;
            align-items: center;
            justify-content: center;
            transition: border-color var(--pe-transition, 0.2s),
            box-shadow var(--pe-transition, 0.2s);
            user-select: none;
        }

        .pe-captcha-image:hover {
            border-color: var(--pe-color-primary, #4f46e5);
        }

        .pe-captcha-image:active {
            box-shadow: 0 0 0 3px var(--pe-color-primary-light, #eef2ff);
        }

        .pe-captcha-image img {
            width: 100%;
            height: 100%;
            object-fit: cover;
            display: block;
        }

        .pe-captcha-placeholder {
            font-size: 12px;
            color: var(--pe-text-secondary, #6b7280);
            padding: 0 4px;
            text-align: center;
            line-height: 1.2;
        }

        .pe-captcha-placeholder.is-loading {
            color: var(--pe-color-primary, #4f46e5);
        }

        .pe-captcha-msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-captcha-msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }
    `;

    constructor() {
        super();
        this.type = 'text';
        this.placeholder = '请输入验证码';
        this.value = '';
        this.disabled = false;
        this.required = false;
        this.name = '';

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';
        this.rules = '';

        this.captchaUrl = '';
        this.captchaId = '';
        this.captchaWidth = '110px';
        this.captchaHeight = '';
        this.captchaLoading = false;

        this._captchaImage = ''; // base64
        this._fetchAbort = null;
    }

    updated(changed) {
        if (changed.has('labelWidth')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-input-label-width', this.labelWidth);
            } else {
                this.style.removeProperty('--pe-input-label-width');
            }
        }
        if (changed.has('captchaWidth')) {
            if (this.captchaWidth) {
                this.style.setProperty('--pe-captcha-width', this.captchaWidth);
            } else {
                this.style.removeProperty('--pe-captcha-width');
            }
        }
        if (changed.has('captchaHeight')) {
            if (this.captchaHeight) {
                this.style.setProperty('--pe-input-control-height', this.captchaHeight);
            } else {
                this.style.removeProperty('--pe-input-control-height');
            }
        }
        // 接口地址变化时自动拉取一次
        if (changed.has('captchaUrl') && this.captchaUrl) {
            this.reloadCaptcha();
        }
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this._fetchAbort?.abort();
    }

    /**
     * 请求验证码接口，返回 { id, image }
     */
    async fetchCaptcha() {
        if (!this.captchaUrl) return;

        // 中止上一次未完成的请求
        this._fetchAbort?.abort();
        const controller = new AbortController();
        this._fetchAbort = controller;

        this.captchaLoading = true;

        try {
            const res = await fetch(this.captchaUrl, {
                signal: controller.signal,
                credentials: 'include',
            });
            if (!res.ok) throw new Error(`HTTP ${res.status}`);
            const json = await res.json();

            if (json.code !== 200) throw new Error(json.msg || '验证码获取失败');

            const {id, image} = json.data || {};
            if (!id || !image) throw new Error('验证码响应格式错误');

            this.captchaId = id;
            this._captchaImage = image;

            // 抛出事件，方便外部同步获取 id
            Pe.emit(this, 'pe-captcha-loaded', {id, name: this.name});
        } catch (err) {
            if (err.name === 'AbortError') return;
            console.error('[pe-captcha-input] fetch failed:', err);
            this._captchaImage = '';
            this.captchaId = '';
            Pe.emit(this, 'pe-captcha-error', {
                error: err,
                name: this.name,
            });
        } finally {
            if (this._fetchAbort === controller) {
                this.captchaLoading = false;
                this._fetchAbort = null;
            }
        }
    }

    /** 点击图片重载 */
    reloadCaptcha() {
        this._captchaImage = '';   // 立即清空，显示 loading 态
        this.value = '';           // 刷新后清空输入框更合理，如不想清可移除
        this.fetchCaptcha();
    }

    handleInput(e) {
        this.value = e.detail.value;
        Pe.emit(this, 'pe-input', {
            name: this.name,
            value: this.value,
            captchaId: this.captchaId,
        });
    }

    handleBlur(e) {
        Pe.emit(this, 'pe-blur', {
            name: this.name,
            value: e.detail.value,
            captchaId: this.captchaId,
        });
    }

    handleChange(e) {
        Pe.emit(this, 'pe-change', {
            name: this.name,
            value: e.detail.value,
            captchaId: this.captchaId,
        });
    }

    focus() {
        this.renderRoot.querySelector('pe-input')?.focus();
    }

    blur() {
        this.renderRoot.querySelector('pe-input')?.blur();
    }

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label
                    class="pe-captcha-label ${this.required ? 'is-required' : ''}"
                    @click=${() => this.focus()}
            >
                ${this.label}
            </label>
        `;
    }

    renderCaptchaImage() {
        const hasImage = !!this._captchaImage;
        return html`
            <div
                    class="pe-captcha-image"
                    title="点击刷新验证码"
                    role="button"
                    tabindex="0"
                    @click=${this.reloadCaptcha}
                    @keydown=${(e) => {
            if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                this.reloadCaptcha();
            }
        }}
            >
                ${hasImage
            ? html`<img src=${this._captchaImage} alt="验证码" />`
            : html`<span class="pe-captcha-placeholder ${this.captchaLoading ? 'is-loading' : ''}">
                            ${this.captchaLoading ? '加载中…' : '点击刷新'}
                        </span>`}
            </div>
        `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;
        return html`
            <div class="pe-captcha-msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    render() {
        return html`
            ${this.renderLabel()}

            <div class="pe-captcha-field">
                <div class="pe-captcha-row">
                    <pe-input
                            type=${this.type}
                            placeholder=${this.placeholder}
                            .value=${this.value}
                            ?disabled=${this.disabled}
                            ?required=${this.required}
                            name=${this.name}
                            @pe-input=${this.handleInput}
                            @pe-change=${this.handleChange}
                            @pe-blur=${this.handleBlur}
                    ></pe-input>
                    ${this.renderCaptchaImage()}
                </div>
                ${this.renderMessage()}
            </div>
        `;
    }
}

Pe.define('pe-captcha-input', PeCaptchaInput);