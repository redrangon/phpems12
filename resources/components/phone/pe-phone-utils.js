// components/phone/pe-phone-utils.js
// 手机端专用提示、加载与通用请求工具。

import './pe-phone-sheet.js';
import http from '../core/pe-request.js';

const STYLE_ID = 'pe-phone-utils-style';

if (!document.getElementById(STYLE_ID)) {
    const style = document.createElement('style');
    style.id = STYLE_ID;
    style.textContent = `
        .pe-phone-toast {
            position: fixed;
            z-index: 9999;
            top: 50%;
            left: 50%;
            display: flex;
            align-items: flex-start;
            gap: 8px;
            width: max-content;
            max-width: calc(100vw - 48px);
            padding: 12px 16px;
            transform: translate(-50%, -50%);
            border-radius: 10px;
            background: rgba(17, 24, 39, 0.92);
            box-shadow: 0 8px 28px rgba(15, 23, 42, 0.24);
            color: #fff;
            font-size: 16px;
            line-height: 1.5;
            text-align: left;
            pointer-events: none;
            animation: pePhoneToastIn 0.18s ease-out;
        }

        .pe-phone-toast__icon {
            flex: 0 0 auto;
            width: 20px;
            height: 20px;
            margin-top: 1px;
            border-radius: 50%;
            background: rgba(255, 255, 255, 0.18);
            font-size: 13px;
            font-weight: 600;
            line-height: 20px;
            text-align: center;
        }

        .pe-phone-toast__text {
            flex: 1;
            min-width: 0;
            word-break: break-word;
        }

        .pe-phone-toast--success { background: #065f46; }
        .pe-phone-toast--error { background: #991b1b; }
        .pe-phone-toast--warning { background: #92400e; }
        .pe-phone-toast--info { background: #1e3a8a; }

        .pe-phone-toast[hidden] {
            display: none;
        }

        .pe-phone-loading {
            position: fixed;
            z-index: 9998;
            inset: 0;
            display: flex;
            align-items: center;
            justify-content: center;
            background: rgba(15, 23, 42, 0.28);
        }

        .pe-phone-loading[hidden] {
            display: none;
        }

        .pe-phone-loading__card {
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 12px;
            min-width: 140px;
            max-width: calc(100vw - 64px);
            padding: 18px 24px;
            border-radius: 12px;
            background: #fff;
            box-shadow: 0 10px 32px rgba(15, 23, 42, 0.18);
            color: #374151;
            font-size: 16px;
            line-height: 1.5;
            text-align: center;
        }

        .pe-phone-loading__spinner {
            width: 22px;
            height: 22px;
            border: 2px solid #0f766e;
            border-right-color: transparent;
            border-radius: 50%;
            animation: pePhoneLoadingSpin 0.8s linear infinite;
        }

        .pe-phone-confirm {
            --pe-phone-sheet-max-width: 440px;
            --pe-phone-sheet-border: #eef0f3;
        }

        .pe-phone-confirm__message {
            margin: 6px 4px 16px;
            color: #374151;
            font-size: 16px;
            line-height: 1.65;
            text-align: center;
            word-break: break-word;
        }

        .pe-phone-confirm__actions {
            display: flex;
            align-items: center;
            gap: 10px;
            width: 100%;
        }

        .pe-phone-confirm__btn {
            flex: 1 1 0;
            min-width: 0;
            height: 46px;
            padding: 0 14px;
            border: 1px solid transparent;
            border-radius: 10px;
            font: inherit;
            font-size: 16px;
            font-weight: 500;
            line-height: 44px;
            cursor: pointer;
            -webkit-tap-highlight-color: transparent;
        }

        .pe-phone-confirm__cancel {
            border-color: #d1d5db;
            background: #fff;
            color: #4b5563;
        }

        .pe-phone-confirm__cancel:active {
            background: #f9fafb;
        }

        .pe-phone-confirm__ok {
            border-color: var(--phone-green, #0f766e);
            background: var(--phone-green, #0f766e);
            color: #fff;
        }

        .pe-phone-confirm__ok:active {
            filter: brightness(0.94);
        }

        .pe-phone-confirm__btn:focus-visible {
            outline: 2px solid rgba(15, 118, 110, 0.35);
            outline-offset: 2px;
        }

        @keyframes pePhoneToastIn {
            from { opacity: 0; transform: translate(-50%, calc(-50% + 8px)) scale(0.96); }
            to { opacity: 1; transform: translate(-50%, -50%) scale(1); }
        }

        @keyframes pePhoneLoadingSpin {
            to { transform: rotate(360deg); }
        }
    `;
    document.head.appendChild(style);
}

