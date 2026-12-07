import {html, css} from 'lit';

class PeMentions extends Pe.LitElement {
    static properties = {
        // 外部传入的配置
        options: {type: Array},        // 可选的提及列表 [{id, name, avatar}]
        trigger: {type: String},       // 触发字符，默认 '@'
        editor: {type: Object},        // 关联的编辑器实例（可选，用于插入内容）

        // 内部状态
        _visible: {state: true},
        _query: {state: true},
        _filteredOptions: {state: true},
        _activeIndex: {state: true},
        _triggerPosition: {state: true}, // 触发字符在编辑器中的位置信息
    };

    constructor() {
        super();
        this.options = [];
        this.trigger = '@';
        this.editor = null;

        this._visible = false;
        this._query = '';
        this._filteredOptions = [];
        this._activeIndex = 0;
        this._triggerPosition = null;
    }

    // ==================== 生命周期 ====================

    updated(changedProperties) {
        // 当 options 或 query 变化时，重新过滤
        if (changedProperties.has('options') || changedProperties.has('_query')) {
            this._filteredOptions = this._filterOptions();
            this._activeIndex = 0; // 重置选中项
        }
    }

    // ==================== 公共方法 ====================

    /**
     * 处理编辑器输入事件
     * 由 pe-editor 在每次输入时调用
     */
    handleInput(editorElement) {
        const selection = window.getSelection();
        if (!selection.rangeCount) {
            this._hide();
            return;
        }

        const range = selection.getRangeAt(0);
        const textNode = range.startContainer;

        // 确保光标在文本节点中
        if (textNode.nodeType !== Node.TEXT_NODE) {
            this._hide();
            return;
        }

        const text = textNode.textContent;
        const cursorOffset = range.startOffset;

        // 从光标位置向前查找触发字符
        let triggerIndex = -1;
        for (let i = cursorOffset - 1; i >= 0; i--) {
            const char = text[i];
            if (char === this.trigger) {
                // 确保触发字符前面是空格或开头
                if (i === 0 || /\s/.test(text[i - 1])) {
                    triggerIndex = i;
                }
                break;
            }
            // 如果遇到空格，说明不是连续的提及输入
            if (/\s/.test(char)) break;
        }

        if (triggerIndex === -1) {
            this._hide();
            return;
        }

        // 提取触发字符后面的查询文本
        const query = text.substring(triggerIndex + 1, cursorOffset);

        // 显示下拉面板
        this._query = query;
        this._triggerPosition = {
            textNode,
            triggerIndex,
            cursorOffset,
            range: range.cloneRange(),
        };
        this._visible = true;

        // 更新面板位置（简单定位到光标附近）
        this._updatePosition(range);
    }

    /**
     * 处理键盘事件（在编辑器中按下时调用）
     * 返回 true 表示事件已被消费，编辑器不应继续处理
     */
    handleKeydown(e) {
        if (!this._visible) return false;

        switch (e.key) {
            case 'ArrowDown':
                e.preventDefault();
                this._activeIndex = Math.min(this._activeIndex + 1, this._filteredOptions.length - 1);
                this._scrollToActive();
                return true;

            case 'ArrowUp':
                e.preventDefault();
                this._activeIndex = Math.max(this._activeIndex - 1, 0);
                this._scrollToActive();
                return true;

            case 'Enter':
            case 'Tab':
                if (this._filteredOptions.length > 0) {
                    e.preventDefault();
                    this._selectOption(this._filteredOptions[this._activeIndex]);
                    return true;
                }
                break;

            case 'Escape':
                e.preventDefault();
                this._hide();
                return true;
        }

        return false;
    }

    // ==================== 内部方法 ====================

    _filterOptions() {
        if (!this.options || this.options.length === 0) return [];
        const query = this._query.toLowerCase();
        return this.options.filter(opt =>
            opt.name.toLowerCase().includes(query)
        );
    }

    _hide() {
        this._visible = false;
        this._query = '';
        this._triggerPosition = null;
    }

    _updatePosition(range) {
        // 使用 Range 的 getBoundingClientRect 来定位面板
        const rect = range.getBoundingClientRect();
        // 将位置信息存储，供 render 使用
        this._panelStyle = `position: fixed; top: ${rect.bottom + 4}px; left: ${rect.left}px;`;
    }

