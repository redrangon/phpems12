// components/base/pe-form.js
//
// 表单容器。所有校验集中在这里。
//
// 规则语法与 PHP Validator 对齐：
//   required | nullable | email | phone | url | numeric | integer | string | boolean | array
//   min:n | max:n | in:a,b,c | not_in:a,b,c
//
// 前端跳过的规则（交给 PHP）：
//   regex | unique | exists | active_url | confirmed
//
// 自定义规则：Pe.validator.extend('ruleName', fn)
//
// 事件：
//   pe-submit       校验通过，detail 为 values
//   pe-submit-error 校验失败，detail 为 { errors, values }
//   pe-reset        重置

import {html, css} from 'lit';

class PeForm extends Pe.LitElement {
    static properties = {
        labelWidth: {type: String, attribute: 'label-width'},
        labelPosition: {type: String, attribute: 'label-position'},
        disabled: {type: Boolean, reflect: true},
        submitBar: {type: Boolean, attribute: 'submit-bar'},
        scrollToError: {type: Boolean, attribute: 'scroll-to-error'},
    };

    static styles = css`
        :host {
            display: block;
        }

        form {
            display: flex;
            flex-direction: column;
            gap: var(--pe-spacing-lg, 16px);
        }

        .pe-form-actions {
            display: flex;
            gap: var(--pe-spacing-sm, 8px);
            justify-content: flex-end;
            padding-top: var(--pe-spacing-md, 12px);
            border-top: 1px solid var(--pe-border-color, #e5e7eb);
        }
    `;

    constructor() {
        super();
        this.labelWidth = '80px';
        this.labelPosition = 'right';
        this.disabled = false;
        this.submitBar = false;
        this.scrollToError = true;
    }

    // ==================== 字段 ====================

    get _fields() {
        return Array.from(this.querySelectorAll('[name]'));
    }

    get fieldNames() {
        return this._fields
            .map((f) => f.getAttribute('name'))
            .filter(Boolean);
    }

    getField(name) {
        return this.querySelector(`[name="${name}"]`);
    }

    _getValue(field) {
        if (typeof field.getValue === 'function') {
            return field.getValue();
        }
        return field.value !== undefined ? field.value : '';
    }

    _setError(field, message) {
        if ('errorMessage' in field) {
            field.errorMessage = message || '';
        } else if ('error' in field) {
            field.error = message || '';
        } else {
            if (message) field.setAttribute('error-message', message);
            else field.removeAttribute('error-message');
        }
    }

    _setPath(obj, path, value) {
        // 支持 a.b、a[b]、a[] 写法，按需简化
        const keys = path.replace(/\[(\w*)\]/g, '.$1').split('.').filter(Boolean);
        let cur = obj;
        for (let i = 0; i < keys.length - 1; i++) {
            const k = keys[i];
            if (cur[k] == null) cur[k] = /^\d+$/.test(keys[i + 1]) ? [] : {};
            cur = cur[k];
        }
        cur[keys[keys.length - 1]] = value;
    }

    _getPath(obj, path) {
        const keys = path.replace(/\[(\w*)\]/g, '.$1').split('.').filter(Boolean);
        return keys.reduce((acc, k) => (acc == null ? undefined : acc[k]), obj);
    }

    // ==================== 规则解析 ====================

    /**
     * 取字段规则，统一转成数组。
     * 支持：
     *   - string: 'required|email|min:6'
     *   - array:  ['required', 'email', { min: 6, message: '...' }]
     *   - object: { required: true, email: true, min: 6 }
     */
    _getRules(field) {
        const raw = field.rules;

        if (!raw) {
            const rules = [];
            if (field.hasAttribute('required')) rules.push('required');
            if (field.hasAttribute('email')) rules.push('email');
            return rules;
        }

        if (typeof raw === 'string') {
            return raw.split('|').map((s) => s.trim()).filter(Boolean);
        }

        if (Array.isArray(raw)) {
            return raw;
        }

        if (typeof raw === 'object') {
            const result = [];
            for (const [name, value] of Object.entries(raw)) {
                if (value === false || value === null || value === undefined) continue;
                if (value === true) {
                    result.push(name);
                } else if (typeof value === 'object' && value.message) {
                    result.push({[name]: value.value, message: value.message});
                } else {
                    result.push(`${name}:${value}`);
                }
            }
            return result;
        }

        return [];
    }

