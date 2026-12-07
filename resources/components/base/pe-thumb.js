import {html, css} from 'lit';
import {getCsrfToken} from '../core/pe-request.js';

let _uid = 0;
const nextId = () => `pe-thumb-${++_uid}`;

class PeThumb extends Pe.LitElement {
    // 表单关联：使 value 能随 <form> 提交，并支持原生 required 拦截
    static formAssociated = true;

    static properties = {
        value: {type: String},
        placeholder: {type: String},
        accept: {type: String},
        maxSize: {type: Number, attribute: 'max-size'},
        // 附件级别：public 直链；private 走鉴权下载（value 仍提交路径，key 供表单额外字段使用）
        scope: {type: String},
        // 私有附件的预览地址（通常是带 key 的下载 URL），由外部在编辑态回填
        preview: {type: String},
        disabled: {type: Boolean, reflect: true},
        required: {type: Boolean, reflect: true},
        name: {type: String},

        label: {type: String},
        labelPosition: {type: String, reflect: true, attribute: 'label-position'},
        labelWidth: {type: String, attribute: 'label-width'},
        help: {type: String},
        // 注意：不再 reflect。错误态由内部 .has-error 类驱动，避免初始 error 一有值就染色
        error: {type: String},
        rules: {type: String},

        // 预览地址与提交值拆分：_preview 只驱动 <img>，value 才是表单提交值
        _preview: {state: true},
        // 是否已交互：未交互不显示错误态，避免初始红框吓到用户
        _touched: {state: true},
    };

