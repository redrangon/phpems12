// components/base/pe-overlay.js
import {html, css} from 'lit';

class PeOverlay extends Pe.LitElement {
    static properties = {
        open: {type: Boolean, reflect: true}
    };

    static styles = css`
        :host {
            display: none;
            position: fixed;
            inset: 0;
            z-index: 1000;
            background-color: rgba(0, 0, 0, 0.5);
            animation: pe-fade-in 0.2s ease-out;
        }

        :host([open]) {
            display: block;
        }

        @keyframes pe-fade-in {
            from {
                opacity: 0;
            }
            to {
                opacity: 1;
            }
        }
    `;

    constructor() {
        super();
        this.open = false;
        this._onKeyDown = this._onKeyDown.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        document.addEventListener('keydown', this._onKeyDown);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('keydown', this._onKeyDown);
        this._toggleBodyScroll(true);
    }

    updated(changedProperties) {
        if (changedProperties.has('open')) {
            this._toggleBodyScroll(!this.open);
            if (this.open) {
                this.dispatchEvent(new CustomEvent('pe-open', {bubbles: true, composed: true}));
            } else {
                this.dispatchEvent(new CustomEvent('pe-close', {bubbles: true, composed: true}));
            }
        }
    }

    _onKeyDown(e) {
        if (e.key === 'Escape' && this.open) {
            this.open = false;
        }
    }

    _toggleBodyScroll(enable) {
        document.body.style.overflow = enable ? '' : 'hidden';
    }

    _onOverlayClick(e) {
        if (e.target === this) {
            this.open = false;
        }
    }

    render() {
        return html`
            <div @click="${this._onOverlayClick}">
                <slot></slot>
            </div>
        `;
    }
}

Pe.define('pe-overlay', PeOverlay);
export {PeOverlay};