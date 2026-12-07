// components/layout/pe-grid.js
// 栅格系统：pe-grid（容器） + pe-row（行） + pe-col（列）
//
// pe-row 支持：
//   @prop {Number|String} gutter   - 列间距（px），默认 0。支持「水平 垂直」如 "16 12"；
//                                    单数值时水平与垂直间距相同。
//   @prop {String}  justify       - 水平对齐：start | center | end | space-between | space-around | space-evenly
//   @prop {String}  align         - 垂直对齐：top | center | bottom
//   @prop {Boolean} wrap          - 是否允许列换行，默认 true
//
// pe-col 支持：
//   @prop {Number|String} span     - 占满 24 等分中的多少格（1~24），支持 'auto'
//   @prop {Number}  offset          - 基础左边偏移的格数（0~24）
//   @prop {Number}  sm / md / lg / xl   - 各响应式断点（>=768 / >=992 / >=1200 / >=1600）下的独立跨度
//   @prop {Number}  smOffset / mdOffset / lgOffset / xlOffset  - 各断点下的独立左边偏移
//
// 用法示例：
//   <pe-grid>
//     <pe-row gutter="16">
//       <pe-col span="8">…</pe-col>
//       <pe-col span="8">…</pe-col>
//       <pe-col span="8">…</pe-col>
//     </pe-row>
//   </pe-grid>
import {html, css} from 'lit';

// 断点定义（px）。响应式 span 通过 CSS 媒体查询实现：
// pe-col 把各断点的 span 写入对应 CSS 自定义属性（--pe-col-{bp}），
// 媒体查询在达到断点时用 :host([data-{bp}]) 激活对应变量。
const BREAKPOINTS = ['sm', 'md', 'lg', 'xl'];

const JUSTIFY_MAP = {
    start: 'flex-start',
    center: 'center',
    end: 'flex-end',
    'space-between': 'space-between',
    'space-around': 'space-around',
    'space-evenly': 'space-evenly',
};

const ALIGN_MAP = {
    top: 'flex-start',
    center: 'center',
    bottom: 'flex-end',
};

// ==================== pe-col ====================

class PeCol extends Pe.LitElement {
    static properties = {
        span: {type: String},
        offset: {type: Number},
        sm: {type: Number},
        md: {type: Number},
        lg: {type: Number},
        xl: {type: Number},
        smOffset: {type: Number},
        mdOffset: {type: Number},
        lgOffset: {type: Number},
        xlOffset: {type: Number},
    };

    static styles = css`
        :host {
            display: block;
            position: relative;
            box-sizing: border-box;

            /* 默认占满整行（span=24） */
            --pe-col-span: 100%;
            --pe-col-offset: 0;

            flex: 0 0 var(--pe-col-span);
            max-width: var(--pe-col-span);
            /* offset 格数 -> 百分比：offset / 24 * 100% */
            margin-left: calc(var(--pe-col-offset) / 24 * 100%);

            /* gutter 由 pe-row 通过 CSS 变量注入，默认 0；仅左右 padding，
               垂直间距由 pe-row 的 row-gap 控制，避免间距翻倍。 */
            --pe-row-gutter-x: 0;
            padding-left: calc(var(--pe-row-gutter-x) / 2);
            padding-right: calc(var(--pe-row-gutter-x) / 2);
        }

        /* 响应式断点：达到断点时，用对应断点的变量覆盖基础变量 */
        @media (min-width: 768px) {
            :host([data-sm]) {
                --pe-col-span: var(--pe-col-sm);
            }

            :host([data-sm-offset]) {
                --pe-col-offset: var(--pe-col-sm-offset);
            }
        }

        @media (min-width: 992px) {
            :host([data-md]) {
                --pe-col-span: var(--pe-col-md);
            }

            :host([data-md-offset]) {
                --pe-col-offset: var(--pe-col-md-offset);
            }
        }

        @media (min-width: 1200px) {
            :host([data-lg]) {
                --pe-col-span: var(--pe-col-lg);
            }

            :host([data-lg-offset]) {
                --pe-col-offset: var(--pe-col-lg-offset);
            }
        }

        @media (min-width: 1600px) {
            :host([data-xl]) {
                --pe-col-span: var(--pe-col-xl);
            }

            :host([data-xl-offset]) {
                --pe-col-offset: var(--pe-col-xl-offset);
            }
        }
    `;

    constructor() {
        super();
        this.span = '24';
        this.offset = 0;
        this.sm = 0;
        this.md = 0;
        this.lg = 0;
        this.xl = 0;
        this.smOffset = 0;
        this.mdOffset = 0;
        this.lgOffset = 0;
        this.xlOffset = 0;
    }

    /**
     * 将 span 值（1~24 或 'auto'）换算为百分比。
     * 返回 undefined 表示「未设置」，调用方应移除对应变量与属性。
     * 注意：0 / 负数视为未设置，避免响应式默认值 0 把列宽度压成 0。
     */
    _clampSpan(value) {
        if (value === 'auto') return 'auto';
        if (value === undefined || value === null || value === '') return undefined;
        const num = Number(value);
        if (Number.isNaN(num)) return undefined;
        if (num <= 0) return undefined;
        if (num > 24) return '100%';
        return `${(num / 24) * 100}%`;
    }