    static styles = css`
        :host {
            display: inline-flex;
            flex-direction: column;
            box-sizing: border-box;
            font-family: var(--pe-font-family, sans-serif);
            font-size: var(--pe-font-size, 14px);
            color: var(--pe-text-color, #1f2937);

            --pe-input-label-width: auto;
        }

        :host([disabled]) {
            opacity: 0.6;
            pointer-events: none;
        }

        /* label 在左：整体横向排列 */
        :host([label-position='left']) {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-thumb-label {
            display: inline-flex;
            align-items: center;
            color: var(--pe-text-color, #1f2937);
            font-size: var(--pe-font-size, 14px);
            line-height: 1.4;
            cursor: default;
            user-select: none;
            box-sizing: border-box;
            margin-bottom: 4px;
        }

        :host([label-position='left']) .pe-thumb-label {
            flex: 0 0 var(--pe-input-label-width, auto);
            width: var(--pe-input-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
        }

        .pe-thumb-label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
        }

        .pe-thumb-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        /* 定位锚点：尺寸与 wrapper 完全一致，删除按钮相对它定位。
           这样无论 field 多宽、label 怎么布局，按钮永远贴 wrapper 右上角 */
        .pe-thumb-anchor {
            position: relative;
            display: inline-flex;
            width: var(--pe-thumb-size, 160px);
            height: var(--pe-thumb-size, 160px);
            flex: 0 0 auto;
            align-self: flex-start; /* 避免在纵向 flex 容器中被拉伸 */
        }

        /* wrapper 填满 anchor */
        .pe-thumb-wrapper {
            width: 100%;
            height: 100%;
            border: 2px dashed var(--pe-border-color, #d1d5db);
            border-radius: var(--pe-border-radius, 8px);
            display: flex;
            align-items: center;
            justify-content: center;
            cursor: pointer;
            transition: border-color 0.2s, background 0.2s, box-shadow 0.2s;
            background: var(--pe-bg-secondary, #f9fafb);
            overflow: hidden;
            position: relative;
            box-sizing: border-box;
            outline: none;
        }

        .pe-thumb-wrapper:hover,
        .pe-thumb-wrapper:focus-visible {
            border-color: var(--pe-primary, #0f766e);
            background: rgba(15, 118, 110, 0.06);
        }

        .pe-thumb-wrapper:focus-visible {
            box-shadow: 0 0 0 3px rgba(15, 118, 110, 0.25);
        }

        .pe-thumb-wrapper.has-image {
            border-style: solid;
            border-color: var(--pe-border-color, #e5e7eb);
        }

        /* 错误态：由内部 .has-error 类驱动（仅交互后失败时出现），
           提高特异度以盖过 has-image 的灰边 */
        .pe-thumb-wrapper.has-error,
        .pe-thumb-wrapper.has-error.has-image {
            border-color: var(--pe-color-danger, #ef4444);
        }

        .pe-thumb-wrapper.has-error:focus-visible {
            box-shadow: 0 0 0 3px rgba(239, 68, 68, 0.25);
        }

        .pe-thumb-placeholder {
            display: flex;
            flex-direction: column;
            align-items: center;
            color: var(--pe-text-placeholder, #9ca3af);
            font-size: var(--pe-font-size-sm, 13px);
            pointer-events: none;
        }

        .pe-thumb-placeholder svg {
            width: 36px;
            height: 36px;
            margin-bottom: 8px;
            fill: var(--pe-border-color, #d1d5db);
        }

        /* 始终渲染 img，通过父级 has-image 控制显隐，避免切换图片时重建导致闪烁 */
        .pe-thumb-preview {
            width: 100%;
            height: 100%;
            object-fit: cover;
            display: none;
        }

        .pe-thumb-wrapper.has-image .pe-thumb-preview {
            display: block;
        }

        .pe-thumb-wrapper.has-image .pe-thumb-placeholder {
            display: none;
        }

        /* 删除按钮：相对 .pe-thumb-anchor 定位，永远贴 wrapper 右上角 */
        .pe-thumb-delete {
            position: absolute;
            top: 6px;
            right: 6px;
            width: 24px;
            height: 24px;
            border-radius: 50%;
            background: rgba(0, 0, 0, 0.55);
            color: #fff;
            border: none;
            cursor: pointer;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 16px;
            line-height: 1;
            transition: background 0.2s, opacity 0.2s;
            z-index: 2;
            padding: 0;
        }

        .pe-thumb-delete:hover {
            background: rgba(0, 0, 0, 0.75);
        }

        .pe-thumb-delete:focus-visible {
            outline: 2px solid var(--pe-primary, #0f766e);
            outline-offset: 2px;
        }

        .pe-thumb-msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-thumb-msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }

        input[type="file"] {
            display: none;
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.placeholder = '点击上传图片';
        this.accept = 'image/*';
        this.maxSize = 5;
        this.scope = 'public';
        this.preview = '';
        this.disabled = false;
        this.required = false;
        this.name = '';

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';
        // rules 由外层表单框架解析（如 'required,max-size:2'），本组件不内置规则引擎
        this.rules = '';

        this._preview = '';
        this._touched = false;
        this._thumbId = nextId();
        this._internals = this.attachInternals ? this.attachInternals() : null;
    }

    firstUpdated() {
        this._syncPreview();
        this._syncFormValue();
        this._updateValidity();
    }

    updated(changed) {
        if (changed.has('labelWidth')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-input-label-width', this.labelWidth);
            } else {
                this.style.removeProperty('--pe-input-label-width');
            }
        }

        // 外部赋 value 时，以 value 为预览源，保证已有图片正常展示
        if (changed.has('value') || changed.has('preview')) {
            this._syncPreview();
            this._syncFormValue();
        }

        if (changed.has('value') || changed.has('required')) {
            this._updateValidity();
        }
    }

    /**
     * 同步预览：以 value 为准。
     * - 外部受控赋值 value → _preview 同步为 value
     * - _handleFile 中先写 _preview 再写 value，此方法对两者相等时无副作用
     */
    _syncPreview() {
        const next = this.preview || this.value || '';
        if (next !== this._preview) {
            this._preview = next;
        }
    }

    get _input() {
        return this.shadowRoot.querySelector('input[type="file"]');
    }

    get _wrapper() {
        return this.renderRoot.querySelector('.pe-thumb-wrapper');
    }

    // 表单提交值：提交的是 value（若未对接后端，value 即 base64 DataURL，需注意后端字段长度）
    _syncFormValue() {
        if (this._internals) {
            this._internals.setFormValue(this.value || '');
        }
    }

    // 原生 <form> 提交时的 required 拦截
    _updateValidity() {
        if (!this._internals) return;
        const anchor = this._wrapper;
        if (this.required && !this.value) {
            this._internals.setValidity({customError: true}, '请上传图片', anchor);
        } else {
            this._internals.setValidity({});
        }
    }

    /**
     * 校验组件值，返回 boolean；失败时写入 this.error。
     * 主动校验视为已交互，保证错误态能显示。
     */
    validate() {
        this._touched = true;
        if (this.required && !this.value) {
            this.error = '请上传图片';
            return false;
        }
        this.error = '';
        return true;
    }

    /**
     * 覆写原生 reportValidity：同时触发 UI 错误提示与原生校验气泡。
     */
    reportValidity() {
        const ok = this.validate();
        if (this._internals) {
            this._internals.reportValidity();
        }
        return ok;
    }

    focus() {
        const w = this._wrapper;
        if (w && !this.disabled) {
            w.focus();
        } else if (this._internals && this._internals.focus) {
            this._internals.focus();
        }
    }

    blur() {
        const w = this._wrapper;
        if (w) w.blur();
    }

    handleClick() {
        if (this.disabled) return;
        this._touched = true;
        this._input.click();
    }

    handleKeydown(e) {
        // 仅当键盘事件来自容器本身时触发上传
        if (e.target !== e.currentTarget) return;
        if (this.disabled) return;
        if (e.key === 'Enter' || e.key === ' ' || e.key === 'Spacebar') {
            e.preventDefault();
            this.handleClick();
        }
    }

    handleBlur() {
        // 失焦视为已交互（可选：若产品不希望失焦就标红，可去掉此方法）
        this._touched = true;
        // 若必填且未填，失焦时给出提示（不改 value，仅同步 error 展示）
        if (this.required && !this.value) {
            this.error = '请上传图片';
        }
    }

    handleFileChange(e) {
        this._touched = true;
        const file = e.target.files[0];
        if (!file) return;
        this._handleFile(file);
        e.target.value = '';
    }

    /**
     * 解析 accept，返回是否匹配
     * 支持: 'image/*', 'image/png,image/jpeg', '.png,.jpg', '*'
     * 扩展名或 MIME 任一命中即通过
     */
    _matchAccept(file) {
        const accept = (this.accept || '').trim();
        if (!accept || accept === '*' || accept === '*/*') return true;

        const tokens = accept.split(',').map(t => t.trim()).filter(Boolean);
        const fileName = (file.name || '').toLowerCase();
        const mime = file.type || '';

        return tokens.some(token => {
            if (token.startsWith('.')) {
                return fileName.endsWith(token.toLowerCase());
            }
            if (token.endsWith('/*')) {
                return mime.startsWith(token.slice(0, -1)); // 'image/'
            }
            return mime === token;
        });
    }

    _handleFile(file) {
        this.error = '';

        // 校验类型（基于 accept）
        if (!this._matchAccept(file)) {
            const msg = `请选择符合类型的文件（${this.accept}）`;
            this.error = msg;
            Pe.emit(this, 'pe-error', {
                name: this.name,
                file,
                reason: 'type',
                message: msg,
            });
            return;
        }

        // 校验大小
        if (this.maxSize > 0 && file.size > this.maxSize * 1024 * 1024) {
            const msg = `图片大小不能超过 ${this.maxSize}MB`;
            this.error = msg;
            Pe.emit(this, 'pe-error', {
                name: this.name,
                file,
                reason: 'size',
                message: msg,
            });
            return;
        }

        // 本地预览：DataURL 只写入 _preview 驱动 <img>。
        // 若对接后端上传，删除下面 value 赋值行，改在 _uploadFile 中把后端 URL 赋给 value。
        const reader = new FileReader();
        reader.onload = (e) => {
            this._preview = e.target.result;
            //this.value = e.target.result; // 无后端时保持旧行为；对接后端后此行移除
            this.error = '';
            Pe.emit(this, 'pe-change', {
                name: this.name,
                value: this.value,
                file,
            });
        };
        reader.onerror = () => {
            const msg = '图片读取失败，请重试';
            this.error = msg;
            Pe.emit(this, 'pe-error', {
                name: this.name,
                file,
                reason: 'read',
                message: msg,
            });
        };
        reader.readAsDataURL(file);

        // 如需对接后端上传接口，可替换为：
        this._uploadFile(file);
    }

    //后端上传示例（按需启用）：成功后只把 URL 赋给 value，DataURL 仅作即时预览
    _uploadFile(file) {
        const reader = new FileReader();
        reader.onload = (e) => { this._preview = e.target.result; };
        reader.readAsDataURL(file);

        const formData = new FormData();
        formData.append('file', file);
        if (this.scope && this.scope !== 'public') {
            formData.append('scope', this.scope);
        }
        const csrf = getCsrfToken();
        const headers = csrf ? {'X-CSRF-Token': csrf} : {};
        fetch('./index.php/attach/app/upload', { method: 'POST', body: formData, headers })
            .then(res => res.json())
            .then(data => {
                if (data.code === 200) {
                    if (this.scope === 'private') {
                        // 私有附件：value 提交物理路径（服务端读盘依赖），预览用鉴权 URL
                        this.value = data.data.path;
                        this.preview = data.data.url;
                        this._key = data.data.key || '';
                    } else {
                        this.value = data.data.path;            // 表单提交 URL，不是 base64
                        this._key = data.data.key || '';
                    }
                    this._preview = this.preview || this.value;
                    this.error = '';
                    Pe.emit(this, 'pe-change', { name: this.name, value: this.value, key: this._key, file });
                } else {
                    this.error = data.message || '上传失败';
                    Pe.emit(this, 'pe-error', { name: this.name, file, reason: 'upload', message: data.message });
                }
            })
            .catch(() => {
                this.error = '上传失败，请重试';
                Pe.emit(this, 'pe-error', { name: this.name, file, reason: 'upload', message: '上传失败' });
            });
    }

    handleDelete(e) {
        e.stopPropagation();
        const removed = this.value;
        const removedKey = this._key || '';
        this.value = '';
        this.preview = '';
        this._key = '';
        this._preview = '';
        this.error = '';
        Pe.emit(this, 'pe-remove', {name: this.name, value: removed, key: removedKey});
        Pe.emit(this, 'pe-change', {name: this.name, value: '', key: '', file: null});
    }

    renderLabel() {
        if (!this.label) return null;

        return html`
            <label
                    class="pe-thumb-label ${this.required ? 'is-required' : ''}"
                    for=${this._thumbId}
            >
                ${this.label}
            </label>
        `;
    }

    renderMessage(showError) {
        const msg = showError ? this.error : this.help;
        if (!msg) return null;

        return html`
            <div
                    class="pe-thumb-msg ${showError ? 'is-error' : ''}"
                    role=${showError ? 'alert' : 'note'}
                    aria-live=${showError ? 'polite' : 'off'}
            >
                ${msg}
            </div>
        `;
    }

    render() {
        const hasImage = !!this._preview;
        // 仅当已交互且存在 error 时才展示错误态
        const showError = !!this.error && this._touched;

        return html`
            ${this.renderLabel()}

