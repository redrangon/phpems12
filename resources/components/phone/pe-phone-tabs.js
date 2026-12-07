// components/phone/pe-phone-tabs.js
// 手机端横向滚动 Tabs：保留 base/pe-tabs 的 key/label/pane 语义，改为适合触屏的横向滚动导航。
// 使用：<pe-phone-tabs active-key="1"><pe-phone-tab-pane key="1" label="正式考试">...</pe-phone-tab-pane></pe-phone-tabs>
// 胶囊分段：type="capsule"
// 链接跳转：link-mode + pe-phone-tab-pane 的 href

import {html, css} from 'lit';

class PePhoneTabs extends Pe.LitElement {
    static properties = {
        activeKey: {type: String, attribute: 'active-key', reflect: true},
        type: {type: String, reflect: true}, // 'line' | 'pill' | 'capsule'
        align: {type: String}, // 'left' | 'center'
        linkMode: {type: Boolean, attribute: 'link-mode', reflect: true},
        _panes: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: var(--pe-font-family, sans-serif);
            background: transparent;
        }

        .pe-phone-tabs-nav {
            position: relative;
            display: flex;
            align-items: center;
            gap: 4px;
            width: 100%;
            padding: 2px 2px 0;
            overflow-x: auto;
            overflow-y: hidden;
            scrollbar-width: none;
            -webkit-overflow-scrolling: touch;
            box-sizing: border-box;
            border-bottom: 1px solid var(--pe-phone-tabs-border, #eef0f3);
        }

        .pe-phone-tabs-nav::-webkit-scrollbar {
            display: none;
        }

        .pe-phone-tabs-nav.center {
            justify-content: center;
        }

        .pe-phone-tab-title {
            position: relative;
            z-index: 1;
            display: inline-flex;
            flex: 0 0 auto;
            align-items: center;
            justify-content: center;
            padding: 11px 14px;
            border: 0;
            border-radius: 0;
            background: transparent;
            color: var(--pe-phone-tabs-color, #606b7a);
            font-family: inherit;
            font-size: 14px;
            line-height: 1.3;
            white-space: nowrap;
            text-decoration: none;
            cursor: pointer;
            -webkit-tap-highlight-color: transparent;
            transition: color 0.2s ease, background-color 0.2s ease;
        }

        .pe-phone-tab-title:hover {
            color: var(--pe-phone-tabs-active-color, var(--phone-green, #0f766e));
        }

        .pe-phone-tab-title:focus-visible {
            outline: 2px solid var(--pe-phone-tabs-active-color, var(--phone-green, #0f766e));
            outline-offset: 2px;
        }

        .pe-phone-tab-title.active {
            color: var(--pe-phone-tabs-active-color, var(--phone-green, #0f766e));
            font-weight: 600;
        }

        .pe-phone-tab-title.active::after {
            content: '';
            position: absolute;
            left: 50%;
            bottom: -1px;
            width: 24px;
            height: 2px;
            border-radius: 2px;
            background: var(--pe-phone-tabs-active-color, var(--phone-green, #0f766e));
            transform: translateX(-50%);
        }

        :host([type="pill"]) .pe-phone-tabs-nav {
            gap: 8px;
            padding: 4px;
            border-bottom: 0;
        }

        :host([type="pill"]) .pe-phone-tab-title {
            padding: 8px 14px;
            border-radius: 999px;
            background: var(--pe-phone-tabs-pill-bg, #f5f7fa);
        }

        :host([type="pill"]) .pe-phone-tab-title.active {
            background: var(--pe-phone-tabs-pill-active-bg, var(--phone-green, #0f766e));
            color: #fff;
        }

        :host([type="pill"]) .pe-phone-tab-title.active::after {
            display: none;
        }

        :host([type="capsule"]) .pe-phone-tabs-nav {
            gap: 0;
            padding: 3px;
            border-bottom: 0;
            border-radius: 999px;
            background: var(--pe-phone-tabs-track-bg, #e4e6eb);
        }

        :host([type="capsule"]) .pe-phone-tab-title {
            flex: 1 1 0;
            min-width: 78px;
            height: 38px;
            padding: 0 12px;
            border-radius: 999px;
            background: transparent;
            color: var(--pe-phone-tabs-color, #606b7a);
            font-size: 15px;
            font-weight: 500;
        }

        :host([type="capsule"]) .pe-phone-tab-title.active {
            background: transparent;
            color: var(--pe-phone-tabs-active-color, var(--phone-green, #0f766e));
            font-weight: 600;
        }

        :host([type="capsule"]) .pe-phone-tab-title.active::after {
            display: none;
        }

        :host([type="capsule"]) .pe-phone-tabs-indicator {
            position: absolute;
            z-index: 0;
            top: 3px;
            bottom: 3px;
            left: 0;
            width: 0;
            border-radius: 999px;
            background: var(--pe-phone-tabs-indicator-bg, #fff);
            box-shadow: 0 1px 4px rgba(15, 23, 42, 0.10), 0 4px 12px rgba(15, 23, 42, 0.06);
            pointer-events: none;
        }

        :host([type="capsule"]) .pe-phone-tabs-indicator[data-ready="1"] {
            transition: transform 0.28s cubic-bezier(0.2, 0.8, 0.2, 1),
                        width 0.28s cubic-bezier(0.2, 0.8, 0.2, 1);
        }

        .pe-phone-tabs-content {
            min-height: 40px;
        }

        ::slotted(pe-phone-tab-pane) {
            animation: pe-phone-tabs-fade-in 0.2s ease;
        }

        @keyframes pe-phone-tabs-fade-in {
            from {
                opacity: 0;
            }
            to {
                opacity: 1;
            }
        }

        @media (prefers-reduced-motion: reduce) {
            :host([type="capsule"]) .pe-phone-tabs-indicator[data-ready="1"] {
                transition: none;
            }
        }
    `;

    constructor() {
        super();
        this.activeKey = '';
        this.type = 'line';
        this.align = 'left';
        this.linkMode = false;
        this._panes = [];
        this._resizeObserver = null;
        this._linkTimer = null;
        this._onResize = () => this._syncIndicator();
    }

    connectedCallback() {
        super.connectedCallback();
        this.updateComplete.then(() => setTimeout(() => this._syncPanes(), 0));
        if (window.ResizeObserver) {
            this._resizeObserver = new ResizeObserver(() => this._syncIndicator());
            this._resizeObserver.observe(this);
        }
        window.addEventListener('resize', this._onResize);
        if (document.fonts?.ready) {
            document.fonts.ready.then(() => {
                if (this.isConnected) this._syncIndicator();
            });
        }
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this._resizeObserver?.disconnect();
        this._resizeObserver = null;
        window.removeEventListener('resize', this._onResize);
        clearTimeout(this._linkTimer);
        this._linkTimer = null;
    }

    _handleSlotChange() {
        setTimeout(() => this._syncPanes(), 0);
    }

    _syncPanes() {
        const panes = this._currentPanes();
        this._panes = panes;

        if (!this.activeKey && this._panes.length > 0) {
            this.activeKey = this._panes[0].key;
        } else {
            this._updatePaneVisibility();
        }
        this.updateComplete.then(() => this._syncIndicator());
    }

    _currentPanes() {
        const domPanes = Array.from(this.querySelectorAll('pe-phone-tab-pane'));
        if (domPanes.length) {
            return domPanes.map(pane => ({
                key: pane.key,
                label: pane.label || '未命名',
                href: pane.href || '',
            }));
        }
        return this._panes || [];
    }

    _updatePaneVisibility() {
        if (this.linkMode) return;
        const panes = this.querySelectorAll('pe-phone-tab-pane');
        panes.forEach(pane => {
            if (String(pane.key) === String(this.activeKey)) {
                pane.style.display = 'block';
                pane.setAttribute('active', '');
            } else {
                pane.style.display = 'none';
                pane.removeAttribute('active');
            }
        });
    }

    updated(changed) {
        if (changed.has('activeKey')) {
            this._updatePaneVisibility();
            this._syncIndicator();
            this.dispatchEvent(new CustomEvent('change', {
                detail: {key: this.activeKey},
            }));
        }
        if (changed.has('type')) {
            this._syncIndicator();
        }
    }

    _setActive(key) {
        if (String(key) !== String(this.activeKey)) {
            this.activeKey = key;
        }
    }

    _selectPane(event, pane) {
        const changed = String(pane.key) !== String(this.activeKey);
        if (!changed) {
            if (pane.href) event.preventDefault();
            return;
        }

        if (!pane.href) {
            this._setActive(pane.key);
            return;
        }

        if (event.defaultPrevented || event.button !== 0
            || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) {
            return;
        }

        event.preventDefault();
        this._setActive(pane.key);
        clearTimeout(this._linkTimer);
        this._linkTimer = setTimeout(() => {
            window.location.href = pane.href;
        }, 300);
    }

    _syncIndicator() {
        if (this.type !== 'capsule') return;
        const nav = this.shadowRoot?.querySelector('.pe-phone-tabs-nav');
        const indicator = this.shadowRoot?.querySelector('.pe-phone-tabs-indicator');
        const active = nav?.querySelector('.pe-phone-tab-title.active');
        if (!nav || !indicator || !active) return;

        const navRect = nav.getBoundingClientRect();
        const activeRect = active.getBoundingClientRect();
        if (!activeRect.width) return;

        const left = activeRect.left - navRect.left + nav.scrollLeft;
        const firstPosition = !indicator.dataset.ready;
        if (firstPosition) indicator.style.transition = 'none';
        indicator.style.width = `${activeRect.width}px`;
        indicator.style.transform = `translateX(${left}px)`;

        if (firstPosition) {
            requestAnimationFrame(() => {
                if (!indicator.isConnected) return;
                indicator.style.transition = '';
                indicator.dataset.ready = '1';
            });
        }

        if (active.offsetLeft < nav.scrollLeft
            || active.offsetLeft + activeRect.width > nav.scrollLeft + nav.clientWidth) {
            active.scrollIntoView({block: 'nearest', inline: 'center', behavior: 'smooth'});
        }
    }

    _getNavClass() {
        return ['pe-phone-tabs-nav', this.align === 'center' ? 'center' : '']
            .filter(Boolean)
            .join(' ');
    }

    _renderTab(pane, active) {
        const className = `pe-phone-tab-title${active ? ' active' : ''}`;
        if (pane.href) {
            return html`
                <a
                    class="${className}"
                    href="${pane.href}"
                    role="tab"
                    aria-selected="${active ? 'true' : 'false'}"
                    @click=${event => this._selectPane(event, pane)}
                >${pane.label}</a>
            `;
        }
        return html`
            <button
                class="${className}"
                type="button"
                role="tab"
                aria-selected="${active ? 'true' : 'false'}"
                @click=${event => this._selectPane(event, pane)}
            >${pane.label}</button>
        `;
    }

    render() {
        return html`
            <div class="pe-phone-tabs-container">
                <div class="${this._getNavClass()}" role="tablist" aria-label="内容切换">
                    ${this.type === 'capsule' ? html`<span class="pe-phone-tabs-indicator" aria-hidden="true"></span>` : ''}
                    ${this._currentPanes().map(pane => {
                        const active = String(pane.key) === String(this.activeKey);
                        return this._renderTab(pane, active);
                    })}
                </div>

                ${this.linkMode ? '' : html`
                    <div class="pe-phone-tabs-content">
                        <slot @slotchange=${this._handleSlotChange}></slot>
                    </div>
                `}
            </div>
        `;
    }
}

Pe.define('pe-phone-tabs', PePhoneTabs);

// ==================== pe-phone-tab-pane ====================
class PePhoneTabPane extends Pe.LitElement {
    static properties = {
        key: {type: String},
        label: {type: String},
        href: {type: String},
    };

    static styles = css`
        :host {
            display: block;
        }
    `;

    render() {
        return html`<slot></slot>`;
    }
}

Pe.define('pe-phone-tab-pane', PePhoneTabPane);