function createElement(className) {
    const el = document.createElement('div');
    el.className = className;
    return el;
}

let toastEl = null;
let toastTimer = null;

function ensureToast() {
    if (toastEl && toastEl.isConnected) return toastEl;
    toastEl = createElement('pe-phone-toast');
    toastEl.setAttribute('role', 'status');
    toastEl.setAttribute('aria-live', 'polite');
    toastEl.hidden = true;
    document.body.appendChild(toastEl);
    return toastEl;
}

function showToast(message, type = 'default', duration = 2200) {
    const el = ensureToast();
    const iconMap = {success: '✓', error: '✕', warning: '!', info: 'i'};
    const icon = iconMap[type] || '';
    el.className = 'pe-phone-toast' + (type !== 'default' ? ' pe-phone-toast--' + type : '');
    el.innerHTML = '';
    if (icon) {
        const iconEl = createElement('span');
        iconEl.className = 'pe-phone-toast__icon';
        iconEl.textContent = icon;
        el.appendChild(iconEl);
    }
    const textEl = createElement('span');
    textEl.className = 'pe-phone-toast__text';
    textEl.textContent = String(message || '');
    el.appendChild(textEl);
    el.hidden = false;

    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () {
        if (toastEl) toastEl.hidden = true;
    }, Math.max(0, Number(duration) || 0));
    return el;
}

const toast = function (message, options = {}) {
    const type = typeof options === 'string' ? options : (options.type || 'default');
    const duration = typeof options === 'string' ? 2200 : (options.duration ?? 2200);
    return showToast(message, type, duration);
};

toast.show = toast;
toast.success = (message, duration) => showToast(message, 'success', duration);
toast.error = (message, duration) => showToast(message, 'error', duration);
toast.warning = (message, duration) => showToast(message, 'warning', duration);
toast.info = (message, duration) => showToast(message, 'info', duration);
toast.hide = function () {
    clearTimeout(toastTimer);
    if (toastEl) toastEl.hidden = true;
};

let loadingEl = null;
let loadingCount = 0;
let loadingTimer = null;

function ensureLoading() {
    if (loadingEl && loadingEl.isConnected) return loadingEl;
    loadingEl = createElement('pe-phone-loading');
    loadingEl.setAttribute('role', 'status');
    loadingEl.setAttribute('aria-live', 'polite');
    const card = createElement('div');
    card.className = 'pe-phone-loading__card';
    const spinner = createElement('span');
    spinner.className = 'pe-phone-loading__spinner';
    const textEl = createElement('span');
    textEl.className = 'pe-phone-loading__text';
    card.appendChild(spinner);
    card.appendChild(textEl);
    loadingEl.appendChild(card);
    loadingEl.hidden = true;
    document.body.appendChild(loadingEl);
    return loadingEl;
}

function showLoading(text = '加载中...') {
    const el = ensureLoading();
    const textEl = el.querySelector('.pe-phone-loading__text');
    if (textEl) textEl.textContent = String(text || '');
    loadingCount++;
    clearTimeout(loadingTimer);
    // 延迟 120ms 出现，避免快速请求时闪烁
    loadingTimer = setTimeout(function () {
        if (loadingCount > 0) el.hidden = false;
    }, 120);
    return el;
}

function hideLoading(force = false) {
    loadingCount = force ? 0 : Math.max(0, loadingCount - 1);
    if (loadingCount > 0) return;
    clearTimeout(loadingTimer);
    if (loadingEl) loadingEl.hidden = true;
}

const loading = function (text) {
    return showLoading(text);
};

loading.show = showLoading;
loading.hide = hideLoading;
loading.withLoading = async function (fn, text = '加载中...') {
    showLoading(text);
    try {
        return await fn();
    } finally {
        hideLoading();
    }
};

