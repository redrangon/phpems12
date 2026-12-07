// components/base/pe-dropdown.js

import {html, css} from 'lit';

class PeDropdown extends Pe.LitElement {
    static properties = {
        trigger: {type: String},
        placement: {type: String},
        _open: {state: true},
    };

    static styles = css`
        :host {
            display: inline-block;
            position: relative;
        }

        .pe-dropdown-wrapper {
            position: relative;
            display: inline-block;
        }

        .pe-dropdown-trigger {
            cursor: pointer;
        }

        .pe-dropdown-menu {
            position: absolute;
            z-index: 9999;
            min-width: 120px;
            background: var(--pe-bg-color, #fff);
            border: 1px solid var(--pe-border-color, #e5e7eb);
            border-radius: var(--pe-border-radius, 6px);
            box-shadow: var(--pe-shadow-md, 0 2px 8px rgba(0, 0, 0, 0.12));
            padding: 4px 0;
            opacity: 0;
            transform: scaleY(0.8);
            transform-origin: top left;
            transition: opacity 0.15s, transform 0.15s;
            pointer-events: none;
        }

        .pe-dropdown-menu.open {
            opacity: 1;
            transform: scaleY(1);
            pointer-events: auto;
        }

        .pe-dropdown-menu.bottom {
            top: 100%;
            left: 0;
            margin-top: 4px;
            transform-origin: top left;
        }

        .pe-dropdown-menu.bottom-end {
            top: 100%;
            right: 0;
            margin-top: 4px;
            transform-origin: top right;
        }

        .pe-dropdown-menu.top {
            bottom: 100%;
            left: 0;
            margin-bottom: 4px;
            transform-origin: bottom left;
        }

        .pe-dropdown-item {
            padding: 8px 16px;
            font-size: var(--pe-font-size-sm, 14px);
            color: var(--pe-text-color, #1f2937);
            cursor: pointer;
            white-space: nowrap;
            transition: background 0.15s;
        }

        .pe-dropdown-item:hover {
            background: var(--pe-hover-bg, #f3f4f6);
        }

        .pe-dropdown-item.danger {
            color: var(--pe-danger, #ef4444);
        }

        .pe-dropdown-item.disabled {
            opacity: 0.5;
            cursor: not-allowed;
            pointer-events: none;
        }

        .pe-dropdown-divider {
            height: 1px;
            background: var(--pe-border-color, #e5e7eb);
            margin: 4px 0;
        }
    `;

    constructor() {
        super();
        this.trigger = 'hover';
        this.placement = 'bottom';
        this._open = false;
        this._closeTimeout = null;

        this._onDocClick = this._onDocClick.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        document.addEventListener('click', this._onDocClick, true);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('click', this._onDocClick, true);
        if (this._closeTimeout) {
            clearTimeout(this._closeTimeout);
        }
    }

    _onDocClick(e) {
        if (!this.contains(e.target) && this._open) {
            this._open = false;
        }
    }

    handleTriggerClick() {
        if (this.trigger === 'click') {
            this._open = !this._open;
        }
    }

    _handleMouseEnter() {
        if (this.trigger === 'hover') {
            if (this._closeTimeout) {
                clearTimeout(this._closeTimeout);
                this._closeTimeout = null;
            }
            this._open = true;
        }
    }

    _handleMouseLeave() {
        if (this.trigger === 'hover') {
            this._closeTimeout = setTimeout(() => {
                this._open = false;
            }, 150);
        }
    }

    handleItemClick(e) {
        const item =
            e.target.closest('.pe-dropdown-item') ||
            e.target.closest('pe-dropdown-item');
        if (!item || item.classList.contains('disabled') || item.disabled === true) {
            return;
        }

        const value = item.getAttribute('data-value') ?? item.value ?? '';
        Pe.emit(this, 'pe-select', {value});
        this._open = false;
    }

    render() {
        return html`
            <div
                    class="pe-dropdown-wrapper"
                    @mouseenter=${this._handleMouseEnter}
                    @mouseleave=${this._handleMouseLeave}
            >
                <div
                        class="pe-dropdown-trigger"
                        @click=${this.handleTriggerClick}
                >
                    <slot name="trigger"></slot>
                </div>
                <div
                        class="pe-dropdown-menu ${this.placement} ${this._open ? 'open' : ''}"
                        @click=${this.handleItemClick}
                >
                    <slot></slot>
                </div>
            </div>
        `;
    }
}

Pe.define('pe-dropdown', PeDropdown);

// ==================== pe-dropdown-item ====================

class PeDropdownItem extends Pe.LitElement {
    static properties = {
        value: {type: String},
        disabled: {type: Boolean},
        danger: {type: Boolean},
    };

    static styles = css`
        :host {
            display: block;
        }

        .pe-dropdown-item {
            padding: 8px 16px;
            font-size: var(--pe-font-size-sm, 14px);
            color: var(--pe-text-color, #1f2937);
            cursor: pointer;
            white-space: nowrap;
            transition: background 0.15s;
        }

        .pe-dropdown-item:hover {
            background: var(--pe-hover-bg, #f3f4f6);
        }

        .pe-dropdown-item.danger {
            color: var(--pe-danger, #ef4444);
        }

        .pe-dropdown-item.disabled {
            opacity: 0.5;
            cursor: not-allowed;
            pointer-events: none;
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.disabled = false;
        this.danger = false;
    }

    render() {
        const cls = [
            'pe-dropdown-item',
            this.danger ? 'danger' : '',
            this.disabled ? 'disabled' : '',
        ].filter(Boolean).join(' ');

        return html`
            <div class=${cls} data-value=${this.value}>
                <slot></slot>
            </div>
        `;
    }
}

Pe.define('pe-dropdown-item', PeDropdownItem);