// components/layout/pe-layout.js
import {html, css} from 'lit';

/**
 * pe-layout 布局容器
 */
export class PeLayout extends Pe.LitElement {
    static styles = css`
        :host {
            display: flex;
            flex-direction: column;
            flex: 1;
            width: 100%;
            min-height: 100vh;
            box-sizing: border-box;
        }

        /* 当检测到有侧边栏时，切换为水平布局 */

        :host(.pe-layout--has-aside) {
            flex-direction: row;
        }
    `;

    render() {
        return html`
            <slot @slotchange=${this._handleSlotChange}></slot>`;
    }

    _handleSlotChange(e) {
        const assignedElements = e.target.assignedElements();
        const hasAside = assignedElements.some(el => el.tagName.toLowerCase() === 'pe-aside');

        if (hasAside) {
            this.classList.add('pe-layout--has-aside');
        } else {
            this.classList.remove('pe-layout--has-aside');
        }
    }
}

// 定义子组件工厂函数
// 注意：这里不再使用 css`` 拼接，而是通过 render 返回 style 标签
const createLayoutPart = (tagName, defaultStyles) => {
    class LayoutPart extends Pe.LitElement {
        // 保持静态样式为空或仅包含非动态部分
        static styles = css`
            :host {
                display: block;
                box-sizing: border-box;
            }
        `;

        render() {
            // 将动态样式放在 style 标签中，Lit 允许在模板中使用字符串
            return html`
                <style>
                    :host {
                        ${defaultStyles}
                    }
                </style>
                <slot></slot>
            `;
        }
    }

    // 防止重复注册
    Pe.define(tagName, LayoutPart);
};

// 注册子组件 (样式作为纯字符串传入)
createLayoutPart('pe-header', 'background: var(--pe-layout-header-bg, #fff); border-bottom: 1px solid var(--pe-border-color, #dcdfe6);flex-shrink: 0;');
createLayoutPart('pe-footer', 'background: var(--pe-layout-footer-bg, #fff); border-top: 1px solid var(--pe-border-color, #dcdfe6);flex-shrink: 0;');
createLayoutPart('pe-main', 'padding: 20px; background: var(--pe-layout-main-bg, #f0f2f5); overflow: auto;flex: 1; min-height: 0;');
createLayoutPart('pe-aside', 'width: 200px; background: var(--pe-layout-aside-bg, #2f363c); color: #fff; flex-shrink: 0;');

Pe.define('pe-layout', PeLayout);