            <div class="pe-thumb-field">
                <!-- 定位锚点：尺寸与 wrapper 一致，删除按钮相对它定位 -->
                <div class="pe-thumb-anchor">
                    <!-- wrapper：真正可点击/可聚焦的"上传按钮"，语义为 button -->
                    <div
                            class="pe-thumb-wrapper${hasImage ? ' has-image' : ''}${showError ? ' has-error' : ''}"
                            role="button"
                            tabindex=${this.disabled ? -1 : 0}
                            aria-label=${this.label || this.placeholder}
                            aria-disabled=${this.disabled ? 'true' : 'false'}
                            aria-invalid=${showError ? 'true' : 'false'}
                            @click=${this.handleClick}
                            @keydown=${this.handleKeydown}
                            @blur=${this.handleBlur}
                    >
                        <div class="pe-thumb-placeholder">
                            <svg viewBox="0 0 24 24" aria-hidden="true">
                                <path d="M21 19V5c0-1.1-.9-2-2-2H5c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h14c1.1 0 2-.9 2-2zM8.5 13.5l2.5 3.01L14.5 12l4.5 6H5l3.5-4.5z"/>
                            </svg>
                            <span>${this.placeholder}</span>
                        </div>

                        <!-- 始终渲染 img，靠父级 has-image 控制显隐，避免重建闪烁 -->
                        <img
                                class="pe-thumb-preview"
                                src=${this._preview || ''}
                                alt=${this.label ? `${this.label}预览` : '已上传图片'}
                        />
                    </div>

                    <!-- 删除按钮：相对 .pe-thumb-anchor 定位，永远贴 wrapper 右上角 -->
                    ${hasImage ? html`
                        <button
                                class="pe-thumb-delete"
                                type="button"
                                tabindex=${this.disabled ? -1 : 0}
                                @click=${this.handleDelete}
                                title="删除图片"
                                aria-label="删除图片"
                        >&times;</button>
                    ` : ''}
                </div>

                <input
                        type="file"
                        id=${this._thumbId}
                        .accept=${this.accept}
                        ?disabled=${this.disabled}
                        @change=${this.handleFileChange}
                />

                ${this.renderMessage(showError)}
            </div>
        `;
    }
}

Pe.define('pe-thumb', PeThumb);