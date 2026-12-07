// components/phone/pe-phone-course-tree.js
// 手机端课程目录：基于 base pe-course-tree 的节点语义，
// 但把桌面端的紧凑目录改成适合手指点按的章节列表，并保留练习入口。

import {html, css, nothing} from 'lit';

class PePhoneCourseTree extends Pe.LitElement {
    static properties = {
        data: {type: Array},
        nodeKey: {type: String, attribute: 'node-key'},
        props: {type: Object},
        activeKey: {type: String, attribute: 'active-key'},
        expandedKeys: {type: Array, attribute: 'expanded-keys'},
        defaultExpandAll: {type: Boolean, attribute: 'default-expand-all'},
        disabled: {type: Boolean, reflect: true},
        showPractice: {type: Boolean, attribute: 'show-practice'},
        emptyText: {type: String, attribute: 'empty-text'},
        _expanded: {state: true},
    };

    static styles = css`
        :host {
            display: block;
            font-family: var(--pe-font-family, sans-serif);
            color: var(--pe-phone-text, #1f2937);
        }

        :host([disabled]) {
            opacity: 0.55;
            pointer-events: none;
        }

        .course-tree {
            background: #fff;
            border-radius: 16px;
            overflow: hidden;
        }

        .course-row {
            display: flex;
            align-items: center;
            gap: 8px;
            min-height: 56px;
            padding: 8px 12px;
            box-sizing: border-box;
            border-bottom: 1px solid #f3f4f6;
        }

        .course-row:last-child {
            border-bottom: 0;
        }

        .course-row.is-active {
            background: #ecfdf5;
        }

        .course-row.is-dir .course-title {
            color: #111827;
            font-weight: 500;
        }

        .course-row.is-child {
            padding-left: 25px;
        }

        .course-row.is-grandchild {
            padding-left: 50px;
        }

        .course-toggle {
            width: 28px;
            height: 28px;
            padding: 0;
            border: 0;
            border-radius: 50%;
            background: transparent;
            color: #6b7280;
            font-size: 15px;
            cursor: pointer;
            flex-shrink: 0;
            transition: transform 0.15s ease;
        }

        .course-toggle.is-open {
            transform: rotate(90deg);
        }

        .course-toggle.is-empty {
            visibility: hidden;
        }

        .course-main {
            flex: 1;
            min-width: 0;
            padding: 4px 0;
            border: 0;
            background: transparent;
            text-align: left;
            font-family: inherit;
            cursor: pointer;
        }

        .course-title {
            display: flex;
            align-items: center;
            gap: 8px;
            font-size: 16px;
            line-height: 1.5;
            color: #1f2937;
        }

        .course-title span {
            overflow-wrap: anywhere;
        }

        .course-title.is-active {
            color: #0f766e;
            font-weight: 500;
        }

        .course-progress {
            flex-shrink: 0;
            padding: 1px 7px;
            border-radius: 999px;
            background: #f0fdf4;
            color: #0f766e;
            font-size: 13px;
            font-weight: 400;
        }

        .course-progress.is-incomplete {
            background: #fff7ed;
            color: #c2410c;
        }

        .course-subtitle {
            margin-top: 4px;
            color: #9ca3af;
            font-size: 14px;
            line-height: 1.45;
        }

        .course-practice {
            flex-shrink: 0;
            padding: 5px 10px;
            border: 1px solid #99f6e4;
            border-radius: 999px;
            background: #f0fdfa;
            color: #0f766e;
            font-size: 14px;
            font-family: inherit;
            cursor: pointer;
        }

        .course-empty {
            padding: 24px 16px;
            color: #9ca3af;
            font-size: 15px;
            text-align: center;
        }
    `;

    constructor() {
        super();
        this.data = [];
        this.nodeKey = 'id';
        this.props = {label: 'label', children: 'children', progress: 'progress'};
        this.activeKey = '';
        this.expandedKeys = [];
        this.defaultExpandAll = false;
        this.disabled = false;
        this.showPractice = true;
        this.emptyText = '暂无课程目录';
        this._expanded = new Set();
    }

