// components/base/pe-card.js
// 统一 pe-card：桌面 / 手机共用同一套对外接口（属性名、默认值、语义）。
// 桌面端语义：title / shadow(always|hover|never) / bordered / thin
// 手机端扩展：clickable / loading / variant
// 不做响应式适配：桌面按桌面样式渲染，手机按手机样式渲染，由使用方选择场景。
// 相同接口意味着：切换端时只需换渲染实现，属性无需改动。

import {html, css} from 'lit';

class PeCard extends Pe.LitElement {
    static properties = {
        // ---- 两端通用：桌面端原有属性 ----
        title: {type: String},
        shadow: {type: String},      // 'always' | 'hover' | 'never'
        bordered: {type: Boolean},
        thin: {type: Boolean},

        // ---- 两端通用：手机端扩展属性 ----
        clickable: {type: Boolean, reflect: true},
        loading: {type: Boolean, reflect: true},
        variant: {type: String, reflect: true},

        // ---- 两端通用：样式属性 ----
        padding: {type: String},
        radius: {type: String},
        background: {type: String},
        border: {type: String},
    };

    static styles = css`
        :host {
            display: block;
            box-sizing: border-box;
            position: relative;
            background: var(--pe-card-bg, #ffffff);
            border-radius: var(--pe-border-radius, var(--pe-card-radius, 8px));
            transition: all 0.3s;
            margin-bottom: 10px;
            overflow: hidden;
            padding: var(--pe-card-padding, 0px);
        }

        /* ---------- 桌面端模式：bordered / shadow ---------- */
        :host([bordered]) {
            border: 1px solid var(--pe-border-color, #e5e7eb);
            box-shadow: none;
        }

        :host([shadow='hover']) {
            box-shadow: 0 1px 2px -2px rgba(0, 0, 0, 0.1);
        }

        :host([shadow='hover']:hover) {
            box-shadow: 0 6px 16px -8px rgba(0, 0, 0, 0.08),
                        0 9px 28px 0 rgba(0, 0, 0, 0.05),
                        0 12px 48px 16px rgba(0, 0, 0, 0.03);
            transform: translateY(-2px);
        }

        :host([shadow='never']) {
            box-shadow: none;
            border: 1px solid var(--pe-border-color, #e5e7eb);
        }

        /* ---------- 手机端 variant 预设样式 ---------- */
        :host([variant='flat']) {
            box-shadow: none;
            border: 1px solid var(--pe-card-flat-border, #e5e6eb);
        }

        :host([variant='outlined']) {
            box-shadow: none;
            border: 1px solid var(--pe-card-outlined-border, #d9dbe0);
        }

        :host([variant='elevated']) {
            box-shadow: 0 6px 16px rgba(0, 0, 0, 0.12);
            border: none;
        }

        /* ---------- clickable 可点击 ---------- */
        :host([clickable]) {
            cursor: pointer;
            user-select: none;
            -webkit-tap-highlight-color: transparent;
        }

        :host([clickable]:hover) {
            box-shadow: 0 4px 14px rgba(0, 0, 0, 0.1);
            transform: translateY(-1px);
        }

        :host([clickable]:active) {
            transform: scale(0.985);
            box-shadow: 0 1px 4px rgba(0, 0, 0, 0.08);
        }

        :host([clickable][variant='flat']:hover),
        :host([clickable][variant='outlined']:hover) {
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.08);
            border-color: var(--pe-card-hover-border, #c9ccd2);
        }

        /* ---------- 结构：桌面端原样 ---------- */
        .pe-card-wrapper {
            border: 1px solid transparent;
            box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
        }

        .pe-card-header {
            padding: 16px 24px;
            font-size: 16px;
            font-weight: 600;
            color: var(--pe-text-color-primary, #303133);
            border-bottom: 1px solid var(--pe-border-color-light, #f0f0f0);
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .pe-card-body {
            padding: 16px;
            font-size: 14px;
            color: var(--pe-text-color-regular, #606266);
            line-height: 1.6;
        }

        /* ---------- loading 加载态 ---------- */
        :host([loading]) {
            pointer-events: none;
        }

        :host([loading]) .pe-card-wrapper {
            opacity: 0;
            visibility: hidden;
        }

        .card-skeleton {
            display: none;
            flex-direction: column;
            gap: 10px;
            padding: 16px;
        }

        :host([loading]) .card-skeleton {
            display: flex;
        }

        .skeleton-line {
            height: 14px;
            border-radius: 6px;
            background: linear-gradient(
                90deg,
                #eceef1 25%,
                #f5f6f8 37%,
                #eceef1 63%
            );
            background-size: 400% 100%;
            animation: pe-card-shimmer 1.4s ease infinite;
        }

        .skeleton-line.short {
            width: 60%;
        }

        .skeleton-line.title {
            height: 18px;
            width: 40%;
        }

        @keyframes pe-card-shimmer {
            0% { background-position: 100% 50%; }
            100% { background-position: 0 50%; }
        }
    `;

    constructor() {
        super();
        // 桌面端默认
        this.shadow = 'always';
        this.bordered = false;
        this.thin = false;
        // 手机端扩展默认
        this.clickable = false;
        this.loading = false;
        this.variant = '';
        // 通用样式
        this.padding = '';
        this.radius = '';
        this.background = '';
        this.border = '';
    }

    updated(changed) {
        if (changed.has('padding')) {
            this.style.setProperty('--pe-card-padding', this.padding || '0px');
        }
        if (changed.has('radius')) {
            this.style.setProperty('--pe-card-radius', this.radius || '8px');
        }
        if (changed.has('background')) {
            this.style.setProperty('--pe-card-bg', this.background || '#ffffff');
        }
        if (changed.has('border')) {
            this.style.setProperty('--pe-card-border', this.border || 'none');
        }
    }

    _handleKeydown(e) {
        if (!this.clickable || this.loading) return;
        if (e.key === 'Enter' || e.key === ' ') {
            e.preventDefault();
            this.click();
        }
    }

    render() {
        return html`
            <div class="pe-card-wrapper">
                ${!this.thin ? html`
                    <div class="pe-card-header">
                        <slot name="header">
                            ${this.title ? html`<span>${this.title}</span>` : ''}
                        </slot>
                    </div>
                ` : ''}

                <div class="pe-card-body">
                    <slot></slot>
                </div>
            </div>

            ${this.loading ? html`
                <div class="card-skeleton" aria-hidden="true">
                    <div class="skeleton-line title"></div>
                    <div class="skeleton-line"></div>
                    <div class="skeleton-line short"></div>
                </div>
            ` : ''}

            <slot name="overlay"></slot>
        `;
    }
}

Pe.define('pe-card', PeCard);