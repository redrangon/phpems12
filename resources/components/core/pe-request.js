// components/core/pe-request.js

/**
 * 读取服务端下发的 XSRF-TOKEN Cookie。
 * 服务端仍会用 Session 内的 token 校验，Cookie 只是传输载体。
 */
export function getCsrfToken(cookieName = 'XSRF-TOKEN') {
    if (typeof window !== 'undefined' && window.Pe?.utils?.getCsrfToken) {
        return window.Pe.utils.getCsrfToken(cookieName);
    }
    if (typeof document === 'undefined' || !document.cookie) return '';
    const safeName = cookieName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const match = document.cookie.match(new RegExp('(?:^|;\\s*)' + safeName + '=([^;]*)'));
    return match ? decodeURIComponent(match[1]) : '';
}

export class PeRequest {
    /**
     * @param {Object} [config]
     * @param {string} [config.baseURL='']
     * @param {number} [config.timeout=15000]
     * @param {Object} [config.headers]
     * @param {Function} [config.onError] 统一错误回调，默认弹 Message.error
     * @param {Function} [config.getToken] 返回 token 的函数
     */
    constructor(config = {}) {
        this.baseURL = config.baseURL || '';
        this.timeout = config.timeout ?? 15000;
        this.headers = {
            'X-Requested-With': 'JSONHttpRequest',
            ...(config.headers || {}),
        };
        this.getToken = config.getToken || null;
        this.onError = config.onError || ((msg) => {throw new Error(msg)});

        // 拦截器
        this.requestInterceptors = [];
        this.responseInterceptors = [];
    }

    // ---------- 拦截器 ----------
    useRequestInterceptor(fn) {
        this.requestInterceptors.push(fn);
        return this;
    }
    useResponseInterceptor(fn) {
        this.responseInterceptors.push(fn);
        return this;
    }

    // ---------- 内部工具 ----------
    _buildUrl(url, params) {
        const full = /^https?:\/\//.test(url) ? url : `${this.baseURL}${url}`;
        if (!params || Object.keys(params).length === 0) return full;
        const qs = this._serialize(params);
        return full + (full.includes('?') ? '&' : '?') + qs;
    }

    _serialize(params) {
        const parts = [];
        const append = (key, val) => {
            if (val === undefined || val === null) return;
            if (Array.isArray(val)) {
                val.forEach((v) => append(`${key}[]`, v));
            } else if (typeof val === 'object') {
                Object.keys(val).forEach((k) => append(`${key}[${k}]`, val[k]));
            } else {
                parts.push(`${encodeURIComponent(key)}=${encodeURIComponent(val)}`);
            }
        };
        Object.keys(params).forEach((k) => append(k, params[k]));
        return parts.join('&');
    }

    _buildHeaders() {
        const headers = { ...this.headers };
        const token = this.getToken?.();
        if (token) headers['Authorization'] = `Bearer ${token}`;
        const csrf = getCsrfToken();
        if (csrf) headers['X-CSRF-Token'] = csrf;
        return headers;
    }

