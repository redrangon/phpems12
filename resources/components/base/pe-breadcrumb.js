// components/pe-breadcrumb.js
import {html, css, LitElement} from 'lit';

class PeBreadcrumb extends LitElement {
    static properties = {
        separator: {type: String}, // 自定义分隔符，默认 '/'
        items: {type: Array},      // 数据源 [{ label: '首页', href: '/' }]
    };

    static styles = css`
        :host {
            display: inline-block;
            font-size: 14px;
        }

        nav {
            display: flex;
            align-items: center;
            flex-wrap: wrap;
        }

        ol {
            list-style: none;
            padding: 0;
            margin: 0;
            display: flex;
        }

        li {
            display: flex;
            align-items: center;
            color: #6b7280;
        }

        /* 链接样式 */

        a {
            text-decoration: none;
            color: inherit;
            transition: color 0.2s;
        }

        a:hover {
            color: #3b82f6;
        }

        /* 当前页样式 */

        .current {
            color: #1f2937;
            font-weight: 500;
            cursor: default;
        }

        /* 分隔符样式 */

        .separator {
            margin: 0 8px;
            color: #9ca3af;
            user-select: none;
        }

        /* 核心技巧：隐藏最后一项的分隔符 */

        li:last-child .separator {
            display: none;
        }
    `;

    constructor() {
        super();
        this.separator = '/';
        this.items = [];
    }

    render() {
        return html`
            <nav aria-label="Breadcrumb">
                <ol>
                    ${(this.items??[]).map((item, index) => html`
                        <li>
                            ${item.href
                                    ? html`<a href="${item.href}">${item.label}</a>`
                                    : html`<span class="current">${item.label}</span>`
                            }
                            <span class="separator">${this.separator}</span>
                        </li>
                    `)}
                </ol>
            </nav>
        `;
    }
}

customElements.define('pe-breadcrumb', PeBreadcrumb);