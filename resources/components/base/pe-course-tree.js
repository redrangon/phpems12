// components/base/pe-course-tree.js
import {html, css} from 'lit';
/**
 * 解析进度，返回 {text, incomplete} 或 null（无进度不显示）
 * 支持：
 *   - "1/5" 字符串
 *   - {done, total} 对象
 *   - 数字：0~1 视为比例，>1 视为百分比？ 统一按比例处理，避免歧义时退化为文本
 * 判定 incomplete：done < total（未全部完成）
 */
function parseProgress(p) {
    if (p == null || p === '') return null;

    if (typeof p === 'object') {
        const done = Number(p.done ?? p.finished ?? 0);
        const total = Number(p.total ?? p.count ?? 0);
        if (!Number.isFinite(done) || !Number.isFinite(total) || total <= 0) return null;
        return {text: `${done}/${total}`, incomplete: done < total};
    }

    const s = String(p).trim();
    const m = s.match(/^(\d+)\s*\/\s*(\d+)$/);
    if (m) {
        const done = Number(m[1]);
        const total = Number(m[2]);
        return {text: `${done}/${total}`, incomplete: done < total};
    }

    // 非 x/y 格式，原样展示，不判断 incomplete
    return {text: s, incomplete: false};
}

class PeCourseTreeNode extends Pe.LitElement {
    static properties = {
        node: {type: Object},
        level: {type: Number},
        expandedKeys: {type: Array},
        activeKey: {type: String},           // 可选：当前 active 节点 key
        onPractice: {type: Object, attribute: false},

        _isExpanded: {type: Boolean, state: true},
    };

    static styles = css`
        :host {
            display: block;
            font-size: 14px;
            color: #374151;
        }

        .tree-node {
            margin: 2px 0;
        }

        .tree-node ul {
            padding-left: 10px;
        }

        .tree-node-header {
            display: flex;
            align-items: center;
            gap: 6px;
            padding: 5px 10px;
            border-radius: 6px;
            cursor: pointer;
            transition: background 0.15s;
            font-size: 14px;
            color: #374151;
            user-select: none;
            height: 52px;
            box-sizing: border-box;
        }

        .tree-node-header:hover {
            background: #f0fdf4;
        }

        .tree-node-header.active {
            background: #ecfdf5;
            color: #0f766e;
            font-weight: 600;
        }

        .tree-toggle {
            width: 24px;
            height: 24px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            font-size: 10px;
            color: #9ca3af;
            transition: transform 0.2s;
            flex-shrink: 0;
            transform: rotate(90deg);
        }

        .tree-toggle.expanded {
            transform: rotate(180deg);
        }

        .tree-toggle.leaf {
            visibility: hidden;
        }

        .tree-node-label {
            flex: 1;
            min-width: 0;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .tree-node-label pe-icon {
            display: inline-block;
            vertical-align: -0.15em;   /* 微调：负值让图标下移一点，视觉更居中 */
        }

        .tree-progress {
            font-size: 12px;
            color: #0f766e;
            background: #d1fae5;
            padding: 8px 15px;
            border-radius: 8px;
            flex-shrink: 0;
            box-sizing: border-box;
        }

        .tree-progress.incomplete {
            color: #d97706;
            background: #fef3c7;
        }

        .tree-btn {
            font-size: 14px;
            padding: 5px 15px;
            border: 1px solid #0f766e;
            border-radius: 4px;
            background: #0f766e;
            color: #ffffff;
            cursor: pointer;
            transition: all 0.15s;
            flex-shrink: 0;
            text-decoration: none;
            line-height: 1.4;
        }

        .tree-btn:hover {
            background: #0f766e;
            color: #fff;
        }

        .tree-children {
            overflow: hidden;
            transition: max-height 0.3s ease;
            margin: 0;
        }

        .tree-children.collapsed {
            max-height: 0 !important;
        }
    `;

    constructor() {
        super();
        this.node = null;
        this.level = 0;
        this.expandedKeys = [];
        this.activeKey = null;
        this.onPractice = null;
        this._isExpanded = false;
    }

    get _key() {
        return this.node?.courseid;
    }

    get _children() {
        return Array.isArray(this.node?.children) ? this.node.children : [];
    }

    get _hasChildren() {
        return this._children.length > 0;
    }

    get _isDir() {
        return this.node?.coursetype === 'dir';
    }

    get _isActive() {
        return this.activeKey != null && this.activeKey === this._key;
    }

    /** 是否显示练习按钮：仅 video 类型显示 */
    get _showPractice() {
        return this.node?.coursetype !== 'dir';
    }

    get _lessonType(){
        const types = {
            video:'视频',
            pdf:'PDF',
            html:'图文',
            md:'MarkDown'
        }
        return types[this.node?.coursetype]??'20分钟';
    }

    updated(changed) {
        if (changed.has('expandedKeys') || changed.has('node')) {
            this._isExpanded =
                this._key != null && this.expandedKeys.includes(this._key);
        }
    }

    _toggleExpand(e) {
        e.stopPropagation();
        if (!this._hasChildren) return;
        this._isExpanded = !this._isExpanded;
        Pe.emit(this, 'pe-expand-change', {
            key: this._key,
            node: this.node,
            expanded: this._isExpanded,
        });
    }

