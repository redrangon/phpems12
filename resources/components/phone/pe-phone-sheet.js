// components/phone/pe-phone-sheet.js
// 手机端底部弹层：替代桌面 pe-modal / pe-drawer / pe-popup 的手机形态。
// 支持标题、内容插槽、底部按钮插槽、遮罩关闭和打开时锁定页面滚动。

import {html, css} from 'lit';

class PePhoneSheet extends Pe.LitElement {
    static properties = {
        open: {type: Boolean, reflect: true},
        title: {type: String},
        height: {type: String}, // 例如 'auto'、'60vh'、'420px'
        maskClosable: {type: Boolean, attribute: 'mask-closable'},
        showClose: {type: Boolean, attribute: 'show-close'},
        _hasFooter: {state: true},
    };

    static styles = css`
        :host {
            display: contents;
            font-family: var(--pe-font-family, sans-serif);
        }

        .pe-phone-sheet-layer {
            position: fixed;
            inset: 0;
            z-index: 1200;
            display: flex;
            align-items: flex-end;
            justify-content: center;
            background: rgba(15, 23, 42, 0.48);
            opacity: 0;
            visibility: hidden;
            transition: opacity 0.2s ease, visibility 0.2s ease;
        }

        .pe-phone-sheet-layer.open {
            opacity: 1;
            visibility: visible;
        }

        .pe-phone-sheet-panel {
            width: 100%;
            max-width: var(--pe-phone-sheet-max-width, 480px);
            max-height: 86vh;
            display: flex;
            flex-direction: column;
            background: var(--pe-phone-sheet-bg, #ffffff);
            color: var(--pe-phone-sheet-color, #1f2937);
            border-radius: 18px 18px 0 0;
            box-shadow: 0 -12px 36px rgba(15, 23, 42, 0.18);
            overflow: hidden;
            transform: translateY(16px);
            transition: transform 0.24s cubic-bezier(0.22, 0.61, 0.36, 1);
        }

        .pe-phone-sheet-layer.open .pe-phone-sheet-panel {
            transform: translateY(0);
        }

        .pe-phone-sheet-header {
            position: relative;
            display: flex;
            align-items: center;
            justify-content: center;
            min-height: 50px;
            padding: 8px 48px;
            box-sizing: border-box;
            flex-shrink: 0;
        }

        .pe-phone-sheet-title {
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
            font-size: 16px;
            font-weight: 600;
            text-align: center;
        }

        .pe-phone-sheet-close {
            position: absolute;
            top: 6px;
            right: 8px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 38px;
            height: 38px;
            padding: 0;
            border: 0;
            border-radius: 10px;
            background: transparent;
            color: var(--pe-phone-sheet-close-color, #8a94a6);
            cursor: pointer;
            -webkit-tap-highlight-color: transparent;
        }

        .pe-phone-sheet-close:hover {
            background: var(--pe-phone-sheet-hover-bg, #f5f7fa);
            color: var(--pe-phone-sheet-color, #1f2937);
        }

        .pe-phone-sheet-body {
            flex: 1;
            min-height: 0;
            padding: 4px 16px 18px;
            overflow-y: auto;
            overscroll-behavior: contain;
            -webkit-overflow-scrolling: touch;
            box-sizing: border-box;
        }

        .pe-phone-sheet-footer {
            display: flex;
            align-items: center;
            justify-content: flex-end;
            gap: 8px;
            padding: 10px 16px calc(10px + env(safe-area-inset-bottom, 0px));
            border-top: 1px solid var(--pe-phone-sheet-border, #eef0f3);
            flex-shrink: 0;
        }

        .pe-phone-sheet-footer[hidden] {
            display: none;
        }

        ::slotted([slot="header"]),
        ::slotted([slot="footer"]) {
            display: block;
            width: 100%;
        }
    `;

    constructor() {
        super();
        this.open = false;
        this.title = '';
        this.height = 'auto';
        this.maskClosable = true;
        this.showClose = true;
        this._hasFooter = false;
        this._previousOverflow = '';
        this._firstRender = true;
    }

    connectedCallback() {
        super.connectedCallback();
        this._syncBodyLock();
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this._unlockBody();
    }

    updated(changed) {
        if (changed.has('open')) {
            this._syncBodyLock();
            if (this._firstRender) {
                this._firstRender = false;
                if (this.open) Pe.emit(this, 'pe-open');
                return;
            }
            if (this.open) {
                Pe.emit(this, 'pe-open');
            } else {
                Pe.emit(this, 'pe-close');
            }
        }
    }

    _syncBodyLock() {
        if (this.open) {
            if (!this._previousOverflow) {
                this._previousOverflow = document.body.style.overflow || ' ';
            }
            document.body.style.overflow = 'hidden';
        } else {
            this._unlockBody();
        }
    }

    _unlockBody() {
        if (this._previousOverflow) {
            document.body.style.overflow = this._previousOverflow === ' ' ? '' : this._previousOverflow;
            this._previousOverflow = '';
        }
    }

    close() {
        if (!this.open) return;
        this.open = false;
    }

    _handleMaskClick() {
        if (this.maskClosable) this.close();
    }

    _handleFooterSlotChange(event) {
        const slot = event.target;
        this._hasFooter = slot.assignedNodes({flatten: true}).length > 0;
    }

    render() {
        const panelStyle = this.height && this.height !== 'auto'
            ? `max-height:${this.height};`
            : '';

        return html`
            <div
                class="pe-phone-sheet-layer ${this.open ? 'open' : ''}"
                role="dialog"
                aria-modal="true"
                aria-hidden="${this.open ? 'false' : 'true'}"
                @click=${this._handleMaskClick}
            >
                <div
                    class="pe-phone-sheet-panel"
                    style="${panelStyle}"
                    @click=${(event) => event.stopPropagation()}
                >
                    <div class="pe-phone-sheet-header">
                        <slot name="header">
                            <span class="pe-phone-sheet-title">${this.title}</span>
                        </slot>
                        ${this.showClose ? html`
                            <button
                                class="pe-phone-sheet-close"
                                type="button"
                                aria-label="关闭"
                                @click=${this.close}
                            >
                                <pe-icon name="close" size="20"></pe-icon>
                            </button>
                        ` : ''}
                    </div>

                    <div class="pe-phone-sheet-body">
                        <slot></slot>
                    </div>

                    <div class="pe-phone-sheet-footer" ?hidden=${!this._hasFooter}>
                        <slot name="footer" @slotchange=${this._handleFooterSlotChange}></slot>
                    </div>
                </div>
            </div>
        `;
    }
}

Pe.define('pe-phone-sheet', PePhoneSheet);
