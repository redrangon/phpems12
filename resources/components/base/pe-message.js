// utils/pe-message.js

if (!document.getElementById('pe-message-style')) {
    const style = document.createElement('style');
    style.id = 'pe-message-style';
    style.textContent = `
    :root {
      --pe-message-offset-top: 30vh;
    }

    #pe-message-container {
      position: fixed;
      top: var(--pe-message-offset-top, 80px);
      left: 50%;
      transform: translateX(-50%);
      z-index: 9999;
      display: flex;
      flex-direction: column;
      gap: 12px;
      pointer-events: none;
      align-items: center;
    }

    .pe-msg-box {
      pointer-events: auto;
      position: relative;
      padding: 14px 20px;
      border-radius: 12px;
      display: flex;
      align-items: center;
      gap: 12px;
      font-size: 15px;
      font-weight: 500;
      line-height: 1.5;
      color: #ffffff;                     /* 白字 */
      min-width: 320px;
      max-width: 90vw;
      overflow: hidden;
      animation: peSlideIn 0.35s cubic-bezier(0.21, 1.02, 0.73, 1) forwards;
    }

    .pe-msg-box.hiding {
      animation: peFadeOut 0.3s ease-in forwards;
    }

    /* 图标：亮色圆底 + 深色符号，形成高对比小色块 */
    .pe-msg-icon-wrap {
      flex-shrink: 0;
      width: 28px;
      height: 28px;
      border-radius: 50%;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 16px;
      font-weight: 800;
      background: rgba(255, 255, 255, 0.95);
    }

    .pe-msg-content {
      flex: 1;
      word-break: break-word;
    }

    .pe-msg-close {
      flex-shrink: 0;
      margin-left: 4px;
      width: 22px;
      height: 22px;
      display: flex;
      align-items: center;
      justify-content: center;
      border: none;
      background: rgba(255, 255, 255, 0.15);
      color: rgba(255, 255, 255, 0.85);
      cursor: pointer;
      border-radius: 6px;
      font-size: 13px;
      line-height: 1;
      transition: background 0.2s, color 0.2s;
      pointer-events: auto;
    }
    .pe-msg-close:hover {
      background: rgba(255, 255, 255, 0.3);
      color: #ffffff;
    }

    /* ============ 成功：深绿底 ============ */
    .pe-msg-box.success {
      background: linear-gradient(135deg, #059669 0%, #10b981 100%);
      box-shadow: 0 10px 30px rgba(16, 185, 129, 0.45), 0 2px 8px rgba(0, 0, 0, 0.15);
    }
    .pe-msg-box.success .pe-msg-icon-wrap { color: #059669; }

    /* ============ 错误：深红底 ============ */
    .pe-msg-box.error {
      background: linear-gradient(135deg, #dc2626 0%, #ef4444 100%);
      box-shadow: 0 10px 30px rgba(239, 68, 68, 0.5), 0 2px 8px rgba(0, 0, 0, 0.15);
    }
    .pe-msg-box.error .pe-msg-icon-wrap { color: #dc2626; }

    /* ============ 警告：深琥珀底 ============ */
    .pe-msg-box.warning {
      background: linear-gradient(135deg, #d97706 0%, #f59e0b 100%);
      box-shadow: 0 10px 30px rgba(245, 158, 11, 0.5), 0 2px 8px rgba(0, 0, 0, 0.15);
      color: #ffffff;
    }
    .pe-msg-box.warning .pe-msg-icon-wrap { color: #d97706; }

    /* ============ 信息：深蓝底 ============ */
    .pe-msg-box.info {
      background: linear-gradient(135deg, #2563eb 0%, #3b82f6 100%);
      box-shadow: 0 10px 30px rgba(59, 130, 246, 0.5), 0 2px 8px rgba(0, 0, 0, 0.15);
    }
    .pe-msg-box.info .pe-msg-icon-wrap { color: #2563eb; }

    @keyframes peSlideIn {
      from { opacity: 0; transform: translateY(-16px) scale(0.96); }
      to   { opacity: 1; transform: translateY(0) scale(1); }
    }
    @keyframes peFadeOut {
      from { opacity: 1; transform: translateY(0) scale(1); }
      to   { opacity: 0; transform: translateY(-12px) scale(0.96); }
    }

    @media (max-width: 480px) {
      .pe-msg-box {
        min-width: auto;
        width: calc(100vw - 32px);
        font-size: 14px;
        padding: 12px 16px;
      }
    }
  `;
    document.head.appendChild(style);
}

function getContainer() {
    let container = document.getElementById('pe-message-container');
    if (!container) {
        container = document.createElement('div');
        container.id = 'pe-message-container';
        document.body.appendChild(container);
    }
    return container;
}

const Message = {
    config(options = {}) {
        const root = document.documentElement;
        if (typeof options.top === 'number') {
            root.style.setProperty('--pe-message-offset-top', `${options.top}px`);
        }
        if (typeof options.gap === 'number') {
            const c = document.getElementById('pe-message-container');
            if (c) c.style.gap = `${options.gap}px`;
        }
    },

    _create(type, content, duration = 3000) {
        const container = getContainer();
        const icons = { success: '✓', error: '✕', warning: '!', info: 'i' };

        const el = document.createElement('div');
        el.className = `pe-msg-box ${type}`;
        el.innerHTML = `
          <span class="pe-msg-icon-wrap">${icons[type] || icons.info}</span>
          <span class="pe-msg-content">${content}</span>
          <button class="pe-msg-close" aria-label="关闭">✕</button>
        `;
        container.appendChild(el);

        const closeBtn = el.querySelector('.pe-msg-close');
        closeBtn.addEventListener('click', () => {
            el.classList.add('hiding');
            el.addEventListener('animationend', () => el.remove(), { once: true });
        });

        if (duration && duration > 0) {
            setTimeout(() => {
                if (!el.isConnected) return;
                el.classList.add('hiding');
                el.addEventListener('animationend', () => el.remove(), { once: true });
            }, duration);
        }
        return el;
    },

    success(content, duration) { this._create('success', content, duration); },
    error(content, duration) { this._create('error', content, duration); },
    warning(content, duration) { this._create('warning', content, duration); },
    info(content, duration) { this._create('info', content, duration); }
};

export default Message;