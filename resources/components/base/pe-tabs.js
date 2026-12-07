// components/base/pe-tabs.js
import {html, css} from 'lit';

class PeTabs extends Pe.LitElement {
    static properties = {
        activeKey: {type: String, reflect: true},
        type: {type: String}, // 'line' | 'card'
        align: {type: String},// 'left' | 'center' | 'right'，默认 left
        _panes: {state: true}, // 内部状态：存储所有 pane 的信息
    };

    static styles = css`
        :host {
            display: block;
            font-family: inherit;
            background: transparent;
        }

        /* --- 头部导航栏 --- */

        .pe-tabs-nav {
            display: flex;            
            border-bottom: 1px solid #e8e8e8;
            margin-bottom: 16px;
            position: relative;
        }

        .pe-tabs-nav.center{
            justify-content: center;
        }

        .pe-tabs-nav.right{
            justify-content: flex-end;
        }

        .pe-tab-title {
            padding: 12px 16px;
            cursor: pointer;
            color: #606266;
            font-size: 14px;
            transition: all 0.3s;
            border-bottom: 2px solid transparent;
            user-select: none;
            white-space: nowrap;
        }

        .pe-tab-title:hover {
            color: var(--pe-primary-color, #065f46);
        }

        /* 激活状态样式 */

        .pe-tab-title.active {
            color: var(--pe-primary-color, #065f46);
            font-weight: 500;
            border-bottom-color: var(--pe-primary-color, #065f46);
        }

        /* --- 内容区域 --- */

        .pe-tabs-content {
            min-height: 50px; /* 防止内容切换时高度塌陷 */
        }

        /* 这里的 CSS 不再负责 display:none/block，只负责基本样式 */

        ::slotted(pe-tab-pane) {
            /* 可选：添加一些进入动画 */
            animation: fade-in 0.3s ease;
        }

        @keyframes fade-in {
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
        this.type = 'line';
        this.align = 'left'; // 默认左对齐
        this._panes = []; // 初始化空数组
    }

    // 监听插槽变化，收集所有 pe-tab-pane 的信息
    _handleSlotChange() {
        // 使用 requestAnimationFrame 确保 DOM 渲染完成
        requestAnimationFrame(() => {
            const panes = Array.from(this.querySelectorAll('pe-tab-pane'));

            // 提取每个 pane 的 key 和 label
            this._panes = panes.map(pane => ({
                key: pane.key,
                label: pane.label || '未命名'
            }));

            // 如果当前没有激活项，且存在 pane，默认激活第一个
            if (!this.activeKey && this._panes.length > 0) {
                this.activeKey = this._panes[0].key;
            } else {
                // 如果已经有 activeKey，强制刷新一下显隐状态
                this._updatePaneVisibility();
            }
        });
    }

    // 核心逻辑：通过 JS 直接控制子元素的 display 属性
    _updatePaneVisibility() {
        const panes = this.querySelectorAll('pe-tab-pane');
        panes.forEach(pane => {
            if (pane.key === this.activeKey) {
                pane.style.display = 'block';
                // 也可以同时设置 active 属性供 CSS 钩子使用（如果需要）
                pane.setAttribute('active', '');
            } else {
                pane.style.display = 'none';
                pane.removeAttribute('active');
            }
        });
    }

    // 当 activeKey 变化时触发
    updated(changedProperties) {
        if (changedProperties.has('activeKey')) {
            this._updatePaneVisibility();
            this.dispatchEvent(new CustomEvent('change', {detail: {key: this.activeKey}}));
        }
    }

    _getNavClass() {
        const classes = ['pe-tabs-nav'];
        if (this.align === 'center' || this.align === 'right') {
            classes.push(this.align);
        }
        return classes.join(' ');
    }

    render() {
        return html`
            <div class="pe-tabs-container">
                <!-- 顶部导航 -->
                <div class="${this._getNavClass()}">
                    ${this._panes.map((pane) => {
                        const isActive = pane.key === this.activeKey;
                        return html`
                            <div
                                    class="pe-tab-title ${isActive ? 'active' : ''}"
                                    @click=${() => {
                                        this.activeKey = pane.key;
                                    }}
                            >
                                ${pane.label}
                            </div>
                        `;
                    })}
                </div>

                <!-- 内容区域 -->
                <div class="pe-tabs-content">
                    <slot @slotchange=${this._handleSlotChange}></slot>
                </div>
            </div>
        `;
    }
}

Pe.define('pe-tabs', PeTabs);

// ==================== pe-tab-pane ====================
class PeTabPane extends Pe.LitElement {
    static properties = {
        key: {type: String},
        label: {type: String},
    };

    static styles = css`
        :host {
            display: block; /* 默认 block，具体显隐由父组件 JS 控制 */
        }
    `;

    render() {
        return html`
            <slot></slot>`;
    }
}

Pe.define('pe-tab-pane', PeTabPane);