// components/base/pe-camera.js
import { html, css } from 'lit';
import peRequest from "../core/pe-request.js";
class PeCamera extends Pe.LitElement {
    static properties = {
        open: { type: Boolean, reflect: true },
        title: { type: String },
        width: { type: String },
        // 验证接口
        verifyUrl: { type: String, attribute: 'verify-url' },
        // 上传字段名
        fieldName: { type: String, attribute: 'field-name' },
        // 额外表单字段（对象）
        extraData: { type: Object, attribute: false },
        // 拍照分辨率约束
        videoWidth: { type: Number, attribute: 'video-width' },
        videoHeight: { type: Number, attribute: 'video-height' },
        // 是否允许失败后重试拍照
        allowRetry: { type: Boolean, attribute: 'allow-retry' },
    };

    static styles = css`
        :host { display: contents; }

        dialog {
            position: fixed;
            border: none;
            border-radius: var(--pe-border-radius, 6px);
            background: var(--pe-bg-color, #fff);
            color: var(--pe-text-color, #1f2937);
            box-shadow: var(--pe-shadow-lg, 0 4px 12px rgba(0, 0, 0, 0.15));
            padding: 0;
            max-width: calc(100vw - 32px);
            max-height: calc(100vh - 64px);
            overflow: hidden;
            display: flex;
            flex-direction: column;
        }
        dialog:not([open]) { display: none; }
        dialog::backdrop { background: rgba(0, 0, 0, 0.65); }

        .pe-modal-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 16px 24px;
            border-bottom: 1px solid var(--pe-border-color, #e5e7eb);
            flex-shrink: 0;
        }
        .pe-modal-title { font-size: 16px; font-weight: 600; }

        .pe-camera-body {
            padding: 16px 24px 8px;
            display: flex;
            flex-direction: column;
            gap: 12px;
            align-items: center;
            overflow-y: auto;
        }

        .pe-camera-stage {
            position: relative;
            width: 100%;
            background: #000;
            border-radius: 6px;
            overflow: hidden;
            aspect-ratio: 4 / 3;
            display: flex;
            align-items: center;
            justify-content: center;
        }
        .pe-camera-stage video,
        .pe-camera-stage canvas {
            width: 100%;
            height: 100%;
            object-fit: cover;
            display: block;
        }
        .pe-camera-stage .placeholder {
            color: #9ca3af;
            font-size: 14px;
            text-align: center;
            padding: 20px;
        }
        .pe-camera-stage.countdown::after {
            content: attr(data-count);
            position: absolute;
            inset: 0;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 96px;
            font-weight: 700;
            color: #fff;
            text-shadow: 0 2px 12px rgba(0,0,0,.6);
            background: rgba(0,0,0,.25);
        }

        .pe-camera-tip {
            font-size: 13px;
            color: var(--pe-text-color-secondary, #6b7280);
            min-height: 18px;
            text-align: center;
        }
        .pe-camera-tip.error { color: var(--pe-color-danger, #ef4444); }

        .pe-camera-actions {
            display: flex;
            gap: 10px;
            align-items: center;
        }

        .pe-camera-footer {
            padding: 12px 24px 20px;
            display: flex;
            justify-content: center;
            gap: 10px;
            flex-shrink: 0;
        }
    `;

    constructor() {
        super();
        this.open = false;
        this.title = '拍照验证';
        this.width = '640px';
        this.verifyUrl = '';
        this.fieldName = 'face';
        this.extraData = {};
        this.videoWidth = 480;
        this.videoHeight = 360;
        this.allowRetry = true;

        // 内部状态（非响应式）
        this._stream = null;
        this._photoBlob = null;
        this._photoDataUrl = '';
        this._busy = false;
        this._verified = false;
        this._error = '';
        this._isFirstRender = true;
        this._countdownTimer = null;
    }

    connectedCallback() {
        super.connectedCallback();
        // 页面关闭时释放摄像头
        this._onBeforeUnload = () => this._stopStream();
        window.addEventListener('beforeunload', this._onBeforeUnload);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        window.removeEventListener('beforeunload', this._onBeforeUnload);
        this._stopStream();
        clearInterval(this._countdownTimer);
    }

