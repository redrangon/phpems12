// components/phone/pe-phone-grid.js
// 手机端栅格：桌面 24 栅格在手机上过重，这里提供简单的等分网格。
// 用法：<pe-phone-grid columns="2" gap="12">…</pe-phone-grid>

import {html, css} from 'lit';

class PePhoneGrid extends Pe.LitElement {
    static properties = {
        columns: {type: Number},
        gap: {type: String},
    };

    static styles = css`
        :host {
            display: grid;
            grid-template-columns: repeat(var(--pe-phone-grid-columns, 2), minmax(0, 1fr));
            gap: var(--pe-phone-grid-gap, 12px);
            box-sizing: border-box;
        }

        slot {
            display: contents;
        }
    `;

    constructor() {
        super();
        this.columns = 2;
        this.gap = '12px';
    }

    updated(changed) {
        if (changed.has('columns') || changed.has('gap')) {
            this.style.setProperty('--pe-phone-grid-columns', String(Math.max(1, Number(this.columns) || 1)));
            this.style.setProperty('--pe-phone-grid-gap', this.gap || '12px');
        }
    }

    render() {
        return html`<slot></slot>`;
    }
}

Pe.define('pe-phone-grid', PePhoneGrid);
