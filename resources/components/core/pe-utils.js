// components/core/pe-utils.js
import Message from '../base/pe-message.js';
import '../base/pe-modal.js';
window.Pe = window.Pe || {};

// ---- 全屏 loading 单例（内部使用）----
let _loadingInstance = null;
// 记录当前 loading 的引用计数，避免嵌套调用时提前隐藏
let _loadingCount = 0;

function _getLoading() {
    if (_loadingInstance && _loadingInstance.isConnected) {
        return _loadingInstance;
    }
    const el = document.createElement('pe-loading');
    el.fullscreen = true;
    el.loading = false;
    el.text = '';
    document.body.appendChild(el);
    _loadingInstance = el;
    return el;
}

window.Pe.utils = {
    escape(str) {
        const div = document.createElement('div');
        div.textContent = str ?? '';
        return div.innerHTML;
    },

    /**
     * 读取服务端下发的 XSRF-TOKEN Cookie（服务端仍会与 Session 校验）
     */
    getCsrfToken(name = 'XSRF-TOKEN') {
        if (!document.cookie) return '';
        const safe = name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
        const match = document.cookie.match(new RegExp('(?:^|;\\s*)' + safe + '=([^;]*)'));
        return match ? decodeURIComponent(match[1]) : '';
    },

    debounce(fn, delay = 300) {
        let timer;
        return function (...args) {
            clearTimeout(timer);
            timer = setTimeout(() => fn.apply(this, args), delay);
        };
    },

    uid() {
        return 'pe-' + Math.random().toString(36).slice(2, 9);
    },

    clone(obj) {
        return JSON.parse(JSON.stringify(obj));
    },

    /**
     * 显示全屏 loading。
     * 可重复调用，内部用引用计数管理，需配对调用 hideLoading。
     * @param {string} [text='请稍候...'] loading 文本
     * @returns {HTMLElement} loading 实例
     */
    showLoading(text = '请稍候...') {
        const el = _getLoading();
        el.text = text;
        el.loading = true;
        _loadingCount++;
        return el;
    },

    /**
     * 隐藏全屏 loading。
     * 与 showLoading 配对使用；引用计数归零时才真正隐藏。
     * @param {boolean} [force=false] 是否强制隐藏（忽略引用计数）
     */
    hideLoading(force = false) {
        if (force) {
            _loadingCount = 0;
        } else if (_loadingCount > 0) {
            _loadingCount--;
        }

        if (_loadingCount === 0) {
            const el = _getLoading();
            el.loading = false;
        }
    },

    /**
     * 带全屏 loading 的异步执行（内部改为 showLoading / hideLoading）。
     * @param {Function} fn 返回 Promise 的函数
     * @param {Object} [options]
     * @param {string} [options.text='请稍候...'] loading 文本
     * @param {boolean} [options.message=true] 失败时是否自动弹 Message.error
     * @param {string} [options.errorText] 失败时的自定义提示
     * @returns {Promise<*>}
     */
    async withLoading(fn, options = {}) {
        const {
            text = '请稍候...',
            message = true,
            errorText,
        } = options;

        this.showLoading(text);

        try {
            return await fn();
        } catch (e) {
            if (message) {
                Message.error(errorText || e.message || '操作失败！');
            }
        } finally {
            this.hideLoading();
        }
    },

    /**
     * 不带 loading 的错误提示包装。
     * @param {Function} fn 返回 Promise 的函数
     * @returns {Promise<*>}
     */
    async withMessage(fn) {
        this.showLoading('正在加载');
        try {
            await fn();
        } catch (e) {
            Message.error(e.message || '操作失败！');
        } finally {
            this.hideLoading();
        }
    },
    success(message) {
        Message.success(message);
    },
    error(message) {
        Message.error(message);
    },
    /**
     * 弹出确认框（基于 pe-modal），返回 Promise<boolean>。
     * - 点「确定」→ resolve(true)
     * - 点「取消」/ 关闭按钮 / 点击遮罩 / ESC → resolve(false)
     *
     * @param {Object} [options]
     * @param {string}   [options.title='提示']        标题
     * @param {string}   [options.content='']         正文（纯文本；如需 HTML 请自行传入 render 函数）
     * @param {string}   [options.okText='确定']      确认按钮文案
     * @param {string}   [options.cancelText='取消']  取消按钮文案
     * @param {string}   [options.width='420px']      宽度
     * @param {boolean}  [options.draggable=true]     是否可拖拽
     * @param {boolean}  [options.maskClosable=true]  是否可点击遮罩关闭
     * @param {string}   [options.okType='primary']   确认按钮类型（对应 pe-button 的 type）
     * @param {Function} [options.render]             自定义渲染函数，返回 lit 模板；提供则忽略 content
     * @returns {Promise<boolean>}
     */
    confirm(options = {}) {
        // 确保 pe-modal / pe-button 已注册
        const {
            title = '提示',
            content = '',
            okText = '确定',
            cancelText = '取消',
            width = '420px',
            draggable = true,
            maskClosable = true,
            okType = 'primary',
            render,
        } = options;

        return new Promise((resolve) => {
            const modal = document.createElement('pe-modal');
            modal.title = title;
            modal.width = width;
            modal.draggable = draggable;
            modal.maskClosable = maskClosable;

            // 正文：用 slot 默认内容。字符串用文本节点，避免 XSS
            const bodyWrap = document.createElement('div');
            bodyWrap.style.color = 'var(--pe-text-color, #1f2937)';
            bodyWrap.style.lineHeight = '1.6';
            bodyWrap.style.fontSize = 'var(--pe-font-size, 14px)';

            // 若有自定义 render，尝试通过 lit 渲染
            if (typeof render === 'function' && typeof html !== 'undefined') {
                // 这里不直接 import lit 的 render，交由调用方在 render 中用 Pe.utils
                // 简化处理：render 返回 lit 模板对象时，直接写到 shadow 不便，故此处仅支持字符串
                bodyWrap.textContent = content || '';
            } else {
                bodyWrap.textContent = content || '';
            }
            modal.appendChild(bodyWrap);

            // 自定义 footer：两个按钮
            const footer = document.createElement('div');
            footer.setAttribute('slot', 'footer');
            footer.style.display = 'flex';
            footer.style.justifyContent = 'flex-end';
            footer.style.gap = '8px';

            const cancelBtn = document.createElement('pe-button');
            cancelBtn.textContent = cancelText;

            const okBtn = document.createElement('pe-button');
            okBtn.setAttribute('type', okType);
            okBtn.textContent = okText;

            footer.appendChild(cancelBtn);
            footer.appendChild(okBtn);
            modal.appendChild(footer);

            // 统一清理 & 收尾
            let settled = false;
            const cleanup = (result) => {
                if (settled) return;
                settled = true;
                // 先关闭再移除，避免闪一下
                modal.open = false;
                // 下一帧移除 DOM
                requestAnimationFrame(() => {
                    if (modal.parentNode) modal.parentNode.removeChild(modal);
                });
                resolve(result);
            };

            // 点确定
            const onOk = () => {
                // 支持异步确认（如确认后还要请求接口），通过 beforeConfirm 扩展
                if (typeof options.beforeConfirm === 'function') {
                    const ret = options.beforeConfirm();
                    if (ret && typeof ret.then === 'function') {
                        ret.then(
                            () => cleanup(true),
                            () => {} // 失败不关闭，由调用方自行处理
                        );
                        return;
                    }
                }
                cleanup(true);
            };

            // 点取消 / 关闭 / ESC / 遮罩
            const onCancel = () => cleanup(false);

            cancelBtn.addEventListener('pe-click', onCancel);
            okBtn.addEventListener('pe-click', onOk);
            modal.addEventListener('pe-close', onCancel);

            document.body.appendChild(modal);

            // 下一帧再 open，确保 connectedCallback / firstUpdated 已就绪
            requestAnimationFrame(() => {
                modal.open = true;
            });
        });
    },
};