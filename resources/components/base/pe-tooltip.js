// components/base/pe-tooltip.js
import { html, css} from 'lit';
import {styleMap} from 'lit/directives/style-map.js';
import {classMap} from 'lit/directives/class-map.js';

class PeTooltip extends Pe.LitElement {
    static properties = {
        content: {type: String},
        placement: {type: String}, // 'top' | 'bottom' | 'left' | 'right'
        trigger: {type: String},   // 'hover' | 'click'
        offset: {type: Number},
        _visible: {state: true},
        _coords: {state: true}
    };

    static styles = css`
        :host {
            display: inline-block;
            position: relative;
            cursor: pointer;
        }

        .trigger-wrapper {
            display: inline-block;
        }

        .pe-tooltip-popup {
            position: fixed;
            z-index: 9999;
            background: var(--pe-tooltip-bg, #303133);
            color: #fff;
            font-size: 12px;
            line-height: 1.4;
            padding: 6px 12px;
            border-radius: 4px;
            white-space: nowrap;
            box-shadow: 0 2px 12px 0 rgba(0, 0, 0, 0.1);
            box-sizing: border-box;
            opacity: 0;
            visibility: hidden;
            transition: opacity 0.2s ease;
            pointer-events: none;
        }

        .pe-tooltip-popup.visible {
            opacity: 1;
            visibility: visible;
            pointer-events: auto;
        }

        /* 箭头 */

        .pe-tooltip-popup::after {
            content: '';
            position: absolute;
            border-style: solid;
            width: 0;
            height: 0;
        }

        .pe-tooltip-popup.top::after {
            bottom: -5px;
            left: 50%;
            margin-left: -5px;
            border-width: 5px 5px 0;
            border-color: var(--pe-tooltip-bg, #303133) transparent transparent;
        }

        .pe-tooltip-popup.bottom::after {
            top: -5px;
            left: 50%;
            margin-left: -5px;
            border-width: 0 5px 5px;
            border-color: transparent transparent var(--pe-tooltip-bg, #303133);
        }

        .pe-tooltip-popup.left::after {
            right: -5px;
            top: 50%;
            margin-top: -5px;
            border-width: 5px 0 5px 5px;
            border-color: transparent transparent transparent var(--pe-tooltip-bg, #303133);
        }

        .pe-tooltip-popup.right::after {
            left: -5px;
            top: 50%;
            margin-top: -5px;
            border-width: 5px 5px 5px 0;
            border-color: transparent var(--pe-tooltip-bg, #303133) transparent transparent;
        }
    `;

    constructor() {
        super();
        this.content = '';
        this.placement = 'top';
        this.trigger = 'hover';
        this.offset = 8;
        this._visible = false;
        this._coords = {top: 0, left: 0};
        this._hideTimer = null;
        this._isHoveringPopup = false;

        // 绑定事件
        this._handleMouseEnter = this._handleMouseEnter.bind(this);
        this._handleMouseLeave = this._handleMouseLeave.bind(this);
        this._handleClick = this._handleClick.bind(this);
        this._handlePopupEnter = this._handlePopupEnter.bind(this);
        this._handlePopupLeave = this._handlePopupLeave.bind(this);
        this._handleGlobalClick = this._handleGlobalClick.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        document.addEventListener('click', this._handleGlobalClick);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('click', this._handleGlobalClick);
        if (this._hideTimer) clearTimeout(this._hideTimer);
    }

    // --- 事件处理 ---
    _handleMouseEnter() {
        if (this.trigger === 'hover') this._show();
    }

    _handleMouseLeave() {
        if (this.trigger === 'hover') this._delayHide();
    }

    _handleClick(e) {
        if (this.trigger === 'click') {
            e.stopPropagation();
            this._visible ? this._hide() : this._show();
        }
    }

    _handleGlobalClick(e) {
        if (this.trigger === 'click' && this._visible && !this.contains(e.target)) {
            this._hide();
        }
    }

    _handlePopupEnter() {
        this._isHoveringPopup = true;
        if (this._hideTimer) {
            clearTimeout(this._hideTimer);
            this._hideTimer = null;
        }
    }

    _handlePopupLeave() {
        this._isHoveringPopup = false;
        this._hide();
    }

    // --- 逻辑控制 ---
    _show() {
        if (this._visible) return;
        this._visible = true;
        this.requestUpdate(); // 触发 Lit 重新渲染
        // 在下一帧计算位置，确保 DOM 已经渲染出来
        requestAnimationFrame(() => this._calculatePosition());
    }

    _hide() {
        this._visible = false;
        this._isHoveringPopup = false;
        this.requestUpdate();
    }

    _delayHide() {
        if (this._hideTimer) clearTimeout(this._hideTimer);
        this._hideTimer = setTimeout(() => {
            if (!this._isHoveringPopup) this._hide();
        }, 100);
    }

    _calculatePosition() {
        if (!this._visible) return;

        const triggerRect = this.getBoundingClientRect();
        // 获取 popup 元素以计算其尺寸
        const popupEl = this.shadowRoot.querySelector('.pe-tooltip-popup');
        if (!popupEl) return;

        // 强制重排以获取准确尺寸
        const popupRect = popupEl.getBoundingClientRect();

        const gap = this.offset;
        let top = 0, left = 0;

        switch (this.placement) {
            case 'top':
                top = triggerRect.top - popupRect.height - gap;
                left = triggerRect.left + (triggerRect.width - popupRect.width) / 2;
                break;
            case 'bottom':
                top = triggerRect.bottom + gap;
                left = triggerRect.left + (triggerRect.width - popupRect.width) / 2;
                break;
            case 'left':
                top = triggerRect.top + (triggerRect.height - popupRect.height) / 2;
                left = triggerRect.left - popupRect.width - gap;
                break;
            case 'right':
                top = triggerRect.top + (triggerRect.height - popupRect.height) / 2;
                left = triggerRect.right + gap;
                break;
        }

        // 边界检测，防止超出视口
        const padding = 10;
        if (left < padding) left = padding;
        if (left + popupRect.width > window.innerWidth - padding) left = window.innerWidth - popupRect.width - padding;
        if (top < padding) top = padding;
        if (top + popupRect.height > window.innerHeight - padding) top = window.innerHeight - popupRect.height - padding;

        this._coords = {top, left};
    }

    render() {
        const popupClasses = classMap({
            'pe-tooltip-popup': true,
            [this.placement]: true,
            'visible': this._visible
        });

        const popupStyles = styleMap({
            top: `${this._coords.top}px`,
            left: `${this._coords.left}px`
        });

        return html`
            <div
                    class="trigger-wrapper"
                    @mouseenter=${this._handleMouseEnter}
                    @mouseleave=${this._handleMouseLeave}
                    @click=${this._handleClick}
            >
                <slot></slot>
            </div>

            ${this.content ? html`
                <div
                        class="${popupClasses}"
                        style=${popupStyles}
                        @mouseenter=${this._handlePopupEnter}
                        @mouseleave=${this._handlePopupLeave}
                >
                    ${this.content}
                </div>
            ` : ''}
        `;
    }
}

Pe.define('pe-tooltip', PeTooltip);