    updated(changed) {
        if (!changed.has('open')) return;
        const dialog = this.shadowRoot.querySelector('dialog');
        if (!dialog) return;

        if (this._isFirstRender && !this.open) {
            this._isFirstRender = false;
            return;
        }
        this._isFirstRender = false;

        if (this.open) {
            dialog.showModal();
            this._verified = false;
            this._error = '';
            this._photoBlob = null;
            this._photoDataUrl = '';
            // 打开后启动摄像头
            this._startCamera();
            Pe.emit(this, 'pe-open');
        } else {
            if (dialog.open) dialog.close();
            this._stopStream();
        }
    }

    // ==================== 摄像头控制 ====================

    async _startCamera() {
        this._error = '';
        this.requestUpdate();
        try {
            if (!navigator.mediaDevices?.getUserMedia) {
                throw new Error('当前浏览器不支持摄像头（需 HTTPS 或 localhost）');
            }
            this._stream = await navigator.mediaDevices.getUserMedia({
                video: {
                    width: { ideal: this.videoWidth },
                    height: { ideal: this.videoHeight },
                    facingMode: 'user',
                },
                audio: false,
            });

            await this.updateComplete;
            const video = this.shadowRoot.querySelector('video');
            if (video) {
                video.srcObject = this._stream;
                await video.play().catch(() => {});
            }
        } catch (err) {
            this._error = this._friendlyError(err);
            this.requestUpdate();
        }
    }

    _stopStream() {
        if (this._stream) {
            this._stream.getTracks().forEach(t => t.stop());
            this._stream = null;
        }
        const video = this.shadowRoot.querySelector('video');
        if (video) video.srcObject = null;
    }

    _friendlyError(err) {
        const name = err?.name || '';
        if (name === 'NotAllowedError') return '摄像头权限被拒绝，请在浏览器设置中允许后重试';
        if (name === 'NotFoundError') return '未检测到摄像头设备';
        if (name === 'NotReadableError') return '摄像头被其他程序占用';
        return err?.message || '摄像头启动失败';
    }

    // ==================== 拍照 ====================

    async handleCapture() {
        if (this._busy || !this._stream) return;
        const video = this.shadowRoot.querySelector('video');
        if (!video || !video.videoWidth) {
            this._error = '视频尚未就绪，请稍候';
            this.requestUpdate();
            return;
        }

        // 3 秒倒计时
        this._busy = true;
        const stage = this.shadowRoot.querySelector('.pe-camera-stage');
        let count = 3;
        stage.classList.add('countdown');
        stage.dataset.count = String(count);
        this.requestUpdate();

        await new Promise((resolve) => {
            this._countdownTimer = setInterval(() => {
                count -= 1;
                if (count <= 0) {
                    clearInterval(this._countdownTimer);
                    stage.classList.remove('countdown');
                    stage.removeAttribute('data-count');
                    resolve();
                } else {
                    stage.dataset.count = String(count);
                }
            }, 1000);
        });

        // 绘制到 canvas
        const canvas = this.shadowRoot.querySelector('canvas');
        const w = video.videoWidth;
        const h = video.videoHeight;
        canvas.width = w;
        canvas.height = h;
        canvas.getContext('2d').drawImage(video, 0, 0, w, h);

        // 镜像（前置摄像头更自然）
        // 如需镜像，取消下面注释
        // canvas.getContext('2d').translate(w, 0);
        // canvas.getContext('2d').scale(-1, 1);
        // canvas.getContext('2d').drawImage(video, 0, 0, w, h);

        this._photoDataUrl = canvas.toDataURL('image/jpeg', 0.9);

        // 转 Blob（用于事件回传）
        this._photoBlob = await new Promise((resolve) => {
            canvas.toBlob((blob) => resolve(blob), 'image/jpeg', 0.9);
        });

        this._busy = false;
        this.requestUpdate();

        // 自动提交验证
        await this._verify();
    }

    // ==================== 上传验证 ====================

    /**
     * 将 DataURL 转为纯 base64 字符串（去掉 data:image/jpeg;base64, 前缀）
     */
    _dataUrlToBase64(dataUrl) {
        const idx = dataUrl.indexOf(',');
        return idx >= 0 ? dataUrl.slice(idx + 1) : dataUrl;
    }