    // ==================== 校验 ====================

    async validateField(name) {
        const field = this.getField(name);
        if (!field) return {valid: true, message: '', name};

        const value = this._getValue(field);
        const rules = this._getRules(field);

        for (const rule of rules) {
            const {ruleName, params, message} = this._parseRule(rule);
            if (!ruleName) continue;

            if (ruleName === 'nullable') continue;

            if (this._isServerOnlyRule(ruleName)) {
                // 静默跳过（正则、查库类规则交给后端）
                continue;
            }

            if (ruleName !== 'required' && this._isEmpty(value)) {
                continue;
            }

            const result = await this._runRule(ruleName, value, params, field);
            if (!result.valid) {
                const msg = message || result.message || this._defaultMessage(ruleName, params);
                this._setError(field, msg);
                return {valid: false, message: msg, name};
            }
        }

        this._setError(field, '');
        return {valid: true, message: '', name};
    }

    async validate() {
        const names = this.fieldNames;
        const results = await Promise.all(names.map((n) => this.validateField(n)));
        const errors = results.filter((r) => !r.valid);
        const valid = errors.length === 0;

        if (!valid && this.scrollToError) {
            const first = errors[0];
            const field = this.getField(first.name);
            if (field && typeof field.scrollIntoView === 'function') {
                field.scrollIntoView({behavior: 'smooth', block: 'center'});
            }
        }

        return {valid, errors};
    }

    clearValidate(name) {
        if (name) {
            const field = this.getField(name);
            if (field) this._setError(field, '');
            return;
        }
        this._fields.forEach((f) => this._setError(f, ''));
    }

    // ==================== 规则执行 ====================

    _parseRule(rule) {
        if (typeof rule === 'object' && rule !== null) {
            const keys = Object.keys(rule);
            if (keys.length === 0) return {ruleName: null, params: [], message: ''};

            if (keys.includes('message')) {
                const ruleName = keys.find((k) => k !== 'message');
                const params = [String(rule[ruleName])];
                return {ruleName, params, message: rule.message};
            }

            const ruleName = keys[0];
            return {ruleName, params: [String(rule[ruleName])], message: ''};
        }

        const str = String(rule).trim();
        if (!str) return {ruleName: null, params: [], message: ''};

        if (str.includes(':')) {
            const [ruleName, paramStr] = str.split(':', 2);
            const params = paramStr.split(',').map((s) => s.trim());
            return {ruleName, params, message: ''};
        }

        return {ruleName: str, params: [], message: ''};
    }

    _isServerOnlyRule(ruleName) {
        return ['regex', 'unique', 'exists', 'active_url', 'confirmed'].includes(ruleName);
    }