    _scrollToActive() {
        // 确保选中项在可视区域内
        this.updateComplete.then(() => {
            const activeEl = this.shadowRoot?.querySelector('.mention-item.is-active');
            if (activeEl) {
                activeEl.scrollIntoView({block: 'nearest'});
            }
        });
    }

    _selectOption(option) {
        if (!this._triggerPosition) return;

        const {textNode, triggerIndex, range} = this._triggerPosition;
        const editorElement = this.editor || this.parentElement;

        // 恢复选区
        const selection = window.getSelection();
        selection.removeAllRanges();
        selection.addRange(range);

        // 计算需要删除的文本范围（从触发字符到光标位置）
        const deleteRange = document.createRange();
        deleteRange.setStart(textNode, triggerIndex);
        deleteRange.setEnd(textNode, range.startOffset);
        deleteRange.deleteContents();

        // 插入提及标签（使用 span 标记，方便后续识别）
        const mentionSpan = document.createElement('span');
        mentionSpan.className = 'pe-mention-tag';
        mentionSpan.contentEditable = 'false';
        mentionSpan.setAttribute('data-mention-id', option.id);
        mentionSpan.textContent = `${this.trigger}${option.name}`;

        // 在删除位置插入标签
        const parent = textNode.parentNode;
        parent.insertBefore(mentionSpan, textNode);

        // 在标签后插入一个空格和新的文本节点，让光标可以继续输入
        const spaceNode = document.createTextNode('\u00A0'); // 不换行空格
        parent.insertBefore(spaceNode, textNode);

        // 将光标移到空格后面
        const newRange = document.createRange();
        newRange.setStartAfter(spaceNode);
        newRange.collapse(true);
        selection.removeAllRanges();
        selection.addRange(newRange);

        // 隐藏面板
        this._hide();

        // 触发 change 事件，通知编辑器内容已变化
        if (editorElement && editorElement._handleInput) {
            editorElement._handleInput({target: editorElement.shadowRoot?.querySelector('.pe-editor-content')});
        }

        // 分发自定义事件
        this.dispatchEvent(new CustomEvent('mention-select', {
            detail: {option, trigger: this.trigger},
            bubbles: true,
            composed: true,
        }));
    }

    // ==================== 渲染 ====================

    render() {
        if (!this._visible || this._filteredOptions.length === 0) {
            return html``;
        }

        return html`
            <div class="pe-mentions-panel" style="${this._panelStyle || ''}">
                ${this._filteredOptions.map((opt, index) => html`
                    <div
                            class="mention-item ${index === this._activeIndex ? 'is-active' : ''}"
                            @click="${() => this._selectOption(opt)}"
                            @mouseenter="${() => this._activeIndex = index}"
                    >
                        ${opt.avatar
                                ? html`<img class="mention-avatar" src="${opt.avatar}" alt=""/>`
                                : html`
                                    <div class="mention-avatar mention-avatar-placeholder">${opt.name[0]}</div>`
                        }
                        <span class="mention-name">${opt.name}</span>
                    </div>
                `)}
            </div>
        `;
    }

    // ==================== 样式 ====================

    static styles = css`
        :host {
            position: relative;
        }

        .pe-mentions-panel {
            background: #fff;
            border: 1px solid #e4e7ed;
            border-radius: 6px;
            box-shadow: 0 4px 12px rgba(0, 0, 0, 0.12);
            max-height: 200px;
            overflow-y: auto;
            z-index: 1001;
            min-width: 180px;
            padding: 4px 0;
        }

        .mention-item {
            display: flex;
            align-items: center;
            padding: 8px 12px;
            cursor: pointer;
            gap: 8px;
            transition: background 0.15s;
        }

        .mention-item:hover,
        .mention-item.is-active {
            background: #ecf5ff;
        }

        .mention-avatar {
            width: 28px;
            height: 28px;
            border-radius: 50%;
            object-fit: cover;
            flex-shrink: 0;
        }

        .mention-avatar-placeholder {
            display: flex;
            align-items: center;
            justify-content: center;
            background: #409eff;
            color: #fff;
            font-size: 13px;
            font-weight: 500;
        }

        .mention-name {
            font-size: 14px;
            color: #303133;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }
    `;
}

Pe.define('pe-mentions', PeMentions);