    _handleClick() {
        // 有子节点：切换展开（对齐 toggleChapter / toggleKnowledge）
        if (this._hasChildren) {
            this._isExpanded = !this._isExpanded;
            Pe.emit(this, 'pe-expand-change', {
                key: this._key,
                node: this.node,
                expanded: this._isExpanded,
            });
        }
        Pe.emit(this, 'pe-node-click', {
            key: this._key,
            node: this.node,
        });
    }

    _handlePractice(e) {
        e.stopPropagation();
        // 容错：onPractice 不存在或非函数时静默忽略
        if (typeof this.onPractice === 'function') {
            try {
                this.onPractice(this.node);
            } catch (err) {
                console.warn('[course-tree] onPractice 执行出错', err);
            }
        }
        // 仍向上抛事件，便于外部监听
        Pe.emit(this, 'pe-practice', {
            key: this._key,
            node: this.node,
        });
    }

    render() {
        return html`
            <li class="tree-node">                
                <div
                        class="tree-node-header ${this._isActive ? 'active' : ''}"
                        @click=${this._handleClick}
                >
                    <span
                            class="tree-toggle ${this._isExpanded ? 'expanded' : ''} ${!this._hasChildren ? 'leaf' : ''}"
                            @click=${this._toggleExpand}
                    ><pe-icon name="collapse"></pe-icon></span>


                    <span class="tree-node-label" title="${this.node?.coursetitle ?? ''}">
                        ${this.node?.coursetype === 'dir'
                                ? ''
                                : html`<pe-icon name="${this.node?.coursetype === 'video' ? 'video' : 'file'}"></pe-icon>`}
                        ${this.node?.coursetitle ?? ''}
                    </span>
                    

                    ${this.node?.logstatus ? html`
                        <span class="tree-progress ${Number(this.node?.logstatus) >= 1 ? 'incomplete' : ''}">${Number(this.node?.logstatus) >= 1 ? '完成' : this.node?.logprogress}</span>
                    ` : ''}

                    ${this._showPractice && !this.node?.logstatus && false ? html`
                        <a class="tree-btn">${this._lessonType}</a>
                    ` : ''}
                </div>
                

                <ul class="tree-children ${this._isExpanded ? '' : 'collapsed'}">
                    ${this._children.map(child => html`
                        <pe-course-tree-node
                                .node=${child}
                                .level=${this.level + 1}
                                .expandedKeys=${this.expandedKeys}
                                .activeKey=${this.activeKey}
                                .onPractice=${this.onPractice}
                        ></pe-course-tree-node>
                    `)}
                </ul>
            </li>
        `;
    }
}

class PeCourseTree extends Pe.LitElement {
    static properties = {
        data: {type: Array},
        defaultExpandedKeys: {type: Array, attribute: false},
        defaultExpandDir: {type: Boolean, attribute: 'default-expand-dir'},
        activeKey: {type: String},
        onPractice: {type: Object, attribute: false},

        _expandedKeys: {type: Array, state: true},
    };

    static styles = css`
        :host {
            display: block;
            font-size: 14px;
            color: #374151;
        }

        .knowledge-tree {
            list-style: none;
            margin: 0;
            padding: 0;
        }
    `;

    constructor() {
        super();
        this.data = [];
        this.defaultExpandedKeys = [];
        this.defaultExpandDir = true;
        this.activeKey = null;
        this.onPractice = null;
        this._expandedKeys = [];

        this._handleExpandChange = this._handleExpandChange.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        this.addEventListener('pe-expand-change', this._handleExpandChange);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this.removeEventListener('pe-expand-change', this._handleExpandChange);
    }

    firstUpdated() {
        this._initExpanded();
    }

    willUpdate(changed) {
        if (changed.has('data') && Array.isArray(this.data)) {
            this._initExpanded();
        }
    }

    /** 默认展开：dir 目录节点 + 显式 defaultExpandedKeys */
    _initExpanded() {
        const keys = new Set(this.defaultExpandedKeys || []);
        if (this.defaultExpandDir) {
            const walk = (nodes) => {
                for (const n of nodes || []) {
                    if (n?.coursetype === 'dir') keys.add(n.courseid);
                    if (n?.children?.length) walk(n.children);
                }
            };
            walk(this.data);
        }
        this._expandedKeys = [...keys];
    }

    _handleExpandChange(e) {
        e.stopPropagation();
        const {key, expanded} = e.detail;
        if (expanded) {
            if (!this._expandedKeys.includes(key)) {
                this._expandedKeys = [...this._expandedKeys, key];
            }
        } else {
            this._expandedKeys = this._expandedKeys.filter(k => k !== key);
        }
    }

    // ---- 公开方法 ----

    expandAll() {
        const keys = [];
        const walk = (nodes) => {
            for (const n of nodes || []) {
                keys.push(n.courseid);
                if (n.children?.length) walk(n.children);
            }
        };
        walk(this.data);
        this._expandedKeys = keys;
    }

    collapseAll() {
        this._expandedKeys = [];
    }

    getExpandedKeys() {
        return [...this._expandedKeys];
    }

    render() {
        return html`
            <ul class="knowledge-tree" role="tree">
                ${(this.data || []).map(node => html`
                    <pe-course-tree-node
                            .node=${node}
                            .level=${0}
                            .expandedKeys=${this._expandedKeys}
                            .activeKey=${this.activeKey}
                            .onPractice=${this.onPractice}
                    ></pe-course-tree-node>
                `)}
            </ul>
        `;
    }
}

Pe.define('pe-course-tree-node', PeCourseTreeNode);
Pe.define('pe-course-tree', PeCourseTree);