let confirmEl = null;
let confirmResolve = null;
let confirmMessageEl = null;
let confirmCancelBtn = null;
let confirmOkBtn = null;

function settleConfirm(value) {
    const resolve = confirmResolve;
    confirmResolve = null;
    if (confirmEl && confirmEl.open) {
        confirmEl.open = false;
    }
    if (resolve) resolve(value);
}

function ensureConfirm() {
    if (confirmEl && confirmEl.isConnected) return confirmEl;

    confirmEl = document.createElement('pe-phone-sheet');
    confirmEl.className = 'pe-phone-confirm';
    confirmEl.height = 'auto';
    confirmEl.showClose = false;
    confirmEl.maskClosable = true;

    confirmMessageEl = createElement('div');
    confirmMessageEl.className = 'pe-phone-confirm__message';

    const actions = createElement('div');
    actions.className = 'pe-phone-confirm__actions';
    actions.setAttribute('slot', 'footer');

    confirmCancelBtn = document.createElement('button');
    confirmCancelBtn.type = 'button';
    confirmCancelBtn.className = 'pe-phone-confirm__btn pe-phone-confirm__cancel';

    confirmOkBtn = document.createElement('button');
    confirmOkBtn.type = 'button';
    confirmOkBtn.className = 'pe-phone-confirm__btn pe-phone-confirm__ok';

    actions.appendChild(confirmCancelBtn);
    actions.appendChild(confirmOkBtn);
    confirmEl.appendChild(confirmMessageEl);
    confirmEl.appendChild(actions);
    document.body.appendChild(confirmEl);

    confirmEl.addEventListener('pe-close', function () {
        if (confirmResolve) {
            const resolve = confirmResolve;
            confirmResolve = null;
            resolve(false);
        }
    });
    confirmCancelBtn.addEventListener('click', function () {
        settleConfirm(false);
    });
    confirmOkBtn.addEventListener('click', function () {
        settleConfirm(true);
    });

    return confirmEl;
}

const confirm = function (message, options = {}) {
    if (message && typeof message === 'object') {
        options = message;
        message = options.message || options.content || '';
    }

    if (confirmResolve) {
        const previousResolve = confirmResolve;
        confirmResolve = null;
        previousResolve(false);
    }

    const el = ensureConfirm();
    const title = options.title || '提示';
    const confirmText = options.confirmText || options.okText || '确定';
    const cancelText = options.cancelText || '取消';

    el.title = String(title);
    el.maskClosable = options.maskClosable !== false;
    confirmMessageEl.textContent = String(message || '');
    confirmCancelBtn.textContent = String(cancelText);
    confirmOkBtn.textContent = String(confirmText);

    return new Promise(function (resolve) {
        confirmResolve = resolve;
        el.open = true;
    });
};

confirm.close = function () {
    settleConfirm(false);
};

const userStatusTextMap = {0: '未实名', 1: '审核中', 2: '审核驳回', 3: '已实名'};

const phoneUtils = {
    toast,
    loading,
    confirm,
    request(url, data = {}) {
        return http.post(url, data);
    },
    upload(url, file, fields = {}) {
        const formData = new FormData();
        Object.keys(fields).forEach(function (key) {
            formData.append(key, fields[key]);
        });
        formData.append('file', file);
        return http.post(url, formData);
    },
    text(value, fallback) {
        return value === undefined || value === null || value === ''
            ? (fallback || '')
            : String(value);
    },
    userStatusText(status) {
        return userStatusTextMap[Number(status)] || '未知状态';
    },
    openSheet(id) {
        const sheet = document.getElementById(id);
        if (!sheet) return null;
        if ('open' in sheet) {
            sheet.open = true;
        } else {
            sheet.hidden = false;
        }
        return sheet;
    },
    closeSheet(id) {
        const sheet = document.getElementById(id);
        if (!sheet) return null;
        if ('open' in sheet) {
            sheet.open = false;
        } else {
            sheet.hidden = true;
        }
        return sheet;
    },
    fail(error) {
        return toast.error((error && error.message) || '操作失败');
    },
    hide() {
        toast.hide();
        hideLoading(true);
        confirm.close();
    },
};

if (typeof window !== 'undefined') {
    window.Phone = phoneUtils;
}

export {toast, loading, confirm};
export default phoneUtils;
