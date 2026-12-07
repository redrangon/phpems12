// components/base/pe-editor.js
//
// 富文本编辑器，基于 wangEditor。
// 不使用 Shadow DOM（wangEditor 依赖 light DOM），
// 但对外 API 与 pe-input 保持一致：
//   value / name / label / label-position / label-width
//   help / error-message / rules
//   事件 pe-input / pe-change
//
// 依赖：
//   页面 <script src> 引入 wangEditor（window.wangEditor）
//   或 importmap + import { createEditor, createToolbar } from '@wangeditor/editor'
//   CSS 由 pe-editor.css 提供

import { html, css } from 'lit';

let _uid = 0;
const nextId = () => `pe-editor-${++_uid}`;

class PeEditor extends Pe.LitElement {
    static properties = {
        // ---- 值 ----
        value: { type: String },
        name: { type: String },
        placeholder: { type: String },
        disabled: { type: Boolean, reflect: true },
        readonly: { type: Boolean, reflect: true },

        // ---- label ----
        label: { type: String },
        labelPosition: { type: String, reflect: true, attribute: 'label-position' },
        labelWidth: { type: String, attribute: 'label-width' },
        help: { type: String },
        error: { type: String, attribute: 'error' },
        rules: { type: String },
        required: { type: Boolean, reflect: true },

        // ---- 编辑器特有 ----
        height: { type: String },
    };

    /**
     * 关键：不使用 Shadow DOM。
     * 模板直接渲染到组件自身（light DOM），
     * wangEditor 才能在内部正常工作。
     */
    createRenderRoot() {
        return this;
    }

    constructor() {
        super();
        this.value = '';
        this.name = '';
        this.placeholder = '请输入内容...';
        this.disabled = false;
        this.readonly = false;

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';
        this.rules = '';
        this.required = false;

        this.height = '300px';

        this._editor = null;
        this._toolbar = null;
        this._containerId = nextId();
        this._toolbarId = `${this._containerId}-toolbar`;
    }

    firstUpdated() {
        this._initEditor();
    }

    updated(changed) {
        // labelWidth 同步到 CSS 变量
        if (changed.has('labelWidth') || changed.has('labelPosition')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-editor-label-width', this.labelWidth);
            } else if (this.labelPosition === 'left') {
                this.style.setProperty('--pe-editor-label-width', '80px');
            } else {
                this.style.removeProperty('--pe-editor-label-width');
            }
        }

        // 外部改 value，同步到编辑器
        if (changed.has('value') && this._editor) {
            const current = this._editor.getHtml();
            if (current !== this.value) {
                this._editor.setHtml(this.value || '<p><br></p>');
            }
        }

        // 禁用 / 只读
        if (changed.has('disabled') && this._editor) {
            if (this.disabled) this._editor.disable();
            else this._editor.enable();
        }

        if (changed.has('readonly') && this._editor) {
            if (this.readonly) this._editor.disable();
            else if (!this.disabled) this._editor.enable();
        }
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        if (this._editor) {
            this._editor.destroy();
            this._editor = null;
        }
    }

    _initEditor() {
        const wang = window.wangEditor;
        if (!wang || !wang.createEditor) {
            console.error('[pe-editor] wangEditor 未加载，请先引入');
            return;
        }

        // Light DOM 下，this.querySelector 就能查到
        const container = this.querySelector(`#${this._containerId}`);
        const toolbarContainer = this.querySelector(`#${this._toolbarId}`);

        if (!container) {
            console.error('[pe-editor] 找不到编辑容器', this._containerId);
            return;
        }

        this._editor = wang.createEditor({
            selector: container,
            html: this.value || '<p><br></p>',
            config: {
                placeholder: this.placeholder,
                onChange: (editor) => {
                    this.value = editor.getHtml();
                    Pe.emit(this, 'pe-input', {
                        name: this.name,
                        value: this.value,
                    });
                    Pe.emit(this, 'pe-change', {
                        name: this.name,
                        value: this.value,
                    });
                },
            },
            mode: 'default',
        });

        if (toolbarContainer) {
            this._toolbar = wang.createToolbar({
                editor: this._editor,
                selector: toolbarContainer,
                config: {},
                mode: 'default',
            });
        }

        this.editor = this._editor;

        if (this.disabled || this.readonly) {
            this._editor.disable();
        }
    }

    // ==================== 公共方法 ====================

    focus() {
        this._editor?.focus();
    }

    blur() {
        this._editor?.blur();
    }

    getHtml() {
        return this._editor?.getHtml() || '';
    }

    setHtml(html) {
        this._editor?.setHtml(html || '<p><br></p>');
    }

    clear() {
        this.setHtml('');
    }

    // ==================== 渲染 ====================

    renderLabel() {
        if (!this.label) return null;
        return html`
      <label
        class="pe-editor-label ${this.required ? 'is-required' : ''}"
        @click=${() => this.focus()}
      >
        ${this.label}
      </label>
    `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;
        return html`
      <div class="pe-editor-msg ${this.error ? 'is-error' : ''}">
        ${msg}
      </div>
    `;
    }

    render() {
        return html`
      <div class="pe-editor-root">
        ${this.renderLabel()}
        <div class="pe-editor-field">
          <div id=${this._toolbarId} class="pe-editor-toolbar"></div>
          <div
            id=${this._containerId}
            class="pe-editor-content"
            style="height:${this.height};"
          ></div>
          ${this.renderMessage()}
        </div>
      </div>
    `;
    }
}

Pe.define('pe-editor', PeEditor);