// components/core/pe-dom.js
// Pe.dom：DOM 时序与组件加载工具
// 依赖：window.Pe（由 pe-core.js 提供）
//
// 路径约定：
//   组件放在统一目录下，文件名 = 自定义元素名，如 pe-table.js → pe-table
//   基础目录通过 Pe.dom.componentBase 配置，默认 '/compe12/resources/components/base/'
//
// 提供：
//   Pe.dom.componentBase                         - 组件基础目录（可读写）
//   Pe.dom.ready(init)                           - DOM 就绪后执行
//   Pe.dom.whenDefined(names)                    - 等自定义元素注册
//   Pe.dom.readyWithComponents(names, init)      - ready + whenDefined
//   Pe.dom.load(names)                           - 批量动态 import
//   Pe.dom.bootstrap(names, init)                - load + readyWithComponents
//   Pe.dom.on(target, type, handler, options)    - 绑定事件，返回解绑函数

window.Pe = window.Pe || {};

window.Pe.dom = {
    /**
     * 组件模块的基础目录。PHP 可以在页面里覆盖：
     *   <script>window.PeConfig = { componentBase: '/compe12/resources/components/base/' };</script>
     * 或在 main.js 里直接赋值：Pe.dom.componentBase = '...';
     */
    componentBase: '../base/pe-',

    /**
     * 把组件名解析为完整 URL。
     * - 已是绝对路径（以 / 或 http(s):// 开头）→ 原样返回
     * - 已带 .js 后缀 → 只拼目录
     * - 普通名字 → 拼目录 + 名字 + '.js'
     *
     * @param {string} name
     * @returns {string}
     */
    resolveUrl(name) {
        if (/^https?:\/\//.test(name) || name.startsWith('/')) return name;
        const file = name.endsWith('.js') ? name : `${name}.js`;
        return this.componentBase + file;
    },

    /**
     * DOM 就绪后执行 init，只执行一次。
     * 如果脚本执行时 DOM 已经就绪，立即执行。
     *
     * @param {Function} init
     * @returns {Function} 返回 init 本身
     */
    ready(init) {
        if (typeof init !== 'function') {
            throw new TypeError('[Pe.dom.ready] init 必须是函数');
        }

        if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', init, { once: true });
        } else {
            document.documentElement.classList.remove('pe-booting');
            init();
        }

        return init;
    },

    /**
     * 等一组自定义元素注册完成。
     *
     * @param {string|string[]} names 自定义元素名
     * @returns {Promise<void>}
     */
    whenDefined(names) {
        const list = Array.isArray(names) ? names : [names];
        return Promise.all(list.map((n) => customElements.whenDefined('pe-' + n)));
    },

    /**
     * ready + whenDefined 组合。
     *
     * @param {string|string[]} names
     * @param {Function} init
     */
    readyWithComponents(names, init) {
        this.ready(async () => {
            await this.whenDefined(names);
            await init();
        });
    },

    /**
     * 批量动态 import 组件模块。
     * 传入组件名即可，URL 由 resolveUrl 拼接。
     *
     * @param {string|string[]} names
     * @returns {Promise<void>}
     */
    async load(names) {
        const list = Array.isArray(names) ? names : [names];
        await Promise.all(list.map((n) => import(this.resolveUrl(n))));
    },

    /**
     * 一站式：批量加载组件 → 等注册 → 等 DOM → 执行 init。
     *
     * @param {string|string[]} names 组件名数组，如 ['pe-table','pe-pagination']
     * @param {Function} init
     */
    async bootstrap(names, init) {
        const list = Array.isArray(names) ? names : [names];

        try {
            await this.load(list);
        } catch (err) {
            console.error('[Pe.dom.bootstrap] 组件加载失败:', err);
            // 加载失败也执行 init，避免整个页面卡死
            this.ready(init);
            return;
        }

        this.readyWithComponents(list, init);
    },

    /**
     * 绑定事件，返回解绑函数。
     *
     * @param {EventTarget} target
     * @param {string} type
     * @param {Function} handler
     * @param {object|boolean} [options]
     * @returns {Function} 解绑函数
     */
    on(target, type, handler, options) {
        target.addEventListener(type, handler, options);
        return () => target.removeEventListener(type, handler, options);
    },
};