    async _runRule(ruleName, value, params, field) {
        switch (ruleName) {
            case 'required':
                return this._isEmpty(value)
                    ? {valid: false, message: '此项为必填项'}
                    : {valid: true};

            case 'email':
                return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(String(value))
                    ? {valid: true}
                    : {valid: false, message: '邮箱格式不正确'};

            case 'phone':
                return /^1[3-9]\d{9}$/.test(String(value))
                    ? {valid: true}
                    : {valid: false, message: '手机号格式不正确'};

            case 'url':
                return /^https?:\/\/.+/.test(String(value))
                    ? {valid: true}
                    : {valid: false, message: 'URL 格式不正确'};

            case 'numeric':
                return !Number.isNaN(Number(value))
                    ? {valid: true}
                    : {valid: false, message: '必须是数字'};

            case 'integer':
                return /^-?\d+$/.test(String(value))
                    ? {valid: true}
                    : {valid: false, message: '必须是整数'};

            case 'string':
                return typeof value === 'string'
                    ? {valid: true}
                    : {valid: false, message: '必须是字符串'};

            case 'boolean':
                return [true, false, 0, 1, '0', '1'].includes(value)
                    ? {valid: true}
                    : {valid: false, message: '必须是布尔值'};

            case 'array':
                return Array.isArray(value)
                    ? {valid: true}
                    : {valid: false, message: '必须是数组'};

            case 'min': {
                const min = Number(params[0]);
                const len = Array.isArray(value)
                    ? value.length
                    : typeof value === 'number'
                        ? value
                        : String(value).length;
                return len >= min
                    ? {valid: true}
                    : {
                        valid: false,
                        message:
                            typeof value === 'number'
                                ? `不能小于 ${min}`
                                : `长度不能少于 ${min}`,
                    };
            }

            case 'max': {
                const max = Number(params[0]);
                const len = Array.isArray(value)
                    ? value.length
                    : typeof value === 'number'
                        ? value
                        : String(value).length;
                return len <= max
                    ? {valid: true}
                    : {
                        valid: false,
                        message:
                            typeof value === 'number'
                                ? `不能大于 ${max}`
                                : `长度不能超过 ${max}`,
                    };
            }

            case 'in':
                return params.includes(String(value))
                    ? {valid: true}
                    : {valid: false, message: '值不在允许范围内'};

            case 'not_in':
                return !params.includes(String(value))
                    ? {valid: true}
                    : {valid: false, message: '值不允许使用'};

            default:
                if (window.Pe.validator && window.Pe.validator.has(ruleName)) {
                    return await window.Pe.validator.run(ruleName, value, params, field);
                }
                console.warn(`[pe-form] 未知规则 "${ruleName}"，跳过`);
                return {valid: true};
        }
    }

    _isEmpty(value) {
        if (value === null || value === undefined) return true;
        if (typeof value === 'string') return value.trim() === '';
        if (Array.isArray(value)) return value.length === 0;
        return false;
    }

    _defaultMessage(ruleName, params) {
        const map = {
            required: '此项为必填项',
            email: '邮箱格式不正确',
            phone: '手机号格式不正确',
            url: 'URL 格式不正确',
            numeric: '必须是数字',
            integer: '必须是整数',
            string: '必须是字符串',
            boolean: '必须是布尔值',
            array: '必须是数组',
            min: `长度不能少于 ${params[0]}`,
            max: `长度不能超过 ${params[0]}`,
            in: '值不在允许范围内',
            not_in: '值不允许使用',
        };
        return map[ruleName] || '校验失败';
    }

    // ==================== 值 ====================

    getValues() {
        const values = {};
        this._fields.forEach((field) => {
            const name = field.getAttribute('name');
            if (!name) return;
            this._setPath(values, name, this._getValue(field));
        });
        return values;
    }

    setValues(values) {
        this._fields.forEach((field) => {
            const name = field.getAttribute('name');
            if (!name) return;
            const v = this._getPath(values, name);
            if (v !== undefined) {
                if (typeof field.setValue === 'function') field.setValue(v);
                else field.value = v;
            }
        });
    }

    // ==================== 提交 / 重置 ====================

    async handleSubmit(e) {
        e.preventDefault();
        if (this.disabled) return;

        const {valid, errors} = await this.validate();
        const values = this.getValues();

        if (!valid) {
            Pe.emit(this, 'pe-submit-error', {errors, values});
            return;
        }

        Pe.emit(this, 'pe-submit', values);
    }

    reset() {
        this._fields.forEach((field) => {
            field.value = '';
            this._setError(field, '');
        });
        Pe.emit(this, 'pe-reset');
    }

    render() {
        return html`
            <form @submit=${this.handleSubmit} novalidate>
                <slot></slot>
                ${this.submitBar
            ? html`
                            <div class="pe-form-actions">
                                <slot name="actions">
                                    <pe-button type="primary" native-type="submit">提交</pe-button>
                                    <pe-button @pe-click=${this.reset}>重置</pe-button>
                                </slot>
                            </div>
                        `
            : ''}
            </form>
        `;
    }
}

Pe.define('pe-form', PeForm);