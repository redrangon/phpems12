// components/base/pe-modal.js

import {html, css} from 'lit';

class PeModal extends Pe.LitElement {
    static properties = {
        open: {type: Boolean, reflect: true},
        title: {type: String},
        width: {type: String},
        draggable: {type: Boolean},
        maskClosable: {type: Boolean},
    };

    static styles = css`
        :host {
            display: contents;
        }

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

        dialog:not([open]) {
            display: none;
        }

        dialog::backdrop {
            background: rgba(0, 0, 0, 0.45);
        }

        .pe-modal-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: var(--pe-spacing-lg, 16px) var(--pe-spacing-xl, 24px);
            border-bottom: 1px solid var(--pe-border-color, #e5e7eb);
            flex-shrink: 0;
        }

        .pe-modal-header.draggable {
            cursor: move;
            user-select: none;
        }

        .pe-modal-title {
            font-size: var(--pe-font-size-lg, 16px);
            font-weight: 600;
        }

        .pe-modal-close {
            border: none;
            background: transparent;
            font-size: 20px;
            color: var(--pe-text-secondary, #6b7280);
            cursor: pointer;
            padding: 0 4px;
            line-height: 1;
        }

        .pe-modal-close:hover {
            color: var(--pe-text-color, #1f2937);
        }

        .pe-modal-body {
            padding: var(--pe-spacing-xl, 24px);
            overflow-y: auto;
            flex: 1;
        }

        .pe-modal-footer {
            padding: var(--pe-spacing-lg, 16px) var(--pe-spacing-xl, 24px);
            border-top: 1px solid var(--pe-border-color, #e5e7eb);
            display: flex;
            justify-content: flex-end;
            gap: var(--pe-spacing-sm, 8px);
            flex-shrink: 0;
        }
    `;

    constructor() {
        super();
        this.open = false;
        this.title = '';
        this.width = '480px';
        this.draggable = true;
        this.maskClosable = true;

        // 标记是否为首次渲染
        this._isFirstRender = true;

        // 拖拽内部状态（非响应式）
        this._isDragging = false;
        this._dragStartX = 0;
        this._dragStartY = 0;
        this._dialogStartX = 0;
        this._dialogStartY = 0;
    }

    connectedCallback() {
        super.connectedCallback();
        this._onMouseMove = this._onMouseMove.bind(this);
        this._onMouseUp = this._onMouseUp.bind(this);
        document.addEventListener('mousemove', this._onMouseMove);
        document.addEventListener('mouseup', this._onMouseUp);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('mousemove', this._onMouseMove);
        document.removeEventListener('mouseup', this._onMouseUp);

        // 清理拖拽状态
        if (this._isDragging) {
            this._isDragging = false;
            document.body.style.userSelect = '';
        }
    }

    updated(changed) {
        // 只处理 open 属性的变化
        if (changed.has('open')) {
            const dialog = this.shadowRoot.querySelector('dialog');
            if (!dialog) return;

            // 如果是首次渲染且 open 为 false，跳过处理
            if (this._isFirstRender && !this.open) {
                this._isFirstRender = false;
                return;
            }

            // 标记首次渲染已完成
            this._isFirstRender = false;

            if (this.open) {
                // 打开弹窗
                dialog.showModal();
                this._resetPosition(dialog);
                Pe.emit(this, 'pe-open');
            } else {
                // 关闭弹窗 - 只在 dialog 确实打开时才调用 close
                if (dialog.open) {
                    dialog.close();
                }
            }
        }
    }

    /**
     * 重置 dialog 位置到居中
     */
    _resetPosition(dialog) {
        dialog.style.left = '';
        dialog.style.top = '';
        dialog.style.transform = '';
        dialog.style.margin = '';
    }

    /**
     * 打开弹窗
     */
    openModal() {
        this.open = true;
    }

    /**
     * 关闭弹窗
     */
    close() {
        if (!this.open) return;
        this.open = false;
        Pe.emit(this, 'pe-close');
    }

    /**
     * 确认按钮
     */
    handleConfirm() {
        Pe.emit(this, 'pe-confirm');
    }

    /**
     * dialog 原生 cancel 事件（ESC 关闭）
     */
    handleCancel(e) {
        e.preventDefault();
        this.close();
    }

    /**
     * 点击 dialog 自身（非 ::backdrop）
     */
    handleDialogClick(e) {
        // 只在点击 dialog 本身（非内部子元素）时触发
        if (e.target === e.currentTarget && this.maskClosable) {
            this.close();
        }
    }

    // ==================== 拖拽逻辑 ====================

    handleHeaderMouseDown(e) {
        if (!this.draggable) return;

        // 如果点击的是关闭按钮等交互元素，不触发拖拽
        if (e.target.closest('button')) return;

        e.preventDefault();

        const dialog = this.shadowRoot.querySelector('dialog');
        if (!dialog || !dialog.open) return;

        const rect = dialog.getBoundingClientRect();

        this._isDragging = true;
        this._dragStartX = e.clientX;
        this._dragStartY = e.clientY;
        this._dialogStartX = rect.left;
        this._dialogStartY = rect.top;

        // 切换到绝对定位，脱离 dialog 默认居中
        dialog.style.left = `${rect.left}px`;
        dialog.style.top = `${rect.top}px`;
        dialog.style.transform = 'none';
        dialog.style.margin = '0';

        document.body.style.userSelect = 'none';
    }

    _onMouseMove(e) {
        if (!this._isDragging) return;

        const dialog = this.shadowRoot.querySelector('dialog');
        if (!dialog || !dialog.open) {
            this._isDragging = false;
            document.body.style.userSelect = '';
            return;
        }

        const deltaX = e.clientX - this._dragStartX;
        const deltaY = e.clientY - this._dragStartY;

        let newLeft = this._dialogStartX + deltaX;
        let newTop = this._dialogStartY + deltaY;

        // 边界约束：不让弹窗完全拖出视口
        const minLeft = -(dialog.offsetWidth - 60);
        const maxLeft = window.innerWidth - 60;
        const minTop = 0;
        const maxTop = window.innerHeight - 60;

        newLeft = Math.max(minLeft, Math.min(newLeft, maxLeft));
        newTop = Math.max(minTop, Math.min(newTop, maxTop));

        dialog.style.left = `${newLeft}px`;
        dialog.style.top = `${newTop}px`;
    }

    _onMouseUp() {
        if (!this._isDragging) return;

        this._isDragging = false;
        document.body.style.userSelect = '';
    }

    // ==================== 渲染 ====================

    render() {
        const headerClass = this.draggable
            ? 'pe-modal-header draggable'
            : 'pe-modal-header';

        return html`
            <dialog
                    style="width: ${this.width}"
                    @click=${this.handleDialogClick}
                    @cancel=${this.handleCancel}
            >
                <div
                        class=${headerClass}
                        @mousedown=${this.handleHeaderMouseDown}
                >
                    <div class="pe-modal-title">${this.title}</div>
                    <button
                            class="pe-modal-close"
                            type="button"
                            @click=${this.close}
                    >
                        ×
                    </button>
                </div>

                <div class="pe-modal-body">
                    <slot></slot>
                </div>

                <div class="pe-modal-footer">
                    <slot name="footer">
                        <pe-button @pe-click=${this.close}>取消</pe-button>
                        <pe-button type="primary" @pe-click=${this.handleConfirm}>
                            确定
                        </pe-button>
                    </slot>
                </div>
            </dialog>
        `;
    }
}

Pe.define('pe-modal', PeModal);