    // ---------- 核心请求 ----------
    /**
     * @param {string} url
     * @param {Object} [options]
     * @param {string} [options.method='POST']
     * @param {*} [options.body]
     * @param {Object} [options.params]
     * @param {number} [options.timeout]
     * @param {AbortSignal} [options.signal]
     * @param {boolean} [options.silent=false] 是否静默（不自动弹错误）
     * @param {boolean} [options.raw=false] 是否返回完整 result 而非 data
     * @param {'json'|'blob'} [options.responseType='json'] 响应类型；blob 直接返回文件流
     * @returns {Promise<*>}
     */
    async request(url, options = {}) {
        const {
            method = 'POST',
            body = null,
            params = {},
            timeout = this.timeout,
            signal,
            silent = false,
            raw = false,
            responseType = 'json',
        } = options;

        // 1. 请求拦截器
        let cfg = { url, options: { ...options, method, body, params } };
        for (const fn of this.requestInterceptors) {
            cfg = (await fn(cfg)) || cfg;
        }

        // 2. 组装 fetch
        const fullUrl = this._buildUrl(cfg.url, cfg.options.params);
        const headers = this._buildHeaders();
        const fetchOptions = {
            method: cfg.options.method,
            headers,
            signal,
        };

        if (cfg.options.body && cfg.options.method !== 'GET') {
            if (cfg.options.body instanceof FormData) {
                fetchOptions.body = cfg.options.body;
            } else {
                headers['Content-Type'] = 'application/json';
                fetchOptions.body = JSON.stringify(cfg.options.body);
            }
        }

        // 3. 超时控制
        const controller = new AbortController();
        const timer = setTimeout(() => controller.abort(), timeout);
        // 合并外部 signal（如果有）
        if (signal) {
            signal.addEventListener('abort', () => controller.abort(), { once: true });
        }
        fetchOptions.signal = controller.signal;

        let response;
        try {
            response = await fetch(fullUrl, fetchOptions);
        } catch (err) {
            clearTimeout(timer);
            if (err.name === 'AbortError') {
                const e = new PeRequestError('请求已取消或超时', 'ABORT');
                if (!silent) this.onError(e.message);
                throw e;
            }
            const e = new PeRequestError(err.message || '网络异常', 'NETWORK', err);
            if (!silent) this.onError(e.message);
            throw e;
        }
        clearTimeout(timer);

        // 4. 先解析响应体再判 HTTP 状态：接口现在会带真实状态码（400/401/403/500），
        //    必须先解开 JSON、跑完拦截器，否则 401 无法触发登录回跳。
        const contentType = (response.headers.get('Content-Type') || '').toLowerCase();
        const isJson = contentType.includes('json');

        // blob：非 JSON 响应按文件流处理
        if (responseType === 'blob' && !isJson) {
            if (response.ok) {
                try {
                    return await response.blob();
                } catch (err) {
                    const e = new PeRequestError('文件流读取失败', 'PARSE', err);
                    if (!silent) this.onError(e.message);
                    throw e;
                }
            }
            const e = new PeRequestError(`HTTP ${response.status}: ${response.statusText}`, 'HTTP', null, response.status);
            if (!silent) this.onError(e.message);
            throw e;
        }

        let result = null;
        if (isJson) {
            try {
                result = await response.json();
            } catch (err) {
                result = null;
            }
        }

        // 5. 业务体：先跑响应拦截器（手机端在此改跳手机登录），再判业务码
        if (result && typeof result === 'object') {
            for (const fn of this.responseInterceptors) {
                result = (await fn(result, response)) ?? result;
            }

            const code = Number(result.code);
            if (Number.isFinite(code) && code !== 200) {
                // 登录态失效：桌面端在这里跳登录，手机端由 Layout 拦截器改跳手机登录
                if (code === 401 || code === 301 || code === 302) {
                    this._redirectToLogin();
                    return;
                }

                const e = new PeRequestError(
                    result.message || result.error || '请求失败',
                    'BUSINESS',
                    result,
                    code
                );
                if (!silent) this.onError(e.message);
                throw e;
            }

            if (!response.ok) {
                const e = new PeRequestError(
                    result.message || result.error || `HTTP ${response.status}: ${response.statusText}`,
                    'HTTP',
                    result,
                    response.status
                );
                if (!silent) this.onError(e.message);
                throw e;
            }

            // blob 请求若拿到 JSON，说明服务端没有返回文件流
            if (responseType === 'blob') {
                const e = new PeRequestError('响应不是文件流', 'PARSE', result);
                if (!silent) this.onError(e.message);
                throw e;
            }

            return raw ? result : result.data;
        }

        // 6. 非 JSON 响应
        if (!response.ok) {
            const e = new PeRequestError(`HTTP ${response.status}: ${response.statusText}`, 'HTTP', null, response.status);
            if (!silent) this.onError(e.message);
            throw e;
        }

        const parseError = new PeRequestError('响应不是合法 JSON', 'PARSE', null, response.status);
        if (!silent) this.onError(parseError.message);
        throw parseError;
    }

    /**
     * 登录态失效统一跳登录页，并带上回跳地址（短时间内重复失败时不再携带，避免死循环）
     */
    _redirectToLogin() {
        try {
            const baseHref = document.querySelector('base')?.href || (window.location.origin + '/');
            const loginUrl = new URL('index.php/user/app/login', baseHref);
            const current = window.location.pathname + window.location.search;
            const key = 'pe.auth.redirect';
            let state = {};
            try { state = JSON.parse(window.sessionStorage.getItem(key) || '{}') || {}; } catch (e) { state = {}; }
            const fresh = state.target === current && Date.now() - Number(state.time || 0) < 60000;
            const count = fresh ? Number(state.count || 1) + 1 : 1;
            window.sessionStorage.setItem(key, JSON.stringify({target: current, time: Date.now(), count}));
            if (count <= 2) loginUrl.searchParams.set('redirect', current);
            window.location.href = loginUrl.href;
        } catch (e) {
            window.location.href = 'index.php/user/app/login';
        }
    }

    // ---------- 快捷方法 ----------
    get(url, params, options = {}) {
        return this.request(url, { ...options, method: 'GET', params });
    }
    post(url, body, options = {}) {
        return this.request(url, { ...options, method: 'POST', body });
    }
    put(url, body, options = {}) {
        return this.request(url, { ...options, method: 'PUT', body });
    }
    delete(url, params, options = {}) {
        return this.request(url, { ...options, method: 'DELETE', params });
    }
}

/** 统一错误类型，方便调用方 instanceof 判断 */
export class PeRequestError extends Error {
    constructor(message, type, raw, code) {
        super(message);
        this.name = 'PeRequestError';
        this.type = type;   // NETWORK | HTTP | PARSE | BUSINESS | ABORT
        this.raw = raw;     // 原始响应/业务体
        this.code = code;   // HTTP 状态码或业务 code
    }
}

// 默认单例
const request = new PeRequest();
export default request;