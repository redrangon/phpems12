// components/base/pe-drawer.js

import {html, css} from 'lit';

class PeDrawer extends Pe.LitElement {
    static properties = {
        open: {type: Boolean, reflect: true},
        title: {type: String},
        placement: {type: String},
        width: {type: String},
        height: {type: String},
        maskClosable: {type: Boolean},
        zIndex: {type: Number, attribute: 'z-index', reflect: true},
    };

    static styles = css`
        :host {
            display: contents;
        }

        .pe-drawer-mask {
            position: fixed;
            inset: 0;
            z-index: 1000;
            background: rgba(0, 0, 0, 0.45);
            opacity: 0;
            visibility: hidden;
            transition: opacity 0.3s, visibility 0.3s;
        }

        .pe-drawer-mask.open {
            opacity: 1;
            visibility: visible;
        }

        .pe-drawer-container {
            position: fixed;
            z-index: 1001;
            background: var(--pe-bg-color, #fff);
            box-shadow: var(--pe-shadow-lg, 0 4px 12px rgba(0, 0, 0, 0.15));
            display: flex;
            flex-direction: column;
            transition: transform 0.3s ease;
        }

        .pe-drawer-container.left {
            top: 0;
            left: 0;
            bottom: 0;
            width: var(--pe-drawer-width, 320px);
            transform: translateX(-100%);
        }

        .pe-drawer-container.right {
            top: 0;
            right: 0;
            bottom: 0;
            width: var(--pe-drawer-width, 320px);
            transform: translateX(100%);
        }

        .pe-drawer-container.top {
            top: 0;
            left: 0;
            right: 0;
            height: var(--pe-drawer-height, 260px);
            transform: translateY(-100%);
        }

        .pe-drawer-container.bottom {
            bottom: 0;
            left: 0;
            right: 0;
            height: var(--pe-drawer-height, 260px);
            transform: translateY(100%);
        }

        .pe-drawer-container.open {
            transform: translate(0, 0);
        }

        .pe-drawer-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: var(--pe-spacing-lg, 16px) var(--pe-spacing-xl, 24px);
            border-bottom: 1px solid var(--pe-border-color, #e5e7eb);
            flex-shrink: 0;
        }

        .pe-drawer-title {
            font-size: var(--pe-font-size-lg, 16px);
            font-weight: 600;
        }

        .pe-drawer-close {
            border: none;
            background: transparent;
            font-size: 20px;
            color: var(--pe-text-secondary, #6b7280);
            cursor: pointer;
            padding: 0 4px;
            line-height: 1;
        }

        .pe-drawer-close:hover {
            color: var(--pe-text-color, #1f2937);
        }

        .pe-drawer-body {
            padding: var(--pe-spacing-xl, 24px);
            overflow-y: auto;
            flex: 1;
        }

        .pe-drawer-footer {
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
        this.placement = 'right';
        this.width = '320px';
        this.height = '260px';
        this.maskClosable = true;
        this.zIndex = 1000;
    }

    updated(changed) {
        if (changed.has('open')) {
            if (this.open) {
                document.body.style.overflow = 'hidden';
                Pe.emit(this, 'pe-open');
            } else {
                document.body.style.overflow = '';
                Pe.emit(this, 'pe-close');
            }
        }
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.body.style.overflow = '';
    }

    close() {
        this.open = false;
    }

    handleMaskClick() {
        if (this.maskClosable) {
            this.close();
        }
    }

    handleConfirm() {
        Pe.emit(this, 'pe-confirm');
    }

    handleKeydown(e) {
        if (e.key === 'Escape') {
            this.close();
        }
    }

    render() {
        const sizeStyle = (this.placement === 'left' || this.placement === 'right')
            ? `--pe-drawer-width: ${this.width}`
            : `--pe-drawer-height: ${this.height}`;
        const zIndex = Number(this.zIndex) || 1000;

        return html`
            <div
                    class="pe-drawer-mask ${this.open ? 'open' : ''}"
                    style="z-index: ${zIndex};"
                    @click=${this.handleMaskClick}
            ></div>
            <aside
                    class="pe-drawer-container ${this.placement} ${this.open ? 'open' : ''}"
                    style="${sizeStyle}; z-index: ${zIndex + 1};"
                    @keydown=${this.handleKeydown}
            >
                <div class="pe-drawer-header">
                    <div class="pe-drawer-title">${this.title}</div>
                    <button class="pe-drawer-close" type="button" @click=${this.close}>×</button>
                </div>
                <div class="pe-drawer-body">
                    <slot></slot>
                </div>
                <div class="pe-drawer-footer">
                    <slot name="footer">
                        <pe-button @pe-click=${this.close}>取消</pe-button>
                        <pe-button type="primary" @pe-click=${this.handleConfirm}>确定</pe-button>
                    </slot>
                </div>
            </aside>
        `;
    }
}

Pe.define('pe-drawer', PeDrawer);