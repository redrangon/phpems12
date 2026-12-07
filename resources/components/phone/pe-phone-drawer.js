// components/phone/pe-phone-drawer.js
// 手机端侧边抽屉：右侧滑出，支持遮罩关闭、打开时锁定页面滚动。

import {html, css} from 'lit';

class PePhoneDrawer extends Pe.LitElement {
    static properties = {
        open: {type: Boolean, reflect: true},
        title: {type: String},
        width: {type: String},
        maskClosable: {type: Boolean, attribute: 'mask-closable'},
        showClose: {type: Boolean, attribute: 'show-close'},
    };

    static styles = css`
        :host {
            display: contents;
            font-family: var(--pe-font-family, sans-serif);
        }

        .pe-phone-drawer-layer {
            position: fixed;
            inset: 0;
            z-index: 1200;
            background: rgba(15, 23, 42, 0.48);
            opacity: 0;
            visibility: hidden;
            transition: opacity 0.2s ease, visibility 0.2s ease;
        }

        .pe-phone-drawer-layer.open {
            opacity: 1;
            visibility: visible;
        }

        .pe-phone-drawer-panel {
            position: absolute;
            top: 0;
            right: 0;
            bottom: 0;
            display: flex;
            flex-direction: column;
            width: var(--pe-phone-drawer-width, min(82vw, 340px));
            max-width: 100vw;
            background: var(--pe-phone-drawer-bg, #fff);
            color: var(--pe-phone-drawer-color, #1f2937);
            border-radius: 8px 0 0 8px;
            box-shadow: -12px 0 36px rgba(15, 23, 42, 0.18);
            overflow: hidden;
            transform: translateX(100%);
            transition: transform 0.24s cubic-bezier(0.22, 0.61, 0.36, 1);
            box-sizing: border-box;
        }

        .pe-phone-drawer-layer.open .pe-phone-drawer-panel {
            transform: translateX(0);
        }

        .pe-phone-drawer-header {
            display: flex;
            align-items: center;
            gap: 8px;
            flex-shrink: 0;
            min-height: 56px;
            padding: calc(8px + env(safe-area-inset-top, 0px)) 10px 8px 18px;
            border-bottom: 1px solid var(--pe-phone-drawer-border, #eef0f3);
            box-sizing: border-box;
        }

        .pe-phone-drawer-title {
            flex: 1;
            min-width: 0;
            overflow: hidden;
            color: var(--pe-phone-drawer-title-color, #064e3b);
            font-size: 17px;
            font-weight: 600;
            line-height: 1.4;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .pe-phone-drawer-close {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            flex: 0 0 auto;
            width: 38px;
            height: 38px;
            padding: 0;
            border: 0;
            border-radius: 10px;
            background: transparent;
            color: var(--pe-phone-drawer-close-color, #8a94a6);
            cursor: pointer;
            -webkit-tap-highlight-color: transparent;
        }

        .pe-phone-drawer-close:hover {
            background: var(--pe-phone-drawer-hover-bg, #f5f7fa);
            color: var(--pe-phone-drawer-color, #1f2937);
        }

        .pe-phone-drawer-body {
            flex: 1;
            min-height: 0;
            padding: 10px 12px calc(18px + env(safe-area-inset-bottom, 0px));
            overflow-y: auto;
            overscroll-behavior: contain;
            -webkit-overflow-scrolling: touch;
            box-sizing: border-box;
        }
    `;

    constructor() {
        super();
        this.open = false;
        this.title = '';
        this.width = 'min(82vw, 340px)';
        this.maskClosable = true;
        this.showClose = true;
        this._previousOverflow = '';
        this._firstRender = true;
        this._onKeydown = this._onKeydown.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        document.addEventListener('keydown', this._onKeydown);
        this._syncBodyLock();
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('keydown', this._onKeydown);
        this._unlockBody();
    }

    _onKeydown(event) {
        if (this.open && event.key === 'Escape') {
            this.close();
        }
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

    render() {
        const panelStyle = this.width
            ? `--pe-phone-drawer-width:${this.width}`
            : '';

        return html`
            <div
                class="pe-phone-drawer-layer ${this.open ? 'open' : ''}"
                role="dialog"
                aria-modal="true"
                aria-hidden="${this.open ? 'false' : 'true'}"
                @click=${this._handleMaskClick}
            >
                <aside
                    class="pe-phone-drawer-panel"
                    style="${panelStyle}"
                    @click=${(event) => event.stopPropagation()}
                >
                    <header class="pe-phone-drawer-header">
                        <span class="pe-phone-drawer-title">${this.title}</span>
                        ${this.showClose ? html`
                            <button
                                class="pe-phone-drawer-close"
                                type="button"
                                aria-label="关闭"
                                @click=${this.close}
                            >
                                <pe-icon name="close" size="20"></pe-icon>
                            </button>
                        ` : ''}
                    </header>
                    <div class="pe-phone-drawer-body">
                        <slot></slot>
                    </div>
                </aside>
            </div>
        `;
    }
}

Pe.define('pe-phone-drawer', PePhoneDrawer);
