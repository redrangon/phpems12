// components/base/pe-steps.js
import { html, css } from 'lit';

class PeSteps extends Pe.LitElement {
  static properties = {
    current: { type: Number }, // 当前激活的步骤索引
    direction: { type: String }, // 'horizontal' | 'vertical' (目前主要针对横向修复)
    status: { type: String }, // 'process' | 'wait' | 'finish' | 'error'
  };

  static styles = css`
    :host {
      display: block;
      font-size: 14px;
      color: var(--pe-text-color, #606266);
    }

    .pe-steps-container {
      display: flex;
      width: 100%;
      align-items: flex-start; /* 关键：防止长文本导致图标垂直居中错位 */
    }

    /* --- 单个步骤项 --- */
    .pe-step-item {
      position: relative;
      display: flex; /* 核心修复：让图标和文字左右排列 */
      flex: 1; /* 让每个步骤平分宽度 */
      align-items: flex-start; /* 顶部对齐 */
    }

    /* 最后一个步骤不需要占满剩余空间，避免连线过长 */
    .pe-step-item:last-child {
      flex: none; 
    }

    /* --- 左侧图标区域 --- */
    .pe-step-icon-wrapper {
      display: flex;
      flex-direction: column;
      align-items: center;
      margin-right: 12px; /* 图标和文字的间距 */
      position: relative;
      z-index: 1;
    }

    .pe-step-icon {
      width: 32px;
      height: 32px;
      border-radius: 50%;
      background-color: #fff;
      border: 1px solid #d9d9d9;
      display: flex;
      align-items: center;
      justify-content: center;
      font-weight: bold;
      color: #999;
      transition: all 0.3s;
      box-sizing: border-box;
    }

    /* --- 连接线 (Tail) --- */
    .pe-step-tail {
      position: absolute;
      top: 16px; /* 圆圈高度的一半 (32/2) */
      left: 44px; /* 图标宽度 + 间距 (32 + 12) */
      right: -12px; /* 延伸到下一个元素的左侧 */
      height: 1px;
      background-color: #e8e8e8;
      z-index: 0;
    }
    
    /* 最后一个元素隐藏连接线 */
    .pe-step-item:last-child .pe-step-tail {
      display: none;
    }

    /* --- 右侧内容区域 --- */
    .pe-step-content {
      display: flex;
      flex-direction: column;
      padding-top: 0; /* 如果需要标题和圆圈中心对齐，这里可以设为 7px 左右 */
      padding-bottom: 24px; /* 底部留白 */
      min-width: 100px; /* 防止内容过短 */
    }

    .pe-step-title {
      font-size: 16px;
      line-height: 32px; /* 让标题行高与图标高度一致，辅助垂直居中 */
      color: #999;
      font-weight: 500;
      transition: all 0.3s;
      white-space: nowrap; /* 防止标题换行 */
    }

    .pe-step-description {
      font-size: 12px;
      color: #999;
      line-height: 1.5;
      margin-top: 4px;
    }

    /* --- 状态样式 --- */

    /* 1. 进行中 (Process) */
    .pe-step-item.is-process .pe-step-icon {
      background-color: var(--pe-primary-color, #1890ff);
      border-color: var(--pe-primary-color, #1890ff);
      color: #fff;
    }
    .pe-step-item.is-process .pe-step-title {
      color: rgba(0, 0, 0, 0.85);
      font-weight: bold;
    }
    .pe-step-item.is-process .pe-step-tail {
        background-color: var(--pe-primary-color, #1890ff);
    }

    /* 2. 已完成 (Finish) */
    .pe-step-item.is-finish .pe-step-icon {
      background-color: var(--pe-primary-color, #1890ff);
      border-color: var(--pe-primary-color, #1890ff);
      color: #fff;
    }
    .pe-step-item.is-finish .pe-step-title {
      color: rgba(0, 0, 0, 0.65);
    }
    .pe-step-item.is-finish .pe-step-tail {
        background-color: var(--pe-primary-color, #1890ff);
    }

    /* 3. 等待中 (Wait) - 默认样式 */
    
    /* 4. 错误 (Error) */
    .pe-step-item.is-error .pe-step-icon {
      background-color: #fff;
      border-color: #ff4d4f;
      color: #ff4d4f;
    }
    .pe-step-item.is-error .pe-step-title {
      color: #ff4d4f;
    }
  `;

  constructor() {
    super();
    this.current = 0;
    this.direction = 'horizontal';
  }

  /**
   * 根据索引和当前进度计算状态
   */
  _getStatus(index) {
    if (index === this.current) return 'process';
    if (index < this.current) return 'finish';
    return 'wait';
  }

  render() {
    // 获取所有插槽中的子元素（假设子元素是 pe-step-item 或类似的简单数据结构）
    // 为了演示方便，这里我们模拟渲染逻辑。
    // 实际开发中，通常通过 slotchange 事件获取子元素，或者直接渲染传入的 items 数组。
    // 这里假设用户是这样用的：<pe-steps><div>填写信息</div><div>验证身份</div></pe-steps>
    // 但更好的方式是使用 <pe-step> 子组件。
    
    // 下面演示如何手动构建结构以展示 CSS 效果
    const stepsData = [
      { title: '填写信息', desc: '填写基本资料' },
      { title: '验证身份', desc: '手机验证码' },
      { title: '完成注册', desc: '' }
    ];

    return html`
      <div class="pe-steps-container">
        ${stepsData.map((step, index) => {
          const status = this._getStatus(index);
          const isLast = index === stepsData.length - 1;
          
          return html`
            <div class="pe-step-item is-${status}">
              <!-- 左侧：图标 + 连线 -->
              <div class="pe-step-icon-wrapper">
                <div class="pe-step-icon">
                  ${status === 'finish' ? html`<span>✓</span>` : html`<span>${index + 1}</span>`}
                </div>
                ${!isLast ? html`<div class="pe-step-tail"></div>` : ''}
              </div>

              <!-- 右侧：标题 + 描述 -->
              <div class="pe-step-content">
                <div class="pe-step-title">${step.title}</div>
                ${step.desc ? html`<div class="pe-step-description">${step.desc}</div>` : ''}
              </div>
            </div>
          `;
        })}
      </div>
    `;
  }
}

Pe.define('pe-steps', PeSteps);