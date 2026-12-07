// components/phone/pe-phone-layout.js
// 手机端页面骨架：header / 默认内容 / footer 三段式。
// 不提供桌面 pe-layout 的 aside 分栏，手机端侧栏统一由 sheet 或抽屉承担。

import {html, css} from 'lit';

class PePhoneLayout extends Pe.LitElement {
    static properties = {
        padding: {type: String},
        maxWidth: {type: String, attribute: 'max-width'},
        background: {type: String},
    };

    static styles = css`
        :host {
            display: block;
            box-sizing: border-box;
            min-height: 100vh;
            background: var(--pe-phone-layout-bg, #f5f6f8);
        }

        .layout {
            display: flex;
            flex-direction: column;
            width: 100%;
            min-height: 100vh;
            max-width: var(--pe-phone-layout-max-width, 480px);
            margin: 0 auto;
            box-sizing: border-box;
            padding: var(--pe-phone-layout-padding, 0px);
        }

        .layout-header,
        .layout-footer {
            flex-shrink: 0;
        }

        .layout-body {
            flex: 1;
            min-height: 0;
        }
    `;

    constructor() {
        super();
        this.padding = '';
        this.maxWidth = '';
        this.background = '';
    }

    updated(changed) {
        if (changed.has('padding')) {
            this.style.setProperty('--pe-phone-layout-padding', this.padding || '0px');
        }
        if (changed.has('maxWidth')) {
            this.style.setProperty('--pe-phone-layout-max-width', this.maxWidth || '480px');
        }
        if (changed.has('background')) {
            this.style.setProperty('--pe-phone-layout-bg', this.background || '#f5f6f8');
        }
    }

    render() {
        return html`
            <div class="layout">
                <header class="layout-header"><slot name="header"></slot></header>
                <main class="layout-body"><slot></slot></main>
                <footer class="layout-footer"><slot name="footer"></slot></footer>
            </div>
        `;
    }
}

Pe.define('pe-phone-layout', PePhoneLayout);
