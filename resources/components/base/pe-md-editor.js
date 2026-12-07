// components/base/pe-md-editor.js
import {html, css} from 'lit';
import {marked} from '../../markdown/marked.esm.js';

let _uid = 0;
const nextId = () => `pe-md-editor-${++_uid}`;

const DEFAULT_LABEL_WIDTH = '80px';

class PeMdEditor extends Pe.LitElement {
    static properties = {
        value: {type: String},
        placeholder: {type: String},
        disabled: {type: Boolean, reflect: true},
        readonly: {type: Boolean, reflect: true},

        name: {type: String},
        required: {type: Boolean, reflect: true},

        label: {type: String},
        labelPosition: {type: String, reflect: true, attribute: 'label-position'},
        labelWidth: {type: String, attribute: 'label-width'},
        help: {type: String},
        error: {type: String},

        height: {type: String},
        mode: {type: String, reflect: true},

        // ---- 内部状态 ----
        _sourceText: {state: true},
        _previewHtml: {state: true},
        _mode: {state: true},
        _activeFormats: {state: true}, // 记录当前光标处的 markdown 格式状态
        _currentBlock: {state: true},  // 'p' | 'h1' | 'h2' | 'h3' | 'quote' | 'ul' | 'ol' | 'code-block'
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: inherit;
            --pe-editor-label-width: auto;
        }

        .pe-md-editor-root {
            display: flex;
            flex-direction: column;
            width: 100%;
        }

