// components/base/pe-card.js
import {html, css} from 'lit';

class PeCard extends Pe.LitElement {
    static properties = {
        title: {type: String}, // 支持直接传 title 属性
        shadow: {type: String}, // 'always' | 'hover' | 'never'
        bordered: {type: Boolean}, // 是否有边框
        thin:{type:Boolean}
    };

    static styles = css`
        :host {
            display: block;
            box-sizing: border-box;
            background: var(--pe-card-bg, #ffffff);
            border-radius: var(--pe-border-radius, 8px); /* 圆角稍微大一点 */
            transition: all 0.3s;
            margin-bottom: 10px;

            
        }

        /* 模式：有边框 (适合嵌套在灰色背景中) */

        :host([bordered]) {
            border: 1px solid var(--pe-border-color, #e5e7eb);
            box-shadow: none;
        }

        /* 模式：悬停显示阴影 */

        :host([shadow="hover"]) {
            box-shadow: 0 1px 2px -2px rgba(0, 0, 0, 0.1);
        }

        :host([shadow="hover"]:hover) {
            box-shadow: 0 6px 16px -8px rgba(0, 0, 0, 0.08),
            0 9px 28px 0 rgba(0, 0, 0, 0.05),
            0 12px 48px 16px rgba(0, 0, 0, 0.03);
            transform: translateY(-2px); /* 微微上浮 */
        }

        /* 模式：无阴影 (平面风格) */

        :host([shadow="never"]) {
            box-shadow: none;
            border: 1px solid var(--pe-border-color, #e5e7eb);
        }

        /* --- Header 区域优化 --- */

        .pe-card-header {
            padding: var(--pe-card-header-padding, 16px 24px);
            font-size: var(--pe-card-header-font-size, 16px);
            font-weight: var(--pe-card-header-font-weight, 600);
            color: var(--pe-text-color-primary, #303133);
            border-bottom: 1px solid var(--pe-border-color-light, #f0f0f0);
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        /* --- Body 区域优化 --- */

        .pe-card-body {
            padding: var(--pe-card-body-padding, 24px);
            font-size: var(--pe-card-body-font-size, 14px);
            color: var(--pe-text-color-regular, #606266);
            line-height: var(--pe-card-line-height, 1.6);
        }

        /* 如果没有 header，body 的顶部 padding 可以保持，或者根据需要调整 */

        :host(:not(:has(.pe-card-header))) .pe-card-body {
            /* 这里可以用 JS 判断或者 CSS :has (如果兼容性允许) 来调整，
               但在 Web Components 中 slot 存在性检测较麻烦，
               通常保持统一 padding 即可。 */
        }
        
        .pe-card-wrapper{
            /* 默认样式：无边框，有轻微阴影 */
            border: 1px solid var(--pe-card-wrapper-border, transparent);
            box-shadow: var(--pe-card-wrapper-shadow, 0 2px 8px rgba(0, 0, 0, 0.06));
        }
    `;

    constructor() {
        super();
        this.shadow = 'always';
        this.bordered = false;
    }

    render() {
        return html`
            <div class="pe-card-wrapper">
                <!-- Header 插槽：如果有 title 属性或 slot="header" 内容则显示 thin 为 true 时不渲染-->
                ${!this.thin ? html`
                <div class="pe-card-header">
                    <slot name="header">
                        ${this.title ? html`<span>${this.title}</span>` : ''}
                    </slot>
                </div>
                ` : ''}
                <!-- Body 插槽-->                
                <div class="pe-card-body">
                    <slot></slot>
                </div>                
            </div>
        `;
    }
}

Pe.define('pe-card', PeCard);