    updated(changed) {
        if (changed.has('data') || changed.has('expandedKeys') || changed.has('defaultExpandAll')) {
            const keys = new Set((this.expandedKeys || []).map(key => String(key)));
            if (this.defaultExpandAll) {
                this._walk(this.data, node => {
                    if (this._children(node).length) keys.add(String(this._key(node)));
                });
            }
            this._expanded = keys;
        }
    }

    _key(node) {
        const key = this.props?.nodeKey || this.nodeKey || 'id';
        return node?.[key] ?? node?.id ?? node?.key;
    }

    _children(node) {
        return node?.[this.props?.children || 'children'] || [];
    }

    _label(node) {
        return node?.[this.props?.label || 'label'] || node?.title || node?.name || '';
    }

    _progress(node) {
        const raw = node?.[this.props?.progress || 'progress'];
        if (raw == null || raw === '') return null;
        if (typeof raw === 'object') {
            const done = Number(raw.done ?? raw.finished ?? 0);
            const total = Number(raw.total ?? raw.count ?? 0);
            if (!Number.isFinite(done) || !Number.isFinite(total) || total <= 0) return null;
            return {text: `${done}/${total}`, incomplete: done < total};
        }
        const text = String(raw).trim();
        const match = text.match(/^(\d+)\s*\/\s*(\d+)$/);
        if (match) {
            return {text, incomplete: Number(match[1]) < Number(match[2])};
        }
        return {text, incomplete: false};
    }

    _walk(nodes, callback) {
        (nodes || []).forEach(node => {
            callback(node);
            this._walk(this._children(node), callback);
        });
    }

    _toggle(node) {
        if (this.disabled || !this._children(node).length) return;
        const key = String(this._key(node));
        const next = new Set(this._expanded);
        if (next.has(key)) next.delete(key);
        else next.add(key);
        this._expanded = next;
    }

    _select(node) {
        if (this.disabled) return;
        const key = this._key(node);
        this.activeKey = String(key);
        this.dispatchEvent(new CustomEvent('pe-node-click', {
            detail: {key, node},
            bubbles: true,
            composed: true,
        }));
    }

    _practice(node) {
        if (this.disabled) return;
        this.dispatchEvent(new CustomEvent('pe-practice', {
            detail: {key: this._key(node), node},
            bubbles: true,
            composed: true,
        }));
    }

    _rows(nodes, level = 0) {
        return (nodes || []).map(node => {
            const key = String(this._key(node));
            const children = this._children(node);
            const expanded = this._expanded.has(key);
            const active = String(this.activeKey) === key;
            const progress = this._progress(node);
            const hasPractice = this.showPractice && (node?.practice || node?.hasPractice || node?.questioncount > 0);
            const levelClass = level === 1 ? 'is-child' : level > 1 ? 'is-grandchild' : '';

            return html`
                <div class="course-row ${levelClass} ${node?.isDir ? 'is-dir' : ''} ${active ? 'is-active' : ''}">
                    <button
                        class="course-toggle ${expanded ? 'is-open' : ''} ${children.length ? '' : 'is-empty'}"
                        type="button"
                        aria-label="${expanded ? '收起' : '展开'}"
                        @click=${() => this._toggle(node)}
                    >▸</button>
                    <button class="course-main" type="button" @click=${() => this._select(node)}>
                        <div class="course-title ${active ? 'is-active' : ''}">
                            <span>${this._label(node)}</span>
                            ${progress ? html`
                                <span class="course-progress ${progress.incomplete ? 'is-incomplete' : ''}">${progress.text}</span>
                            ` : nothing}
                        </div>
                        ${node?.subtitle ? html`<div class="course-subtitle">${node.subtitle}</div>` : nothing}
                    </button>
                    ${hasPractice ? html`
                        <button class="course-practice" type="button" @click=${() => this._practice(node)}>练习</button>
                    ` : nothing}
                </div>
                ${expanded && children.length ? this._rows(children, level + 1) : nothing}
            `;
        });
    }

    render() {
        if (!this.data?.length) {
            return html`<div class="course-tree"><div class="course-empty">${this.emptyText}</div></div>`;
        }
        return html`<div class="course-tree">${this._rows(this.data)}</div>`;
    }
}

Pe.define('pe-phone-course-tree', PePhoneCourseTree);