        :host([label-position='left']) .pe-md-editor-root {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-md-editor-label {
            display: inline-flex;
            align-items: center;
            min-height: 36px;
            margin-bottom: 4px;
            font-size: 14px;
            line-height: 1.4;
            color: #303133;
            user-select: none;
            box-sizing: border-box;
        }

        :host([label-position='left']) .pe-md-editor-label {
            flex: 0 0 var(--pe-editor-label-width, auto);
            width: var(--pe-editor-label-width, auto);
            max-width: var(--pe-editor-label-width, auto);
            margin-bottom: 0;
            margin-right: 8px;
            justify-content: flex-end;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .pe-md-editor-label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
            flex-shrink: 0;
        }

        .pe-md-editor-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        .pe-md-editor {
            border: 1px solid #dcdfe6;
            border-radius: 4px;
            overflow: hidden;
            background: #fff;
            display: flex;
            flex-direction: column;
            height: 100%;
            position: relative;
        }

        .pe-md-editor:focus-within {
            border-color: var(--pe-color-primary, #409eff);
            box-shadow: 0 0 0 2px rgba(64, 158, 255, 0.1);
        }

        .pe-md-editor.is-disabled {
            background: #f5f7fa;
            cursor: not-allowed;
        }

        :host([error]) .pe-md-editor {
            border-color: var(--pe-color-danger, #ef4444);
        }

        .pe-md-editor-toolbar {
            display: flex;
            align-items: center;
            padding: 4px 8px;
            border-bottom: 1px solid #e4e7ed;
            background: #fafafa;
            gap: 2px;
            flex-shrink: 0;
            flex-wrap: wrap;
            position: relative;
        }

        .toolbar-btn {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            min-width: 32px;
            height: 32px;
            border: none;
            background: transparent;
            border-radius: 4px;
            cursor: pointer;
            font-size: 14px;
            color: #606266;
            padding: 0 6px;
            position: relative;
        }

        .toolbar-btn:hover {
            background-color: #e8eaed;
            color: #303133;
        }

        .toolbar-btn.is-active {
            background-color: #d9ecff;
            color: var(--pe-color-primary, #409eff);
        }

        .toolbar-btn:disabled {
            opacity: 0.4;
            cursor: not-allowed;
        }

        .toolbar-divider {
            display: inline-block;
            width: 1px;
            height: 20px;
            background-color: #dcdfe6;
            margin: 0 4px;
        }

        .pe-md-editor-body {
            flex: 1;
            display: flex;
            min-height: 0;
            overflow: hidden;
        }

        .pe-md-editor-body.mode-edit .pe-md-preview {
            display: none;
        }

        .pe-md-editor-body.mode-preview .pe-md-input {
            display: none;
        }

        .pe-md-editor-body.mode-split .pe-md-input {
            flex: 1;
            border-right: 1px solid #e4e7ed;
        }

        .pe-md-editor-body.mode-split .pe-md-preview {
            flex: 1;
        }

        .pe-md-input {
            flex: 1;
            display: flex;
            min-width: 0;
            min-height: 0;
        }

        .pe-md-textarea {
            flex: 1;
            width: 100%;
            box-sizing: border-box;
            border: none;
            outline: none;
            padding: 12px 16px;
            font-family: Consolas, Monaco, 'Courier New', monospace;
            font-size: 13px;
            line-height: 1.6;
            color: #303133;
            background: #fafafa;
            resize: none;
            min-height: 100px;
            display: block;
        }

        .pe-md-textarea:read-only {
            background: #f5f7fa;
            color: #9ca3af;
            cursor: not-allowed;
        }

        .pe-md-textarea::placeholder {
            color: #c0c4cc;
        }

        .pe-md-preview {
            flex: 1;
            overflow-y: auto;
            padding: 12px 16px;
            font-size: 14px;
            line-height: 1.7;
            color: #303133;
            word-break: break-word;
            background: #fff;
            min-height: 100px;
        }

        .pe-md-preview > :first-child { margin-top: 0; }
        .pe-md-preview > :last-child { margin-bottom: 0; }

        .pe-md-preview h1, .pe-md-preview h2, .pe-md-preview h3, .pe-md-preview h4 {
            margin: 16px 0 8px;
            font-weight: 600;
            line-height: 1.4;
        }
        .pe-md-preview h1 { font-size: 1.8em; }
        .pe-md-preview h2 { font-size: 1.5em; }
        .pe-md-preview h3 { font-size: 1.25em; }
        .pe-md-preview h4 { font-size: 1.1em; }
        .pe-md-preview p { margin: 8px 0; }
        .pe-md-preview ul, .pe-md-preview ol { padding-left: 24px; margin: 8px 0; }
        .pe-md-preview li { margin: 2px 0; }
        .pe-md-preview blockquote {
            margin: 8px 0;
            padding: 4px 12px;
            border-left: 3px solid #dcdfe6;
            color: #606266;
            background: #fafafa;
        }
        .pe-md-preview pre {
            padding: 8px 12px;
            overflow-x: auto;
            background: #f5f7fa;
            border-radius: 3px;
            font-family: Consolas, Monaco, monospace;
            font-size: 13px;
            line-height: 1.5;
        }
        .pe-md-preview code {
            font-family: Consolas, Monaco, monospace;
            background: #f5f7fa;
            border-radius: 3px;
            padding: 1px 4px;
            font-size: 0.9em;
        }
        .pe-md-preview pre code { padding: 0; background: none; font-size: inherit; }
        .pe-md-preview table {
            border-collapse: collapse;
            width: 100%;
            margin: 8px 0;
        }
        .pe-md-preview table td, .pe-md-preview table th {
            border: 1px solid #dcdfe6;
            padding: 6px 10px;
            min-width: 40px;
        }
        .pe-md-preview table th { background: #fafafa; font-weight: 600; }
        .pe-md-preview img { max-width: 100%; height: auto; border-radius: 4px; margin: 8px 0; }
        .pe-md-preview a { color: var(--pe-color-primary, #409eff); text-decoration: underline; }
        .pe-md-preview hr { border: none; border-top: 1px solid #e4e7ed; margin: 16px 0; }
        .pe-md-preview .pe-md-empty { color: #c0c4cc; user-select: none; }

        .pe-md-editor-msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: #6b7280;
        }

        .pe-md-editor-msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }

        .pe-md-editor-status {
            display: flex;
            align-items: center;
            padding: 4px 12px;
            border-top: 1px solid #e4e7ed;
            background: #fafafa;
            font-size: 12px;
            color: #909399;
            gap: 12px;
            flex-shrink: 0;
        }

        .pe-md-editor-status .status-item strong {
            color: #606266;
            font-weight: 500;
        }

        .pe-md-editor-status .status-right {
            margin-left: auto;
            color: #c0c4cc;
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.placeholder = '请输入 Markdown 内容...';
        this.disabled = false;
        this.readonly = false;

        this.name = '';
        this.required = false;

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';

        this.height = '360px';
        this.mode = 'split';

        this._sourceText = '';
        this._previewHtml = '';
        this._mode = 'split';

        // 格式状态
        this._activeFormats = {
            bold: false,
            italic: false,
            strike: false,
            code: false,
            link: false,
            h1: false,
            h2: false,
            h3: false,
            ul: false,
            ol: false,
            quote: false,
            codeBlock: false,
        };
        this._currentBlock = 'p';

        this._onSelectionChange = this._onSelectionChange.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        // 监听全局 selectionchange（textarea 的选区变化不触发原生事件）
        document.addEventListener('selectionchange', this._onSelectionChange);
        // 全局点击也刷新一次
        document.addEventListener('click', this._onSelectionChange, true);
        document.addEventListener('keyup', this._onSelectionChange, true);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('selectionchange', this._onSelectionChange);
        document.removeEventListener('click', this._onSelectionChange, true);
        document.removeEventListener('keyup', this._onSelectionChange, true);
    }

    updated(changedProperties) {
        if (changedProperties.has('labelWidth') || changedProperties.has('labelPosition')) {
            if (this.labelWidth) {
                this.style.setProperty('--pe-editor-label-width', this.labelWidth);
            } else if (this.labelPosition === 'left') {
                this.style.setProperty('--pe-editor-label-width', DEFAULT_LABEL_WIDTH);
            } else {
                this.style.removeProperty('--pe-editor-label-width');
            }
        }

        if (changedProperties.has('mode')) {
            const m = (this.mode || 'split').toLowerCase();
            this._mode = ['edit', 'preview', 'split'].includes(m) ? m : 'split';
        }

        if (changedProperties.has('value')) {
            if (this._sourceText !== (this.value || '')) {
                this._sourceText = this.value || '';
            }
            this._updatePreview();
            // value 变了，光标位置可能变，重新检测
            queueMicrotask(() => this._detectFormats());
        }

        // 初次挂载
        if (changedProperties.size === 0) {
            this._sourceText = this.value || '';
            this._updatePreview();
            queueMicrotask(() => this._detectFormats());
        }
    }

    // ==================== 工具 ====================

    _escapeHtml(str) {
        const div = document.createElement('div');
        div.textContent = str ?? '';
        return div.innerHTML;
    }

    _emit(type, detail) {
        if (window.Pe && typeof window.Pe.emit === 'function') {
            window.Pe.emit(this, type, detail);
            return;
        }
        this.dispatchEvent(new CustomEvent(type, {
            detail,
            bubbles: true,
            composed: true,
        }));
    }

    _getTextarea() {
        return this.renderRoot?.querySelector('.pe-md-textarea');
    }

    _updatePreview() {
        try {
            const html = marked.parse(this.value || '', {gfm: true, breaks: true});
            this._previewHtml = html || '';
        } catch (e) {
            this._previewHtml = `<p style="color:#ef4444;">Markdown 解析错误: ${this._escapeHtml(String(e && e.message || e))}</p>`;
        }
    }

    // ==================== 格式状态检测 ====================

    _onSelectionChange() {
        const textarea = this._getTextarea();
        if (!textarea) return;
        // 只有当 textarea 是当前活动元素时才检测
        const active = this.renderRoot?.activeElement || document.activeElement;
        // 光标在文本域里才更新
        if (active === textarea || textarea.matches(':focus')) {
            this._detectFormats();
        }
    }

    /**
     * 分析光标所在位置的 Markdown 格式，更新 _activeFormats 与 _currentBlock
     */
    _detectFormats() {
        const textarea = this._getTextarea();
        if (!textarea) return;

        const value = textarea.value || '';
        const cursor = textarea.selectionStart ?? 0;
        const selEnd = textarea.selectionEnd ?? cursor;

        // 选区文本
        const selectedText = value.substring(cursor, selEnd);

        // 当前行信息
        const lineStart = value.lastIndexOf('\n', cursor - 1) + 1;
        const lineEndIdx = value.indexOf('\n', cursor);
        const lineEnd = lineEndIdx === -1 ? value.length : lineEndIdx;
        const currentLine = value.substring(lineStart, lineEnd);

        const fmts = {
            bold: false,
            italic: false,
            strike: false,
            code: false,
            link: false,
            h1: false,
            h2: false,
            h3: false,
            ul: false,
            ol: false,
            quote: false,
            codeBlock: false,
        };

        // 1. 行级格式检测（基于当前行前缀）
        if (/^# /.test(currentLine)) fmts.h1 = true;
        else if (/^## /.test(currentLine)) fmts.h2 = true;
        else if (/^### /.test(currentLine)) fmts.h3 = true;
        if (/^\s*[-*+] /.test(currentLine)) fmts.ul = true;
        if (/^\s*\d+\. /.test(currentLine)) fmts.ol = true;
        if (/^\s*> /.test(currentLine)) fmts.quote = true;

        // 代码块检测：向前统计 ``` 出现次数（偶数次说明不在块内）
        const beforeCursor = value.substring(0, cursor);
        const fenceCount = (beforeCursor.match(/^```/gm) || []).length;
        if (fenceCount % 2 === 1) fmts.codeBlock = true;

        // 2. 行内格式检测
        // 优先分析"选区"或"光标所在的当前行 + 上下文窗口"
        const contextStart = Math.max(0, cursor - 80);
        const contextEnd = Math.min(value.length, Math.max(selEnd, cursor) + 80);
        const context = value.substring(contextStart, contextEnd);
        const relCursor = cursor - contextStart;
        const relSelEnd = Math.max(selEnd, cursor) - contextStart;

        // 判断光标位置是否处于某对标记之间：取光标左边最近的开标记与右边最近的闭标记，配对检查
        const checkInline = (open, close) => {
            // 选区模式下：检查选中文本是否恰好被 open/close 包裹
            if (selEnd > cursor) {
                // 先看选中的内容是否被包裹
                const beforeSel = value.substring(Math.max(0, cursor - open.length), cursor);
                const afterSel = value.substring(selEnd, Math.min(value.length, selEnd + close.length));
                if (beforeSel === open && afterSel === close) return true;
                // 或者选区就是 open...close 整体
                if (selectedText.startsWith(open) && selectedText.endsWith(close)) return true;
            }

            // 光标模式：在上下文里向左找 open，向右找 close，且中间不跨越其他 open
            const leftPart = context.substring(0, relCursor);
            const rightPart = context.substring(relCursor);

            const leftIdx = leftPart.lastIndexOf(open);
            if (leftIdx === -1) return false;
            const rightIdx = rightPart.indexOf(close);
            if (rightIdx === -1) return false;

            // 中间内容是否包含另一个 open（简单启发式）
            const between = leftPart.substring(leftIdx + open.length) + rightPart.substring(0, rightIdx);
            // 对于 ** 和 *，不要互相干扰
            if (open === '*' && between.includes('**')) return false;
            if (open === '`' && between.includes('`')) return false;

            return true;
        };

        if (checkInline('**', '**')) fmts.bold = true;
        // 斜体：单 *，避免与粗体重复
        if (!fmts.bold || selectedText.startsWith('*') && !selectedText.startsWith('**')) {
            if (checkInline('*', '*') && !checkInline('**', '**')) fmts.italic = true;
            // 也可能真的同时存在 **bold *italic***，这里简化处理：同时 active 也没关系，实际 toggle 时优先粗体
            if (checkInline('*', '*')) fmts.italic = true;
        }
        if (checkInline('~~', '~~')) fmts.strike = true;
        if (checkInline('`', '`')) fmts.code = true;

        // 链接 [text](url)：光标在 ](...) 或 [ 内
        const linkRegex = /\[([^\]]*)\]\(([^)]*)\)/g;
        let lm;
        while ((lm = linkRegex.exec(value)) !== null) {
            const linkStart = lm.index;
            const linkEnd = lm.index + lm[0].length;
            if (cursor >= linkStart && cursor <= linkEnd) {
                fmts.link = true;
                break;
            }
        }

        // 代码块也覆盖行内 code，避免误判
        if (fmts.codeBlock) {
            // 代码块内不算 bold/italic 等，但仍高亮 code block
            fmts.bold = false;
            fmts.italic = false;
            fmts.strike = false;
        }

        // 当前块
        let block = 'p';
        if (fmts.codeBlock) block = 'code-block';
        else if (fmts.h1) block = 'h1';
        else if (fmts.h2) block = 'h2';
        else if (fmts.h3) block = 'h3';
        else if (fmts.quote) block = 'quote';
        else if (fmts.ul) block = 'ul';
        else if (fmts.ol) block = 'ol';

        // 只在变化时更新，避免无谓刷新
        const same = JSON.stringify(this._activeFormats) === JSON.stringify(fmts)
            && this._currentBlock === block;
        if (!same) {
            this._activeFormats = fmts;
            this._currentBlock = block;
        }
    }

    // ==================== 输入 ====================

    _handleInput(e) {
        const newValue = e.target.value || '';
        this._sourceText = newValue;
        this.value = newValue;
        this._updatePreview();
        this._emit('pe-input', {name: this.name, value: newValue});
        this._emit('pe-change', {name: this.name, value: newValue});
        // 输入后重新检测格式
        this._detectFormats();
    }

    _handleKeydown(e) {
        if (e.key === 'Tab') {
            e.preventDefault();
            const textarea = e.target;
            const start = textarea.selectionStart;
            const end = textarea.selectionEnd;
            const value = textarea.value;
            textarea.value = value.substring(0, start) + '  ' + value.substring(end);
            textarea.selectionStart = textarea.selectionEnd = start + 2;
            this._handleInput({target: textarea});
        }
        // Ctrl+B / Ctrl+I 快捷键
        if ((e.ctrlKey || e.metaKey) && !e.shiftKey && !e.altKey) {
            if (e.key === 'b' || e.key === 'B') {
                e.preventDefault();
                this._cmdBold();
            } else if (e.key === 'i' || e.key === 'I') {
                e.preventDefault();
                this._cmdItalic();
            }
        }
    }

    // ==================== 格式操作（toggle 语义） ====================

    /**
     * 通用 toggle 包装：
     * - 若选区已被 open/close 包裹 → 去掉
     * - 否则包裹
     */
    _toggleWrap(open, close, placeholder) {
        if (this.disabled || this.readonly) return;
        const textarea = this._getTextarea();
        if (!textarea) return;

        textarea.focus();
        const start = textarea.selectionStart;
        const end = textarea.selectionEnd;
        const value = textarea.value;
        let selected = value.substring(start, end);

        // 情况 A：选区内部紧贴 open/close → 去掉（如 **abc** 中选中 abc 但光标范围含 **）
        // 先判断"选区左边紧邻 open 且右边紧邻 close"
        const before = value.substring(Math.max(0, start - open.length), start);
        const after = value.substring(end, Math.min(value.length, end + close.length));
        if (before === open && after === close) {
            const newValue = value.substring(0, start - open.length) + selected + value.substring(end + close.length);
            textarea.value = newValue;
            textarea.selectionStart = start - open.length;
            textarea.selectionEnd = start - open.length + selected.length;
            this._handleInput({target: textarea});
            return;
        }

        // 情况 B：选中的内容本身就是 open...close 包裹
        if (selected.startsWith(open) && selected.endsWith(close) && selected.length >= open.length + close.length) {
            const inner = selected.substring(open.length, selected.length - close.length);
            const newValue = value.substring(0, start) + inner + value.substring(end);
            textarea.value = newValue;
            textarea.selectionStart = start;
            textarea.selectionEnd = start + inner.length;
            this._handleInput({target: textarea});
            return;
        }

        // 情况 C：光标处已在 open/close 之间，且没选中 → 移除标记
        if (start === end) {
            // 找左边最近的 open 和右边最近的 close
            const leftPart = value.substring(0, start);
            const rightPart = value.substring(start);
            const leftIdx = leftPart.lastIndexOf(open);
            if (leftIdx !== -1) {
                const rightIdx = rightPart.indexOf(close);
                if (rightIdx !== -1) {
                    const innerStart = leftIdx + open.length;
                    const innerEnd = start + rightIdx;
                    const inner = value.substring(innerStart, innerEnd);
                    // 确保中间没有其他标记干扰（简单检查）
                    if (!inner.includes(open) && !inner.includes(close)) {
                        const newValue = value.substring(0, leftIdx) + inner + value.substring(innerEnd + close.length);
                        textarea.value = newValue;
                        textarea.selectionStart = textarea.selectionEnd = leftIdx + inner.length;
                        this._handleInput({target: textarea});
                        return;
                    }
                }
            }
        }

        // 情况 D：执行包裹
        const text = selected || placeholder || '';
        const insert = open + text + close;
        const newValue = value.substring(0, start) + insert + value.substring(end);
        textarea.value = newValue;

        if (selected) {
            // 选中原文本，不包含标记
            textarea.selectionStart = start + open.length;
            textarea.selectionEnd = start + open.length + text.length;
        } else {
            // 选中占位文字
            textarea.selectionStart = start + open.length;
            textarea.selectionEnd = start + open.length + text.length;
        }

        this._handleInput({target: textarea});
    }

    /**
     * 通用行级 toggle：
     * - 当前行/选中行已有该前缀 → 去掉
     * - 否则添加
     */
    _toggleLine(prefix, placeholder, matcher) {
        if (this.disabled || this.readonly) return;
        const textarea = this._getTextarea();
        if (!textarea) return;

        textarea.focus();
        const start = textarea.selectionStart;
        const end = textarea.selectionEnd;
        const value = textarea.value;

        const lineStart = value.lastIndexOf('\n', start - 1) + 1;
        const lineEndIdx = value.indexOf('\n', Math.max(start, end - 1));
        const lineEnd = lineEndIdx === -1 ? value.length : lineEndIdx;
        const block = value.substring(lineStart, lineEnd);
        const lines = block.split('\n');

        // 用 matcher 判断是否整块都已应用该格式
        const allApplied = lines.length > 0 && lines.every((l) => matcher.test(l));

        if (allApplied) {
            // 移除前缀
            const replaced = lines.map((l) => l.replace(matcher, '')).join('\n');
            const newValue = value.substring(0, lineStart) + replaced + value.substring(lineEnd);
            textarea.value = newValue;
            textarea.selectionStart = lineStart;
            textarea.selectionEnd = lineStart + replaced.length;
        } else {
            // 添加前缀
            const replaced = lines.map((l) => {
                if (matcher.test(l)) return l; // 已有则保留
                // 对空行也加占位
                const content = l.length ? l : (placeholder || '');
                return prefix + content;
            }).join('\n');
            const newValue = value.substring(0, lineStart) + replaced + value.substring(lineEnd);
            textarea.value = newValue;
            textarea.selectionStart = lineStart;
            textarea.selectionEnd = lineStart + replaced.length;
        }

        this._handleInput({target: textarea});
    }

    _cmdBold() {
        this._toggleWrap('**', '**', '粗体文本');
    }

    _cmdItalic() {
        // 若已有粗体状态，则从粗体中取出斜体，否则单独 * * 包裹
        const fmts = this._activeFormats;
        const textarea = this._getTextarea();
        if (!textarea) return;
        const start = textarea.selectionStart;
        const end = textarea.selectionEnd;
        const value = textarea.value;
        const selected = value.substring(start, end);

        // 复合场景：**abc** 内选中 abc → 变成 ***abc***
        if (fmts.bold && !fmts.italic && selected) {
            const before = value.substring(Math.max(0, start - 2), start);
            const after = value.substring(end, Math.min(value.length, end + 2));
            if (before === '**' && after === '**') {
                const newValue = value.substring(0, start - 2) + '***' + selected + '***' + value.substring(end + 2);
                textarea.value = newValue;
                textarea.selectionStart = start - 2;
                textarea.selectionEnd = start - 2 + '***'.length + selected.length + '***'.length;
                this._handleInput({target: textarea});
                return;
            }
        }
        this._toggleWrap('*', '*', '斜体文本');
    }

    _cmdStrike() {
        this._toggleWrap('~~', '~~', '删除线');
    }

    _cmdCode() {
        this._toggleWrap('`', '`', '代码');
    }

    _cmdH1() {
        this._toggleLine('# ', '标题', /^# /);
    }

    _cmdH2() {
        this._toggleLine('## ', '标题', /^## /);
    }

    _cmdH3() {
        this._toggleLine('### ', '标题', /^### /);
    }

    _cmdUl() {
        this._toggleLine('- ', '列表项', /^\s*[-*+] /);
    }

    _cmdOl() {
        // 有序列表：判断时用正则，添加时从 1 开始
        if (this.disabled || this.readonly) return;
        const textarea = this._getTextarea();
        if (!textarea) return;
        textarea.focus();
        const start = textarea.selectionStart;
        const end = textarea.selectionEnd;
        const value = textarea.value;
        const lineStart = value.lastIndexOf('\n', start - 1) + 1;
        const lineEndIdx = value.indexOf('\n', Math.max(start, end - 1));
        const lineEnd = lineEndIdx === -1 ? value.length : lineEndIdx;
        const block = value.substring(lineStart, lineEnd);
        const lines = block.split('\n');
        const matcher = /^\s*\d+\. /;
        const allApplied = lines.length > 0 && lines.every((l) => matcher.test(l));

        let replaced;
        if (allApplied) {
            replaced = lines.map((l) => l.replace(matcher, '')).join('\n');
        } else {
            replaced = lines.map((l, i) => {
                if (matcher.test(l)) return l;
                return `${i + 1}. ${l || '列表项'}`;
            }).join('\n');
        }
        const newValue = value.substring(0, lineStart) + replaced + value.substring(lineEnd);
        textarea.value = newValue;
        textarea.selectionStart = lineStart;
        textarea.selectionEnd = lineStart + replaced.length;
        this._handleInput({target: textarea});
    }

    _cmdQuote() {
        this._toggleLine('> ', '引用内容', /^> /);
    }

    _cmdCodeBlock() {
        if (this.disabled || this.readonly) return;
        const textarea = this._getTextarea();
        if (!textarea) return;
        textarea.focus();
        const start = textarea.selectionStart;
        const end = textarea.selectionEnd;
        const value = textarea.value;
        const selected = value.substring(start, end);

        // 已处于代码块 → 移除外层 ```
        const beforeFence = value.substring(0, start);
        const fenceCount = (beforeFence.match(/^```/gm) || []).length;
        if (fenceCount % 2 === 1) {
            // 找到最近的 ``` 开始与结束
            const lastOpen = beforeFence.lastIndexOf('```');
            const afterPart = value.substring(end);
            const closeIdx = afterPart.indexOf('```');
            if (lastOpen !== -1 && closeIdx !== -1) {
                const closeAbs = end + closeIdx;
                const inner = value.substring(lastOpen + 3, closeAbs).replace(/^\n/, '').replace(/\n$/, '');
                const newValue = value.substring(0, lastOpen) + inner + value.substring(closeAbs + 3);
                textarea.value = newValue;
                textarea.selectionStart = lastOpen;
                textarea.selectionEnd = lastOpen + inner.length;
                this._handleInput({target: textarea});
                return;
            }
        }

        const text = selected || '代码块';
        const insert = '```\n' + text + '\n```';
        const newValue = value.substring(0, start) + insert + value.substring(end);
        textarea.value = newValue;
        textarea.selectionStart = start + 4;
        textarea.selectionEnd = start + 4 + text.length;
        this._handleInput({target: textarea});
    }

    _cmdLink() {
        if (this.disabled || this.readonly) return;
        const textarea = this._getTextarea();
        if (!textarea) return;
        textarea.focus();
        const start = textarea.selectionStart;
        const end = textarea.selectionEnd;
        const value = textarea.value;
        const selected = value.substring(start, end);

        // 已处于链接中 → 移除
        const fmts = this._activeFormats;
        if (fmts.link) {
            // 找到光标所在的 [..](..) 并移除
            const linkRegex = /\[([^\]]*)\]\(([^)]*)\)/g;
            let lm;
            while ((lm = linkRegex.exec(value)) !== null) {
                const ls = lm.index;
                const le = lm.index + lm[0].length;
                if (start >= ls && start <= le) {
                    const text = lm[1] || lm[2];
                    const newValue = value.substring(0, ls) + text + value.substring(le);
                    textarea.value = newValue;
                    textarea.selectionStart = ls;
                    textarea.selectionEnd = ls + text.length;
                    this._handleInput({target: textarea});
                    return;
                }
            }
        }

        const text = selected || '链接文字';
        const insert = `[${text}](https://)`;
        const newValue = value.substring(0, start) + insert + value.substring(end);
        textarea.value = newValue;
        // 选中 url 部分
        const urlStart = start + text.length + 3;
        textarea.selectionStart = urlStart;
        textarea.selectionEnd = urlStart + 'https://'.length;
        this._handleInput({target: textarea});
    }

    _cmdImage() {
        if (this.disabled || this.readonly) return;
        const textarea = this._getTextarea();
        if (!textarea) return;
        textarea.focus();
        const start = textarea.selectionStart;
        const end = textarea.selectionEnd;
        const value = textarea.value;
        const selected = value.substring(start, end);
        const text = selected || '图片描述';
        const insert = `![${text}](https://)`;
        const newValue = value.substring(0, start) + insert + value.substring(end);
        textarea.value = newValue;
        const urlStart = start + text.length + 4;
        textarea.selectionStart = urlStart;
        textarea.selectionEnd = urlStart + 'https://'.length;
        this._handleInput({target: textarea});
    }

    _cmdHr() {
        if (this.disabled || this.readonly) return;
        const textarea = this._getTextarea();
        if (!textarea) return;
        textarea.focus();
        const start = textarea.selectionStart;
        const end = textarea.selectionEnd;
        const value = textarea.value;
        const insert = (start > 0 && value[start - 1] !== '\n' ? '\n' : '') + '\n---\n';
        const newValue = value.substring(0, start) + insert + value.substring(end);
        textarea.value = newValue;
        textarea.selectionStart = textarea.selectionEnd = start + insert.length;
        this._handleInput({target: textarea});
    }

    // ==================== 模式切换 ====================

    _setMode(mode) {
        if (this.disabled || this.readonly) {
            if (mode !== 'preview') return;
        }
        this._mode = mode;
        if (this.mode !== mode) {
            this.mode = mode;
        }
    }

    // ==================== 公共方法 ====================

    getText() {
        return this.value || '';
    }

    getHTML() {
        try {
            return marked.parse(this.value || '', {gfm: true, breaks: true});
        } catch (e) {
            return '';
        }
    }

    setValue(val) {
        this.value = val || '';
        this._sourceText = this.value;
        this._updatePreview();
        queueMicrotask(() => this._detectFormats());
    }

    clear() {
        this.setValue('');
        this._emit('pe-input', {name: this.name, value: ''});
        this._emit('pe-change', {name: this.name, value: ''});
    }

    focus() {
        this._getTextarea()?.focus();
    }

    blur() {
        this._getTextarea()?.blur();
    }

    // ==================== 渲染 ====================

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label class="pe-md-editor-label ${this.required ? 'is-required' : ''}" @click=${() => this.focus()}>
                ${this.label}
            </label>
        `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;
        return html`
            <div class="pe-md-editor-msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    renderToolbar() {
        if (this.readonly) return null;

        const f = this._activeFormats;
        const isMode = (m) => this._mode === m ? 'is-active' : '';

        return html`
            <div class="pe-md-editor-toolbar">
                <button class="toolbar-btn ${f.bold ? 'is-active' : ''}" @click=${() => this._cmdBold()}
                        title="加粗 (Ctrl+B)" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}><b>B</b></button>
                <button class="toolbar-btn ${f.italic ? 'is-active' : ''}" @click=${() => this._cmdItalic()}
                        title="斜体 (Ctrl+I)" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}><i>I</i></button>
                <button class="toolbar-btn ${f.strike ? 'is-active' : ''}" @click=${() => this._cmdStrike()}
                        title="删除线" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}><s>S</s></button>
                <button class="toolbar-btn ${f.code ? 'is-active' : ''}" @click=${() => this._cmdCode()}
                        title="行内代码" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>&lt;/&gt;</button>
                <span class="toolbar-divider"></span>

                <button class="toolbar-btn ${f.h1 ? 'is-active' : ''}" @click=${() => this._cmdH1()}
                        title="标题 1" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>H1</button>
                <button class="toolbar-btn ${f.h2 ? 'is-active' : ''}" @click=${() => this._cmdH2()}
                        title="标题 2" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>H2</button>
                <button class="toolbar-btn ${f.h3 ? 'is-active' : ''}" @click=${() => this._cmdH3()}
                        title="标题 3" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>H3</button>
                <span class="toolbar-divider"></span>

                <button class="toolbar-btn ${f.ul ? 'is-active' : ''}" @click=${() => this._cmdUl()}
                        title="无序列表" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>•</button>
                <button class="toolbar-btn ${f.ol ? 'is-active' : ''}" @click=${() => this._cmdOl()}
                        title="有序列表" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>1.</button>
                <button class="toolbar-btn ${f.quote ? 'is-active' : ''}" @click=${() => this._cmdQuote()}
                        title="引用" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>"</button>
                <button class="toolbar-btn ${f.codeBlock ? 'is-active' : ''}" @click=${() => this._cmdCodeBlock()}
                        title="代码块" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>{ }</button>
                <span class="toolbar-divider"></span>

                <button class="toolbar-btn ${f.link ? 'is-active' : ''}" @click=${() => this._cmdLink()}
                        title="插入链接" ?disabled=${this.disabled}
                        @mousedown=${(e) => e.preventDefault()}>
                    <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor"
                         stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                        <path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"></path>
                        <path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"></path>
                    </svg>
                </button>
                <button class="toolbar-btn" @click=${() => this._cmdImage()} title="插入图片"
                        ?disabled=${this.disabled} @mousedown=${(e) => e.preventDefault()}>
                    <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor"
                         stroke-width="1.8"
                         stroke-linecap="round" stroke-linejoin="round">
                        <rect x="3" y="3" width="18" height="18" rx="2" ry="2"></rect>
                        <circle cx="8.5" cy="8.5" r="1.5"></circle>
                        <polyline points="21 15 16 10 5 21"></polyline>
                    </svg>
                </button>
                <button class="toolbar-btn" @click=${() => this._cmdHr()} title="分割线"
                        ?disabled=${this.disabled} @mousedown=${(e) => e.preventDefault()}>—</button>
                <span class="toolbar-divider"></span>

                <button class="toolbar-btn ${isMode('edit')}" @click=${() => this._setMode('edit')}
                        title="编辑模式">✏️</button>
                <button class="toolbar-btn ${isMode('split')}" @click=${() => this._setMode('split')}
                        title="分栏模式">◫</button>
                <button class="toolbar-btn ${isMode('preview')}" @click=${() => this._setMode('preview')}
                        title="预览模式">👁</button>
            </div>
        `;
    }

    renderBody() {
        const modeClass = `mode-${this._mode}`;
        return html`
            <div class="pe-md-editor-body ${modeClass}">
                <div class="pe-md-input">
                    <textarea
                            class="pe-md-textarea"
                            .value=${this._sourceText || this.value || ''}
                            placeholder=${this.placeholder || ''}
                            ?readonly=${this.disabled || this.readonly}
                            spellcheck="false"
                            @input=${this._handleInput}
                            @keydown=${this._handleKeydown}
                            @click=${() => this._detectFormats()}
                            @keyup=${() => this._detectFormats()}
                            @select=${() => this._detectFormats()}
                    ></textarea>
                </div>
                <div class="pe-md-preview">
                    ${this._previewHtml
            ? html`<div .innerHTML=${this._previewHtml}></div>`
            : html`<span class="pe-md-empty">${this.placeholder || '预览区域'}</span>`}
                </div>
            </div>
        `;
    }

    renderStatus() {
        const text = this.value || '';
        const lines = text ? text.split('\n').length : 0;
        const chars = text.length;
        const modeLabel = this._mode === 'edit' ? '编辑' : (this._mode === 'preview' ? '预览' : '分栏');
        return html`
            <div class="pe-md-editor-status">
                <span class="status-item">字符数: <strong>${chars}</strong></span>
                <span class="status-item">行数: <strong>${lines}</strong></span>
                <span class="status-right">${modeLabel}模式</span>
            </div>
        `;
    }

    render() {
        return html`
            <div class="pe-md-editor-root">
                ${this.renderLabel()}

                <div class="pe-md-editor-field">
                    <div class="pe-md-editor ${this.disabled ? 'is-disabled' : ''}"
                         style="${this.height ? `height:${this.height};` : ''}">
                        ${this.renderToolbar()}
                        ${this.renderBody()}
                        ${this.renderStatus()}
                    </div>

                    ${this.renderMessage()}
                </div>
            </div>
        `;
    }
}

Pe.define('pe-md-editor', PeMdEditor);