    async _verify() {
        if (!this._photoDataUrl) return;
        if (!this.verifyUrl) {
            this._error = '未配置验证接口 verify-url';
            this.requestUpdate();
            return;
        }

        this._busy = true;
        this._error = '';
        this.requestUpdate();

        try {
            // 组装 JSON body：图片以 base64 提交，键名为 fieldName（默认 face）
            const base64 = this._dataUrlToBase64(this._photoDataUrl);
            const payload = {
                [this.fieldName]: base64,
            };

            // 额外字段合并
            Object.entries(this.extraData || {}).forEach(([k, v]) => {
                if (v !== undefined && v !== null) payload[k] = v;
            });
            // 使用 peRequest 发送 JSON（默认会设置 Content-Type: application/json）
            // silent: true 避免重复弹错误，由组件自行展示
            const resp = await peRequest.post(this.verifyUrl, payload, {
                silent: true,
                raw: true, // 拿到完整响应体，便于按业务 code 判断
            });

            // 约定返回格式：{ code: 200, message: '', data: {} }
            const code = resp?.code ?? 200;
            if (code !== 200) {
                throw new Error(resp?.message || '验证未通过');
            }

            // 验证通过
            this._verified = true;
            this._busy = false;
            this.requestUpdate();

            Pe.emit(this, 'pe-camera-success', {
                data: resp?.data ?? {},
                blob: this._photoBlob,
                dataUrl: this._photoDataUrl,
                base64,
                extraData: this.extraData,
            });

            // 稍作停留展示"验证通过"，然后关闭
            setTimeout(() => this.close(true), 600);
        } catch (err) {
            this._busy = false;
            this._error = err?.message || '验证失败，请重试';
            this.requestUpdate();

            if (!this.allowRetry) {
                // 不允许重试则直接失败关闭
                Pe.emit(this, 'pe-camera-fail', { error: this._error });
                this.close(false);
            } else {
                // 允许重试：重置照片，摄像头继续
                this._photoBlob = null;
                this._photoDataUrl = '';
                this.requestUpdate();
            }
        }
    }

    // ==================== 关闭控制 ====================

    /**
     * 只有验证通过才允许关闭。
     * @param {boolean} force 内部验证通过时传 true
     */
    close(force = false) {
        if (!force && !this._verified) {
            // 非验证通过的关闭请求一律忽略
            return;
        }
        if (!this.open) return;
        this.open = false;
        this._verified = false;
        Pe.emit(this, 'pe-close');
        // 通知父组件清理（如果父组件监听了 pe-camera-close）
        Pe.emit(this, 'pe-camera-close', { success: force });
    }

    /**
     * 阻止 ESC 关闭
     */
    handleCancel(e) {
        e.preventDefault();
        // 不关闭，验证通过前不可关闭
    }

    /**
     * 阻止点击遮罩关闭
     */
    handleDialogClick(e) {
        // 不做任何事，保持不可关闭
        e.stopPropagation();
    }

    // ==================== 渲染 ====================

    render() {
        return html`
            <dialog
                    style="width: ${this.width}"
                    @click=${this.handleDialogClick}
                    @cancel=${this.handleCancel}
            >
                <div class="pe-modal-header">
                    <div class="pe-modal-title">${this.title}</div>
                    <!-- 不提供关闭按钮 -->
                </div>

                <div class="pe-camera-body">
                    <div class="pe-camera-stage">
                        ${this._error
            ? html`<div class="placeholder">${this._error}</div>`
            : html`<video autoplay playsinline muted></video>`}
                        <canvas style="display:none"></canvas>
                    </div>

                    ${this._error
            ? html`<div class="pe-camera-tip error">${this._error}</div>`
            : html`<div class="pe-camera-tip">
                            ${this._busy
                ? (this._photoBlob ? '正在验证……' : '请正对摄像头')
                : (this._photoBlob ? '照片已捕获' : '请正对摄像头，点击下方按钮拍照')}
                        </div>`}
                </div>

                <div class="pe-camera-footer">
                    ${this._busy
            ? html`<pe-button type="primary" loading>处理中……</pe-button>`
            : this._error
                ? html`<pe-button type="primary" @pe-click=${() => this._startCamera()}>重试摄像头</pe-button>`
                : html`<pe-button type="primary" @pe-click=${this.handleCapture}>拍照验证</pe-button>`}
                </div>
            </dialog>
        `;
    }
}

Pe.define('pe-camera', PeCamera);