    /**
     * 将 offset 值限制在 0~24，返回数字。
     */
    _clampOffset(value) {
        const num = Number(value);
        if (Number.isNaN(num) || num <= 0) return 0;
        if (num > 24) return 24;
        return num;
    }

    /**
     * 把 CSS 变量与响应式标记属性写到 host 上。
     * 在 willUpdate 中调用，避免在 render 中直接改 host 造成循环更新。
     */
    _applyStyles() {
        const style = this.style;

        // 基础 span / offset
        const baseSpan = this._clampSpan(this.span);
        if (baseSpan !== undefined) {
            style.setProperty('--pe-col-span', baseSpan);
        } else {
            style.removeProperty('--pe-col-span');
        }

        const baseOffset = this._clampOffset(this.offset);
        if (baseOffset) {
            style.setProperty('--pe-col-offset', String(baseOffset));
        } else {
            style.removeProperty('--pe-col-offset');
        }

        // 各响应式断点的 span / offset
        for (const bp of BREAKPOINTS) {
            const spanPercent = this._clampSpan(this[bp]);
            if (spanPercent !== undefined) {
                style.setProperty(`--pe-col-${bp}`, spanPercent);
                this.setAttribute(`data-${bp}`, '');
            } else {
                style.removeProperty(`--pe-col-${bp}`);
                this.removeAttribute(`data-${bp}`);
            }

            const offset = this._clampOffset(this[bp + 'Offset']);
            if (offset) {
                style.setProperty(`--pe-col-${bp}-offset`, String(offset));
                this.setAttribute(`data-${bp}-offset`, '');
            } else {
                style.removeProperty(`--pe-col-${bp}-offset`);
                this.removeAttribute(`data-${bp}-offset`);
            }
        }
    }

    willUpdate(changed) {
        if (!changed.size) return;

        const relevant = [
            'span',
            'offset',
            'sm',
            'md',
            'lg',
            'xl',
            'smOffset',
            'mdOffset',
            'lgOffset',
            'xlOffset',
        ];

        if (relevant.some((k) => changed.has(k))) {
            this._applyStyles();
        }
    }

    render() {
        return html`
            <slot></slot>`;
    }
}

Pe.define('pe-col', PeCol);

// ==================== pe-row ====================

class PeRow extends Pe.LitElement {
    static properties = {
        gutter: {type: String},
        justify: {type: String},
        align: {type: String},
        wrap: {type: Boolean},
    };

    static styles = css`
        :host {
            display: flex;
            flex-direction: row;
            width: 100%;
            box-sizing: border-box;

            --pe-row-gutter-x: 0;
            --pe-row-gutter-y: 0;

            /* 左右负 margin 抵消列的水平 padding，使首尾列贴边；
               垂直间距由 row-gap 控制，不再使用上下负 margin。 */
            margin-left: calc(var(--pe-row-gutter-x) / -2);
            margin-right: calc(var(--pe-row-gutter-x) / -2);

            justify-content: var(--pe-row-justify, flex-start);
            align-items: var(--pe-row-align, stretch);
            flex-wrap: var(--pe-row-wrap, wrap);
            row-gap: var(--pe-row-gutter-y);
        }
    `;

    constructor() {
        super();
        this.gutter = '0';
        this.justify = '';
        this.align = '';
        this.wrap = true;
    }

    /**
     * 解析 gutter：
     *   "16"     -> [16, 16]
     *   "16 12"  -> [16, 12]
     *   16       -> [16, 16]
     *   无效值   -> [0, 0]
     */
    _parseGutter() {
        const raw = String(this.gutter ?? '').trim();
        if (!raw) return [0, 0];

        const parts = raw.split(/\s+/);
        const x = Number(parts[0]);
        const y = parts[1] ? Number(parts[1]) : x;

        return [
            Number.isNaN(x) ? 0 : x,
            Number.isNaN(y) ? 0 : y,
        ];
    }

    willUpdate(changed) {
        if (!changed.size) return;

        const relevant = ['gutter', 'justify', 'align', 'wrap'];
        if (!relevant.some((k) => changed.has(k))) return;

        const [gutterX, gutterY] = this._parseGutter();
        const style = this.style;

        style.setProperty('--pe-row-gutter-x', `${gutterX}px`);
        style.setProperty('--pe-row-gutter-y', `${gutterY}px`);

        if (this.justify) {
            style.setProperty(
                '--pe-row-justify',
                JUSTIFY_MAP[this.justify] || 'flex-start'
            );
        } else {
            style.removeProperty('--pe-row-justify');
        }

        if (this.align) {
            style.setProperty(
                '--pe-row-align',
                ALIGN_MAP[this.align] || 'stretch'
            );
        } else {
            style.removeProperty('--pe-row-align');
        }

        style.setProperty('--pe-row-wrap', this.wrap ? 'wrap' : 'nowrap');
    }

    render() {
        return html`
            <slot></slot>`;
    }
}

Pe.define('pe-row', PeRow);

// ==================== pe-grid（主容器） ====================

class PeGrid extends Pe.LitElement {
    static styles = css`
        :host {
            display: block;
            box-sizing: border-box;
            font-family: inherit;
            /* 防止 pe-row 的左右负 margin 造成横向溢出 */
            overflow-x: clip;
        }
    `;

    render() {
        return html`
            <slot></slot>`;
    }
}

Pe.define('pe-grid', PeGrid);