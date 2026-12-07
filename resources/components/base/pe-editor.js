// components/base/pe-editor.js
import {html, css} from 'lit';
import {getCsrfToken} from '../core/pe-request.js';

let _uid = 0;
const nextId = () => `pe-editor-${++_uid}`;

const DEFAULT_LABEL_WIDTH = '80px';

// 粘贴清洗白名单
const PASTE_ALLOWED_TAGS = new Set([
    'P', 'BR', 'B', 'STRONG', 'I', 'EM', 'U', 'S', 'STRIKE',
    'SUB', 'SUP',
    'UL', 'OL', 'LI',
    'H1', 'H2', 'H3', 'H4', 'H5', 'H6',
    'IMG', 'BLOCKQUOTE', 'CODE', 'PRE',
    'SPAN', 'FONT','A',
    'TABLE', 'THEAD', 'TBODY', 'TR', 'TD', 'TH',
]);

// 粘贴时允许保留的属性
const PASTE_ALLOWED_ATTRS = {
    A: ['href', 'target', 'rel'],
    IMG: ['src', 'width', 'height', 'style'],
    SPAN: ['style'],
    FONT: ['color'],
    TD: ['colspan', 'rowspan'],
    TH: ['colspan', 'rowspan'],
    TABLE: ['style'],
};

// 文字颜色预设
const TEXT_COLORS = [
    '#303133', '#606266', '#909399', '#c0c4cc',
    '#f56c6c', '#e6a23c', '#67c23a', '#409eff',
    '#9c27b0', '#ff9800', '#795548', '#000000',
];

// 颜色面板尺寸（与 CSS 保持一致）
const COLOR_PANEL_WIDTH = 200;
const COLOR_PANEL_HEIGHT = 260;
const COLOR_PANEL_PADDING = 8;

// 链接面板尺寸
const LINK_PANEL_WIDTH = 280;
const LINK_PANEL_HEIGHT = 160;

class PeEditor extends Pe.LitElement {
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
        rules: {type: String},

        height: {type: String},

        // ---- 内部状态 ----
        _activeFormats: {state: true},
        _currentBlock: {state: true},
        _isInternalUpdate: {state: true},
        _colorPanelVisible: {state: true},
        _colorPanelTop: {state: true},
        _colorPanelLeft: {state: true},
        _currentColor: {state: true},
        _currentBgColor: {state: true},
        _sourceMode: {state: true},
        _sourceHtml: {state: true},

        // 链接面板状态
        _linkPanelVisible: {state: true},
        _linkPanelTop: {state: true},
        _linkPanelLeft: {state: true},
        _linkUrl: {state: true},
        _linkText: {state: true},
        _linkTarget: {state: true},
        _linkEditMode: {state: true},
        _linkRange: {state: false},
        _linkAnchorElement: {state: false},
    };

    static styles = css`
        :host {
            display: block;
            width: 100%;
            font-family: inherit;
            --pe-editor-label-width: auto;
        }

        .pe-editor-root {
            display: flex;
            flex-direction: column;
            width: 100%;
        }

        :host([label-position='left']) .pe-editor-root {
            flex-direction: row;
            align-items: flex-start;
        }

        .pe-editor-label {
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

        :host([label-position='left']) .pe-editor-label {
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

        .pe-editor-label.is-required::after {
            content: '*';
            color: var(--pe-color-danger, #ef4444);
            margin-left: 2px;
            flex-shrink: 0;
        }

        .pe-editor-field {
            flex: 1 1 auto;
            min-width: 0;
            display: flex;
            flex-direction: column;
        }

        .pe-editor {
            border: 1px solid #dcdfe6;
            border-radius: 4px;
            overflow: hidden;
            background: #fff;
            display: flex;
            flex-direction: column;
            height: 100%;
            position: relative;
        }

        .pe-editor:focus-within {
            border-color: var(--pe-color-primary, #409eff);
            box-shadow: 0 0 0 2px rgba(64, 158, 255, 0.1);
        }

        .pe-editor.is-disabled {
            background: #f5f7fa;
            cursor: not-allowed;
        }

        .pe-editor.is-readonly {
            border-color: #e4e7ed;
        }

        :host([error]) .pe-editor {
            border-color: var(--pe-color-danger, #ef4444);
        }

        .pe-editor-toolbar {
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
            width: 32px;
            height: 32px;
            border: none;
            background: transparent;
            border-radius: 4px;
            cursor: pointer;
            font-size: 14px;
            color: #606266;
            padding: 0;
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

        .toolbar-btn svg {
            display: block;
        }

        .toolbar-btn .color-bar {
            position: absolute;
            bottom: 4px;
            left: 8px;
            right: 8px;
            height: 3px;
            border-radius: 1px;
            background: currentColor;
        }

        .toolbar-select {
            height: 32px;
            padding: 0 8px;
            border: 1px solid #dcdfe6;
            border-radius: 4px;
            background: #fff;
            font-size: 13px;
            color: #606266;
            cursor: pointer;
        }

        .toolbar-select:focus {
            border-color: var(--pe-color-primary, #409eff);
        }

        .toolbar-divider {
            display: inline-block;
            width: 1px;
            height: 20px;
            background-color: #dcdfe6;
            margin: 0 4px;
        }

        .file-input {
            display: none;
        }

        .pe-editor-content {
            flex: 1;
            overflow-y: auto;
            padding: 12px 16px;
            font-size: 14px;
            line-height: 1.7;
            color: #303133;
            outline: none;
            min-height: 100px;
            word-break: break-word;
        }

        .pe-editor-content:empty::before {
            content: attr(data-placeholder);
            color: #c0c4cc;
            pointer-events: none;
        }

        .pe-editor-content img {
            max-width: 100%;
            height: auto;
            border-radius: 4px;
            margin: 8px 0;
            cursor: pointer;
            transition: outline 0.15s;
        }

        .pe-editor-content blockquote {
            margin: 8px 0;
            padding: 4px 12px;
            border-left: 3px solid #dcdfe6;
            color: #606266;
            background: #fafafa;
        }

        .pe-editor-content pre,
        .pe-editor-content code {
            font-family: Consolas, Monaco, monospace;
            background: #f5f7fa;
            border-radius: 3px;
        }

        .pe-editor-content pre {
            padding: 8px 12px;
            overflow-x: auto;
        }

        .pe-editor-content code {
            padding: 1px 4px;
        }

        .pe-editor-content sub,
        .pe-editor-content sup {
            font-size: 0.75em;
        }

        .pe-editor-content table {
            border-collapse: collapse;
            width: 100%;
            margin: 8px 0;
        }

        .pe-editor-content table td,
        .pe-editor-content table th {
            border: 1px solid #dcdfe6;
            padding: 6px 10px;
            min-width: 40px;
        }

        /* ---- 源码模式 ---- */

        .pe-source-textarea {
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

        .pe-source-textarea:read-only {
            background: #f5f7fa;
            color: #9ca3af;
            cursor: not-allowed;
        }

        .pe-editor-msg {
            margin-top: 4px;
            font-size: 12px;
            line-height: 1.4;
            color: #6b7280;
        }

        .pe-editor-msg.is-error {
            color: var(--pe-color-danger, #ef4444);
        }

        /* ---- 颜色面板（相对 .pe-editor 定位）---- */

        .pe-color-panel {
            position: absolute;
            z-index: 300;
            background: #fff;
            border: 1px solid #dcdfe6;
            border-radius: 6px;
            box-shadow: 0 4px 16px rgba(0, 0, 0, 0.12);
            padding: 10px;
            width: 200px;
            max-width: calc(100% - 16px);
            max-height: 320px;
            overflow-y: auto;
            box-sizing: border-box;
        }

        .pe-color-panel .panel-title {
            font-size: 12px;
            color: #909399;
            margin-bottom: 6px;
        }

        .pe-color-panel .color-grid {
            display: grid;
            grid-template-columns: repeat(6, 1fr);
            gap: 6px;
            margin-bottom: 8px;
        }

        .pe-color-panel .color-swatch {
            width: 22px;
            height: 22px;
            border-radius: 3px;
            border: 1px solid #e4e7ed;
            cursor: pointer;
            padding: 0;
            position: relative;
        }

        .pe-color-panel .color-swatch:hover {
            transform: scale(1.1);
        }

        .pe-color-panel .color-swatch.is-active {
            box-shadow: 0 0 0 2px var(--pe-color-primary, #409eff);
        }

        .pe-color-panel .color-custom {
            display: flex;
            align-items: center;
            gap: 6px;
            padding-top: 8px;
            border-top: 1px solid #f0f2f5;
        }

        .pe-color-panel .color-custom input[type="color"] {
            width: 28px;
            height: 24px;
            padding: 0;
            border: 1px solid #dcdfe6;
            border-radius: 3px;
            cursor: pointer;
            background: none;
        }

        .pe-color-panel .color-clear {
            display: flex;
            align-items: center;
            justify-content: center;
            width: 24px;
            height: 24px;
            border: 1px solid #dcdfe6;
            border-radius: 3px;
            background: #fff;
            cursor: pointer;
            font-size: 12px;
            color: #909399;
        }

        .pe-editor-content a {
            color: var(--pe-color-primary, #409eff);
            text-decoration: underline;
            cursor: pointer;
        }

        /* ---- 链接面板 ---- */

        .pe-link-panel {
            position: absolute;
            z-index: 300;
            background: #fff;
            border: 1px solid #dcdfe6;
            border-radius: 6px;
            box-shadow: 0 4px 16px rgba(0, 0, 0, 0.12);
            padding: 12px;
            width: 280px;
            max-width: calc(100% - 16px);
            box-sizing: border-box;
        }

        .pe-link-panel .panel-title {
            font-size: 12px;
            color: #909399;
            margin-bottom: 8px;
        }

        .pe-link-panel .form-row {
            display: flex;
            align-items: center;
            margin-bottom: 8px;
            gap: 6px;
        }

        .pe-link-panel .form-row label {
            flex: 0 0 48px;
            font-size: 12px;
            color: #606266;
            text-align: right;
        }

        .pe-link-panel .form-row input[type="text"],
        .pe-link-panel .form-row select {
            flex: 1;
            height: 28px;
            padding: 0 8px;
            border: 1px solid #dcdfe6;
            border-radius: 4px;
            font-size: 13px;
            color: #303133;
            outline: none;
            box-sizing: border-box;
            min-width: 0;
        }

        .pe-link-panel .form-row input[type="text"]:focus,
        .pe-link-panel .form-row select:focus {
            border-color: var(--pe-color-primary, #409eff);
        }

        .pe-link-panel .panel-actions {
            display: flex;
            justify-content: flex-end;
            gap: 8px;
            margin-top: 12px;
        }

        .pe-link-panel .panel-actions button {
            height: 28px;
            padding: 0 12px;
            border: 1px solid #dcdfe6;
            border-radius: 4px;
            background: #fff;
            font-size: 13px;
            color: #606266;
            cursor: pointer;
        }

        .pe-link-panel .panel-actions button:hover {
            border-color: var(--pe-color-primary, #409eff);
            color: var(--pe-color-primary, #409eff);
        }

        .pe-link-panel .panel-actions button.is-primary {
            background: var(--pe-color-primary, #409eff);
            border-color: var(--pe-color-primary, #409eff);
            color: #fff;
        }

        .pe-link-panel .panel-actions button.is-primary:hover {
            opacity: 0.9;
            color: #fff;
        }

        .pe-link-panel .panel-actions button.is-danger {
            color: var(--pe-color-danger, #ef4444);
            border-color: #fbc4c4;
        }

        .pe-link-panel .panel-actions button.is-danger:hover {
            background: #fef0f0;
        }

        /* ---- 图片拖拽手柄 ---- */

        .pe-image-overlay {
            position: absolute;
            border: 2px solid var(--pe-color-primary, #409eff);
            pointer-events: none;
            z-index: 100;
            box-sizing: border-box;
        }

        .pe-image-handle {
            position: absolute;
            width: 8px;
            height: 8px;
            background: #fff;
            border: 1.5px solid var(--pe-color-primary, #409eff);
            border-radius: 50%;
            pointer-events: auto;
            box-sizing: border-box;
        }

        .pe-image-handle[data-dir='nw'] {
            top: -5px;
            left: -5px;
            cursor: nwse-resize;
        }

        .pe-image-handle[data-dir='n'] {
            top: -5px;
            left: 50%;
            margin-left: -4px;
            cursor: ns-resize;
        }

        .pe-image-handle[data-dir='ne'] {
            top: -5px;
            right: -5px;
            cursor: nesw-resize;
        }

        .pe-image-handle[data-dir='e'] {
            top: 50%;
            right: -5px;
            margin-top: -4px;
            cursor: ew-resize;
        }

        .pe-image-handle[data-dir='se'] {
            bottom: -5px;
            right: -5px;
            cursor: nwse-resize;
        }

        .pe-image-handle[data-dir='s'] {
            bottom: -5px;
            left: 50%;
            margin-left: -4px;
            cursor: ns-resize;
        }

        .pe-image-handle[data-dir='sw'] {
            bottom: -5px;
            left: -5px;
            cursor: nesw-resize;
        }

        .pe-image-handle[data-dir='w'] {
            top: 50%;
            left: -5px;
            margin-top: -4px;
            cursor: ew-resize;
        }
    `;

    constructor() {
        super();
        this.value = '';
        this.placeholder = '请输入内容...';
        this.disabled = false;
        this.readonly = false;

        this.name = '';
        this.required = false;

        this.label = '';
        this.labelPosition = 'top';
        this.labelWidth = '';
        this.help = '';
        this.error = '';
        this.rules = '';

        this.height = '240px';

        this._activeFormats = {};
        this._currentBlock = 'p';
        this._isInternalUpdate = false;
        this._selectedImage = null;
        this._dragState = null;

        this._colorPanelVisible = false;
        this._colorPanelTop = 0;
        this._colorPanelLeft = 0;
        this._currentColor = '#303133';
        this._currentBgColor = '';

        this._sourceMode = false;
        this._sourceHtml = '';

        // 链接面板
        this._linkPanelVisible = false;
        this._linkPanelTop = 0;
        this._linkPanelLeft = 0;
        this._linkUrl = '';
        this._linkText = '';
        this._linkTarget = '_blank';
        this._linkEditMode = 'insert';
        this._linkRange = null;
        this._linkAnchorElement = null;

        this._onDocumentMouseDown = this._onDocumentMouseDown.bind(this);
    }

    connectedCallback() {
        super.connectedCallback();
        document.addEventListener('mousedown', this._onDocumentMouseDown, true);
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        document.removeEventListener('mousedown', this._onDocumentMouseDown, true);
        this._clearImageSelection();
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

        // 源码模式下的 value 同步：如果外部改 value 而当前在源码模式
        if (changedProperties.has('value') && this._sourceMode) {
            if (this._sourceHtml !== (this.value || '')) {
                this._sourceHtml = this.value || '';
            }
        }

        // 可视化模式下的 value 同步
        if (changedProperties.has('value') && !this._isInternalUpdate && !this._sourceMode) {
            const editor = this._getEditor();
            if (editor && editor.innerHTML !== (this.value || '')) {
                let range = null;
                const isFocused =
                    this.renderRoot.activeElement === editor ||
                    document.activeElement === editor;

                if (isFocused) {
                    const selection = window.getSelection();
                    if (selection && selection.rangeCount > 0) {
                        const r = selection.getRangeAt(0);
                        if (editor.contains(r.startContainer) && editor.contains(r.endContainer)) {
                            range = r.cloneRange();
                        }
                    }
                }

                editor.innerHTML = this.value || '';

                if (range) {
                    try {
                        const selection = window.getSelection();
                        selection.removeAllRanges();
                        selection.addRange(range);
                    } catch (e) { /* ignore */
                    }
                }
            }
        }

        this._isInternalUpdate = false;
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

    _getEditor() {
        return this.renderRoot?.querySelector('.pe-editor-content');
    }

    _syncValue() {
        if (this._sourceMode) {
            this._emit('pe-input', {name: this.name, value: this._sourceHtml});
            this._emit('pe-change', {name: this.name, value: this._sourceHtml});
            return;
        }
        const editor = this._getEditor();
        if (editor) this._handleInput({target: editor});
    }

    // ==================== 编辑命令 ====================

    _handleInput(e) {
        const newValue = e.target.innerHTML;
        this._isInternalUpdate = true;
        this.value = newValue;
        this._emit('pe-input', {name: this.name, value: this.value});
        this._emit('pe-change', {name: this.name, value: this.value});
    }

    _execCommand(command, value = null) {
        if (this.disabled || this.readonly) return;
        if (this._sourceMode) return;

        const editor = this._getEditor();
        editor?.focus();
        document.execCommand(command, false, value);
        if (editor) {
            this._handleInput({target: editor});
        }
        this.updateComplete.then(() => this._updateActiveFormats());
    }

    _handleKeydown(e) {
        if (e.key === 'Tab') {
            e.preventDefault();
            this._execCommand(e.shiftKey ? 'outdent' : 'indent');
        }
    }

    _handlePaste(e) {
        const items = e.clipboardData?.items;
        if (!items) return;

        for (let i = 0; i < items.length; i++) {
            if (items[i].type.indexOf('image') !== -1) {
                e.preventDefault();
                const blob = items[i].getAsFile();
                this._uploadImage(blob);
                return;
            }
        }

        const html = e.clipboardData.getData('text/html');
        if (html) {
            e.preventDefault();
            const cleaned = this._cleanPastedHtml(html);
            document.execCommand('insertHTML', false, cleaned);
            this._syncValue();
        }
    }

    _handleDrop(e) {
        e.preventDefault();
        e.stopPropagation();
        const files = e.dataTransfer?.files;
        if (files && files.length > 0) {
            Array.from(files).forEach((file) => {
                if (file.type.startsWith('image/')) {
                    this._uploadImage(file);
                }
            });
        }
    }

    _updateActiveFormats() {
        const editor = this._getEditor();
        if (!editor) return;

        // 优先用 ShadowRoot 的 getSelection（Chrome/Edge）
        let selection = null;
        if (this.renderRoot && typeof this.renderRoot.getSelection === 'function') {
            selection = this.renderRoot.getSelection();
        }
        if (!selection || selection.rangeCount === 0) {
            selection = window.getSelection();
        }
        if (!selection || selection.rangeCount === 0) return;

        const range = selection.getRangeAt(0);

        // 用 closest 反查 editor，不依赖 contains 的节点引用一致性
        let startNode = range.startContainer;
        if (startNode.nodeType === Node.TEXT_NODE) {
            startNode = startNode.parentElement;
        }
        const rangeEditor = startNode?.closest?.('.pe-editor-content');
        if (!rangeEditor) {
            // 选区不在编辑器里
            this._activeFormats = {};
            return;
        }

        try {
            this._activeFormats = {
                bold: document.queryCommandState('bold'),
                italic: document.queryCommandState('italic'),
                underline: document.queryCommandState('underline'),
                strikeThrough: document.queryCommandState('strikeThrough'),
                subscript: document.queryCommandState('subscript'),
                superscript: document.queryCommandState('superscript'),
                insertUnorderedList: document.queryCommandState('insertUnorderedList'),
                insertOrderedList: document.queryCommandState('insertOrderedList'),
                //justifyLeft: document.queryCommandState('justifyLeft'),
                justifyCenter: document.queryCommandState('justifyCenter'),
                justifyRight: document.queryCommandState('justifyRight'),
                justifyFull: document.queryCommandState('justifyFull'),
            };
            this._currentColor = document.queryCommandValue('foreColor') || '#303133';
            const block = (document.queryCommandValue('formatBlock') || 'p').toLowerCase();
            this._currentBlock = ['p', 'h1', 'h2', 'h3', 'div'].includes(block) ? block : 'p';
        } catch (e) {
            console.log(e);
        }
    }

    // ==================== 源码模式 ====================

    _toggleSourceMode() {
        if (this.disabled || this.readonly) return;

        if (!this._sourceMode) {
            const editor = this._getEditor();
            if (!editor) return;

            // 进入源码模式前清理 overlay / 面板
            this._clearImageSelection();
            this._colorPanelVisible = false;
            this._linkPanelVisible = false;

            this._sourceHtml = editor.innerHTML || '';
            this._sourceMode = true;
        } else {
            // 退出源码模式
            const textarea = this.renderRoot.querySelector('.pe-source-textarea');
            const html = textarea ? textarea.value : this._sourceHtml;

            this._sourceMode = false;

            // 等 render 完成，DOM 里出现 .pe-editor-content 后再写回
            this.updateComplete.then(() => {
                const editor = this._getEditor();
                if (editor) {
                    editor.innerHTML = html;
                    this._isInternalUpdate = true;
                    this._handleInput({target: editor});
                }
            });
        }
    }

    _handleSourceInput(e) {
        const html = e.target.value;
        this._sourceHtml = html;
        this._isInternalUpdate = true;
        this.value = html;
        this._emit('pe-input', {name: this.name, value: html});
        this._emit('pe-change', {name: this.name, value: html});
    }

    // ==================== 文字颜色 ====================

    _showColorPanel(e) {
        if (this._sourceMode) return;

        const btn = e.currentTarget;
        const btnRect = btn.getBoundingClientRect();
        const editorEl = this.renderRoot.querySelector('.pe-editor');
        if (!editorEl) return;
        const editorRect = editorEl.getBoundingClientRect();

        // 右对齐：面板右边缘 = 按钮右边缘
        let left = (btnRect.right - editorRect.left) - COLOR_PANEL_WIDTH;

        // 左侧越界兜底
        if (left < COLOR_PANEL_PADDING) left = COLOR_PANEL_PADDING;
        // 右侧越界兜底
        if (left + COLOR_PANEL_WIDTH > editorRect.width - COLOR_PANEL_PADDING) {
            left = editorRect.width - COLOR_PANEL_WIDTH - COLOR_PANEL_PADDING;
        }
        // 极窄编辑器兜底
        if (left < COLOR_PANEL_PADDING) left = COLOR_PANEL_PADDING;

        // 垂直方向：优先向下，空间不够向上
        let top = btnRect.bottom - editorRect.top + 4;
        if (top + COLOR_PANEL_HEIGHT > editorRect.height) {
            const upTop = btnRect.top - editorRect.top - COLOR_PANEL_HEIGHT - 4;
            top = upTop >= 0 ? upTop : 4;
        }

        this._colorPanelTop = top;
        this._colorPanelLeft = left;
        this._colorPanelVisible = true;
    }

    _applyColor(color) {
        if (!color) return;
        if (this._sourceMode) return;
        try {
            document.execCommand('styleWithCSS', false, true);
        } catch (e) { /* ignore */
        }
        this._execCommand('foreColor', color);
        this._currentColor = color;
        this._colorPanelVisible = false;
    }

    _applyBgColor(color) {
        if (!color) return;
        if (this._sourceMode) return;
        try {
            document.execCommand('styleWithCSS', false, true);
            document.execCommand('hiliteColor', false, color);
        } catch (e) {
            document.execCommand('backColor', false, color);
        }
        this._currentBgColor = color;
        this._colorPanelVisible = false;
        this._syncValue();
    }

    _clearColor() {
        if (this._sourceMode) return;
        this._execCommand('removeFormat');
        this._currentColor = '#303133';
        this._currentBgColor = '';
        this._colorPanelVisible = false;
    }

    _handleColorInput(e) {
        const color = e.target.value;
        if (color) {
            this._applyColor(color);
        }
    }

    // ==================== 链接 ====================

    // 获取选区（优先 ShadowRoot 的 getSelection，兼容 Shadow DOM 内的 contenteditable）
    _getSelection() {
        if (this.renderRoot && typeof this.renderRoot.getSelection === 'function') {
            const shadowSelection = this.renderRoot.getSelection();
            if (shadowSelection) return shadowSelection;
        }
        return window.getSelection();
    }

    _getSelectedAnchor() {
        const selection = this._getSelection();
        if (!selection || selection.rangeCount === 0) return null;

        const range = selection.getRangeAt(0);
        let node = range.startContainer;
        if (node.nodeType === Node.TEXT_NODE) {
            node = node.parentElement;
        }
        return node?.closest?.('a') || null;
    }

    _showLinkPanel(e) {
        e.preventDefault();
        e.stopPropagation();
        if (this._sourceMode) return;
        if (this.disabled || this.readonly) return;

        // 关闭颜色面板
        this._colorPanelVisible = false;

        const btn = e.currentTarget;
        const btnRect = btn.getBoundingClientRect();
        const editorEl = this.renderRoot.querySelector('.pe-editor');
        if (!editorEl) return;
        const editorRect = editorEl.getBoundingClientRect();

        // 水平位置：面板左边缘与按钮左边缘对齐，越界兜底
        let left = btnRect.left - editorRect.left;
        if (left + LINK_PANEL_WIDTH > editorRect.width - COLOR_PANEL_PADDING) {
            left = editorRect.width - LINK_PANEL_WIDTH - COLOR_PANEL_PADDING;
        }
        if (left < COLOR_PANEL_PADDING) left = COLOR_PANEL_PADDING;

        // 垂直方向：优先向下，空间不够向上
        let top = btnRect.bottom - editorRect.top + 4;
        if (top + LINK_PANEL_HEIGHT > editorRect.height) {
            const upTop = btnRect.top - editorRect.top - LINK_PANEL_HEIGHT - 4;
            top = upTop >= 0 ? upTop : 4;
        }

        this._linkPanelTop = top;
        this._linkPanelLeft = left;

        // 判断是编辑已有链接还是插入新链接
        const anchor = this._getSelectedAnchor();
        if (anchor) {
            this._linkEditMode = 'edit';
            this._linkUrl = anchor.getAttribute('href') || '';
            this._linkText = anchor.textContent || '';
            this._linkTarget = anchor.getAttribute('target') || '_blank';
            // 保存 anchor 引用，避免焦点离开编辑器后选区丢失导致无法定位
            this._linkAnchorElement = anchor;
        } else {
            this._linkEditMode = 'insert';
            this._linkUrl = '';
            this._linkTarget = '_blank';

            // 记录当前选区（优先用 ShadowRoot 的 getSelection）
            let selection = null;
            if (this.renderRoot && typeof this.renderRoot.getSelection === 'function') {
                selection = this.renderRoot.getSelection();
            }
            if (!selection || selection.rangeCount === 0) {
                selection = window.getSelection();
            }
            if (selection && selection.rangeCount > 0) {
                const range = selection.getRangeAt(0);
                const editor = this._getEditor();
                if (editor && editor.contains(range.startContainer)) {
                    this._linkRange = range.cloneRange();
                    this._linkText = range.toString() || '';
                } else {
                    this._linkRange = null;
                    this._linkText = '';
                }
            } else {
                this._linkRange = null;
                this._linkText = '';
            }
        }

        this._linkPanelVisible = true;

        // 面板渲染后聚焦 URL 输入框
        this.updateComplete.then(() => {
            const input = this.renderRoot.querySelector('.pe-link-url-input');
            if (input) {
                input.focus();
                input.select();
            }
        });
    }

    _hideLinkPanel() {
        this._linkPanelVisible = false;
        this._linkRange = null;
        this._linkAnchorElement = null;
    }

    _normalizeUrl(url) {
        const trimmed = (url || '').trim();
        if (!trimmed) return '';
        // 如果已经带有协议或相对路径，直接返回
        if (/^(https?:\/\/|mailto:|tel:|#|\/|\.\/|\.\.\/)/i.test(trimmed)) {
            return trimmed;
        }
        // 其他情况默认补全 https://
        return `https://${trimmed}`;
    }

    _confirmLink() {
        const url = this._normalizeUrl(this._linkUrl);
        if (!url) {
            const input = this.renderRoot.querySelector('.pe-link-url-input');
            if (input) input.focus();
            return;
        }

        const editor = this._getEditor();
        if (!editor) return;

        const target = this._linkTarget || '_blank';
        const rel = target === '_blank' ? 'noopener noreferrer' : '';

        if (this._linkEditMode === 'edit') {
            // 优先使用保存的 anchor 引用（避免焦点丢失后选区丢失导致 _getSelectedAnchor 返回 null）
            const anchor = this._linkAnchorElement || this._getSelectedAnchor();
            if (anchor) {
                anchor.setAttribute('href', url);
                anchor.setAttribute('target', target);
                if (rel) {
                    anchor.setAttribute('rel', rel);
                } else {
                    anchor.removeAttribute('rel');
                }
                // 编辑模式下同步修改链接文字
                if (this._linkText && anchor.textContent !== this._linkText) {
                    anchor.textContent = this._linkText;
                }
                this._hideLinkPanel();
                this._isInternalUpdate = true;
                this._handleInput({target: editor});
                return;
            }
        }

        // 插入模式
        editor.focus();

        const text = this._linkText || url;
        const safeUrl = this._escapeHtml(url);
        const safeText = this._escapeHtml(text);
        const relAttr = rel ? ` rel="${rel}"` : '';
        const linkHtml = `<a href="${safeUrl}" target="${this._escapeHtml(target)}"${relAttr}>${safeText}</a>`;

        if (this._linkRange) {
            // 有选区：把选中文字替换为链接
            let selection = null;
            if (this.renderRoot && typeof this.renderRoot.getSelection === 'function') {
                selection = this.renderRoot.getSelection();
            }
            if (!selection || selection.rangeCount === 0) {
                selection = window.getSelection();
            }
            if (selection) {
                selection.removeAllRanges();
                selection.addRange(this._linkRange);
            }
            document.execCommand('insertHTML', false, linkHtml);
        } else {
            // 无选区：在光标处插入链接
            document.execCommand('insertHTML', false, linkHtml);
        }

        this._hideLinkPanel();
        this._isInternalUpdate = true;
        this._handleInput({target: editor});
    }

    _removeLink() {
        // 优先使用保存的 anchor 引用（避免焦点丢失后选区丢失）
        const anchor = this._linkAnchorElement || this._getSelectedAnchor();
        if (anchor) {
            // 用文字替换链接节点，保留内容
            const parent = anchor.parentNode;
            while (anchor.firstChild) {
                parent.insertBefore(anchor.firstChild, anchor);
            }
            parent.removeChild(anchor);
            parent.normalize?.();
            this._syncValue();
        }
        this._hideLinkPanel();
    }

    // ==================== 图片 ====================
    _replaceUploadingImage(tempId, url) {
        const editor = this._getEditor();
        if (!editor) return;
        const img = editor.querySelector(`img[data-uploading="${tempId}"]`);
        if (!img) return;
        img.setAttribute('src', url);
        img.removeAttribute('data-uploading');
        img.style.opacity = '';
        // 同步 value
        this._isInternalUpdate = true;
        this._handleInput({target: editor});
    }

    _removeUploadingImage(tempId) {
        const editor = this._getEditor();
        if (!editor) return;
        const img = editor.querySelector(`img[data-uploading="${tempId}"]`);
        if (img) img.remove();
        this._isInternalUpdate = true;
        this._handleInput({target: editor});
    }

    _setUploadError(message) {
        this.error = message;
        Pe.emit(this, 'pe-error', {
            name: this.name,
            reason: 'upload',
            message,
        });
    }
    async _uploadImage(file) {
        if (this._sourceMode) return;
        if (!file || !file.type.startsWith('image/')) return;

        // 1. 外部注入的 uploadImage 优先（兼容旧用法）
        if (typeof this.uploadImage === 'function') {
            try {
                const url = await this.uploadImage(file);
                if (url) {
                    const safeUrl = this._escapeHtml(url);
                    this._execCommand('insertHTML', `<img src="${safeUrl}" style="max-width:100%;height:auto;" />`);
                }
            } catch (e) {
                console.error('[pe-editor] 图片上传失败:', e);
                this._setUploadError('图片上传失败');
            }
            return;
        }

        // 2. 默认：本地 base64 占位 + 上传到服务器
        const tempId = `pe-img-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;

        // 先插入 base64 占位图（上传中状态）
        await new Promise((resolve) => {
            const reader = new FileReader();
            reader.onload = (e) => {
                const base64 = e.target.result;
                const html = `<img src="${base64}" data-uploading="${tempId}" style="max-width:100%;height:auto;opacity:0.6;" />`;
                this._execCommand('insertHTML', html);
                resolve();
            };
            reader.onerror = () => resolve();
            reader.readAsDataURL(file);
        });

        // 3. 上传到服务器
        try {
            const formData = new FormData();
            formData.append('file', file);

            const csrf = getCsrfToken();
            const headers = csrf ? {'X-CSRF-Token': csrf} : {};
            const res = await fetch('./index.php/attach/app/upload', {
                method: 'POST',
                body: formData,
                headers,
            });
            const data = await res.json();

            if (data.code === 200 && data.data && data.data.path) {
                const url = data.data.path;
                // 把占位图替换成真实 URL
                this._replaceUploadingImage(tempId, url);
                this.error = '';
                Pe.emit(this, 'pe-change', {name: this.name, value: this.value});
            } else {
                // 上传失败：移除占位图，报错
                this._removeUploadingImage(tempId);
                const msg = data.message || '上传失败';
                this._setUploadError(msg);
            }
        } catch (err) {
            this._removeUploadingImage(tempId);
            this._setUploadError('上传失败，请重试');
        }
    }

    _handleFileSelect(e) {
        const files = e.target.files;
        if (files && files.length > 0) {
            Array.from(files).forEach((file) => {
                if (file.type.startsWith('image/')) {
                    this._uploadImage(file);
                }
            });
        }
        e.target.value = '';
    }

    _handleContentClick(e) {
        if (e.target.tagName === 'IMG') {
            this._selectImage(e.target);
            e.preventDefault();
            e.stopPropagation();
        }
    }

    _onDocumentMouseDown(e) {
        const path = e.composedPath ? e.composedPath() : [];

        // 点击链接面板内部，不处理
        const inLinkPanel = path.some((n) => n && n.classList && n.classList.contains('pe-link-panel'));
        if (inLinkPanel) return;

        // 如果链接面板开着，点击其他位置关闭
        if (this._linkPanelVisible) {
            const clickedLinkBtn = path.some((n) => n && n.classList && n.classList.contains('toolbar-link-btn'));
            if (!clickedLinkBtn) {
                this._hideLinkPanel();
            }
            return;
        }

        // 点击颜色面板内部，不处理
        const inColorPanel = path.some((n) => n && n.classList && n.classList.contains('pe-color-panel'));
        if (inColorPanel) return;

        // 如果颜色面板开着，点击其他位置关闭
        if (this._colorPanelVisible) {
            const clickedColorBtn = path.some((n) => n && n.classList && n.classList.contains('toolbar-color-btn'));
            if (!clickedColorBtn) {
                this._colorPanelVisible = false;
            }
            return;
        }

        // 图片选中处理
        if (!this._selectedImage) return;

        const inOverlay = path.some((n) => n && n.classList && n.classList.contains('pe-image-overlay'));
        if (inOverlay) return;

        const img = path.find((n) => n && n.tagName === 'IMG');
        if (img && this._getEditor()?.contains(img)) return;

        this._clearImageSelection();
    }

    _selectImage(img) {
        this._clearImageSelection();
        this._selectedImage = img;
        img.classList.add('is-selected');
        this._positionImageOverlay();
    }

    _clearImageSelection() {
        if (this._selectedImage) {
            this._selectedImage.classList.remove('is-selected');
            this._selectedImage = null;
        }
        this._dragState = null;
        const overlay = this.renderRoot?.querySelector('.pe-image-overlay');
        if (overlay) overlay.remove();
    }

    _positionImageOverlay() {
        const img = this._selectedImage;
        if (!img) return;

        const editor = this._getEditor();
        if (!editor) return;

        const container = editor.closest('.pe-editor') || editor.parentNode;
        const containerRect = container.getBoundingClientRect();
        const imgRect = img.getBoundingClientRect();

        const old = this.renderRoot?.querySelector('.pe-image-overlay');
        if (old) old.remove();

        const overlay = document.createElement('div');
        overlay.className = 'pe-image-overlay';
        overlay.style.left = `${imgRect.left - containerRect.left}px`;
        overlay.style.top = `${imgRect.top - containerRect.top}px`;
        overlay.style.width = `${imgRect.width}px`;
        overlay.style.height = `${imgRect.height}px`;

        overlay.addEventListener('mousedown', (e) => e.stopPropagation());

        ['nw', 'n', 'ne', 'e', 'se', 's', 'sw', 'w'].forEach((dir) => {
            const handle = document.createElement('div');
            handle.className = 'pe-image-handle';
            handle.dataset.dir = dir;
            handle.addEventListener('mousedown', (e) => this._onImageDragStart(e, dir));
            overlay.appendChild(handle);
        });

        container.appendChild(overlay);
    }

    _onImageDragStart(e, dir) {
        e.preventDefault();
        e.stopPropagation();

        const img = this._selectedImage;
        if (!img) return;

        const startX = e.clientX;
        const startY = e.clientY;
        const startWidth = img.getBoundingClientRect().width;
        const startHeight = img.getBoundingClientRect().height;
        const ratio = startWidth / startHeight;

        this._dragState = {dir, img, startX, startY, startWidth, startHeight, ratio};

        const onMove = (ev) => this._onImageDragMove(ev);
        const onUp = () => {
            document.removeEventListener('mousemove', onMove);
            document.removeEventListener('mouseup', onUp);
            this._dragState = null;
            this._positionImageOverlay();
            this._syncValue();
        };

        document.addEventListener('mousemove', onMove);
        document.addEventListener('mouseup', onUp);
    }

    _onImageDragMove(e) {
        const s = this._dragState;
        if (!s) return;

        const dx = e.clientX - s.startX;
        const dy = e.clientY - s.startY;

        let newWidth = s.startWidth;
        let newHeight = s.startHeight;

        switch (s.dir) {
            case 'e':
                newWidth = s.startWidth + dx;
                break;
            case 'w':
                newWidth = s.startWidth - dx;
                break;
            case 's':
                newHeight = s.startHeight + dy;
                break;
            case 'n':
                newHeight = s.startHeight - dy;
                break;
            case 'se':
                newWidth = s.startWidth + dx;
                newHeight = s.startHeight + dy;
                break;
            case 'sw':
                newWidth = s.startWidth - dx;
                newHeight = s.startHeight + dy;
                break;
            case 'ne':
                newWidth = s.startWidth + dx;
                newHeight = s.startHeight - dy;
                break;
            case 'nw':
                newWidth = s.startWidth - dx;
                newHeight = s.startHeight - dy;
                break;
        }

        if (s.dir.length === 2) {
            if (Math.abs(dx) > Math.abs(dy)) {
                newHeight = newWidth / s.ratio;
            } else {
                newWidth = newHeight * s.ratio;
            }
        }

        newWidth = Math.max(20, newWidth);
        newHeight = Math.max(20, newHeight);

        s.img.style.width = `${Math.round(newWidth)}px`;
        s.img.style.height = `${Math.round(newHeight)}px`;
        s.img.removeAttribute('width');
        s.img.removeAttribute('height');

        this._positionImageOverlay();
    }

    // ==================== 粘贴清洗 ====================

    _cleanPastedHtml(html) {
        const div = document.createElement('div');
        div.innerHTML = html;

        const walk = (node) => {
            const children = Array.from(node.childNodes);
            for (const child of children) {
                if (child.nodeType !== 1) continue;

                const tag = child.tagName;
                if (!PASTE_ALLOWED_TAGS.has(tag)) {
                    while (child.firstChild) {
                        node.insertBefore(child.firstChild, child);
                    }
                    node.removeChild(child);
                    continue;
                }

                const allowed = PASTE_ALLOWED_ATTRS[tag] || [];
                for (const attr of Array.from(child.attributes)) {
                    const name = attr.name.toLowerCase();
                    if (!allowed.includes(name)) {
                        child.removeAttribute(attr.name);
                    }
                }

                walk(child);
            }
        };

        walk(div);
        return div.innerHTML;
    }

    // ==================== 公共方法 ====================

    getText() {
        if (this._sourceMode) {
            const div = document.createElement('div');
            div.innerHTML = this._sourceHtml;
            return div.innerText;
        }
        const editor = this._getEditor();
        return editor ? editor.innerText : '';
    }

    getHTML() {
        if (this._sourceMode) return this._sourceHtml;
        const editor = this._getEditor();
        return editor ? editor.innerHTML : '';
    }

    clear() {
        this._colorPanelVisible = false;
        this._clearImageSelection();

        if (this._sourceMode) {
            this._sourceHtml = '';
            this.value = '';
            this._emit('pe-input', {name: this.name, value: ''});
            this._emit('pe-change', {name: this.name, value: ''});
            return;
        }

        const editor = this._getEditor();
        if (editor) {
            editor.innerHTML = '';
            this._handleInput({target: editor});
        }
    }

    reset() {
        this.value = '';
        this.error = '';
        this._colorPanelVisible = false;
        this._clearImageSelection();

        if (this._sourceMode) {
            this._sourceHtml = '';
            return;
        }

        const editor = this._getEditor();
        if (editor) editor.innerHTML = '';
    }

    focus() {
        if (this._sourceMode) {
            this.renderRoot.querySelector('.pe-source-textarea')?.focus();
            return;
        }
        this._getEditor()?.focus();
    }

    blur() {
        if (this._sourceMode) {
            this.renderRoot.querySelector('.pe-source-textarea')?.blur();
            return;
        }
        this._getEditor()?.blur();
    }

    // ==================== 渲染 ====================

    renderLabel() {
        if (!this.label) return null;
        return html`
            <label class="pe-editor-label ${this.required ? 'is-required' : ''}" @click=${() => this.focus()}>
                ${this.label}
            </label>
        `;
    }

    renderMessage() {
        const msg = this.error || this.help;
        if (!msg) return null;
        return html`
            <div class="pe-editor-msg ${this.error ? 'is-error' : ''}">
                ${msg}
            </div>
        `;
    }

    renderToolbar() {
        if (this.readonly) return null;

        const isActive = (fmt) => (this._activeFormats[fmt] ? 'is-active' : '');
        const srcDisabled = this.disabled;

        return html`
            <div class="pe-editor-toolbar">
                ${!this._sourceMode ? html`
                    <select
                            class="toolbar-select"
                            .value="${this._currentBlock || 'p'}"
                            @change="${(e) => {
                                this._execCommand('formatBlock', `<${e.target.value.toUpperCase()}>`);
                            }}"
                    >
                        <option value="p">正文</option>
                        <option value="h1">标题 1</option>
                        <option value="h2">标题 2</option>
                        <option value="h3">标题 3</option>
                    </select>
                    <span class="toolbar-divider"></span>

                    <button class="toolbar-btn ${isActive('bold')}" @click="${() => this._execCommand('bold')}"
                            title="加粗" @mousedown="${(e) => e.preventDefault()}"><b>B</b></button>
                    <button class="toolbar-btn ${isActive('italic')}" @click="${() => this._execCommand('italic')}"
                            title="斜体" @mousedown="${(e) => e.preventDefault()}"><i>I</i></button>
                    <button class="toolbar-btn ${isActive('underline')}"
                            @click="${() => this._execCommand('underline')}"
                            title="下划线" @mousedown="${(e) => e.preventDefault()}"><u>U</u></button>
                    <button class="toolbar-btn ${isActive('strikeThrough')}"
                            @click="${() => this._execCommand('strikeThrough')}" title="删除线" @mousedown="${(e) => e.preventDefault()}"><s>S</s></button>
                    <span class="toolbar-divider"></span>

                    <button class="toolbar-btn ${isActive('superscript')}"
                            @click="${() => this._execCommand('superscript')}" title="上标" @mousedown="${(e) => e.preventDefault()}">x²
                    </button>
                    <button class="toolbar-btn ${isActive('subscript')}"
                            @click="${() => this._execCommand('subscript')}"
                            title="下标" @mousedown="${(e) => e.preventDefault()}">x₂
                    </button>
                    <span class="toolbar-divider"></span>

                    <button class="toolbar-btn ${isActive('insertUnorderedList')}"
                            @click="${() => this._execCommand('insertUnorderedList')}" title="无序列表">☰
                    </button>
                    <button class="toolbar-btn ${isActive('insertOrderedList')}"
                            @click="${() => this._execCommand('insertOrderedList')}" title="有序列表">1.
                    </button>
                    <span class="toolbar-divider"></span>

                    <!-- 新增：对齐 -->
                    <button class="toolbar-btn ${isActive('justifyLeft')}"
                            @click="${() => this._execCommand('justifyLeft')}" title="左对齐" @mousedown="${(e) => e.preventDefault()}">
                        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor"
                             stroke-width="1.8" stroke-linecap="round">
                            <line x1="3" y1="6" x2="21" y2="6"></line>
                            <line x1="3" y1="12" x2="15" y2="12"></line>
                            <line x1="3" y1="18" x2="21" y2="18"></line>
                        </svg>
                    </button>
                    <button class="toolbar-btn ${isActive('justifyCenter')}"
                            @click="${() => this._execCommand('justifyCenter')}" title="居中" @mousedown="${(e) => e.preventDefault()}">
                        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor"
                             stroke-width="1.8" stroke-linecap="round">
                            <line x1="3" y1="6" x2="21" y2="6"></line>
                            <line x1="6" y1="12" x2="18" y2="12"></line>
                            <line x1="3" y1="18" x2="21" y2="18"></line>
                        </svg>
                    </button>
                    <button class="toolbar-btn ${isActive('justifyRight')}"
                            @click="${() => this._execCommand('justifyRight')}" title="右对齐" @mousedown="${(e) => e.preventDefault()}">
                        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor"
                             stroke-width="1.8" stroke-linecap="round">
                            <line x1="3" y1="6" x2="21" y2="6"></line>
                            <line x1="9" y1="12" x2="21" y2="12"></line>
                            <line x1="3" y1="18" x2="21" y2="18"></line>
                        </svg>
                    </button>
                    <button class="toolbar-btn ${isActive('justifyFull')}"
                            @click="${() => this._execCommand('justifyFull')}" title="两端对齐">
                        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor"
                             stroke-width="1.8" stroke-linecap="round">
                            <line x1="3" y1="6" x2="21" y2="6"></line>
                            <line x1="3" y1="12" x2="21" y2="12"></line>
                            <line x1="3" y1="18" x2="21" y2="18"></line>
                        </svg>
                    </button>
                    <span class="toolbar-divider"></span>

                    <button class="toolbar-btn toolbar-color-btn" @click="${this._showColorPanel}" title="文字颜色">
                        <span style="font-weight:600;">A</span>
                        <span class="color-bar" style="background:${this._currentColor || '#303133'};"></span>
                    </button>

                    <button class="toolbar-btn" @click="${() => this.renderRoot.querySelector('.file-input').click()}"
                            title="上传图片">
                        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor"
                             stroke-width="1.8"
                             stroke-linecap="round" stroke-linejoin="round">
                            <rect x="3" y="3" width="18" height="18" rx="2" ry="2"></rect>
                            <circle cx="8.5" cy="8.5" r="1.5"></circle>
                            <polyline points="21 15 16 10 5 21"></polyline>
                        </svg>
                    </button>
                    <button class="toolbar-btn toolbar-link-btn" @click="${this._showLinkPanel}" title="插入链接" @mousedown="${(e) => e.preventDefault()}">
                        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor"
                             stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                            <path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"></path>
                            <path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"></path>
                        </svg>
                    </button>
                    <input class="file-input" type="file" accept="image/*" @change="${this._handleFileSelect}"/>
                    <span class="toolbar-divider"></span>
                ` : ''}

                <button
                        class="toolbar-btn ${this._sourceMode ? 'is-active' : ''}"
                        @click="${() => this._toggleSourceMode()}"
                        ?disabled="${srcDisabled}"
                        title="${this._sourceMode ? '退出源码模式' : '源码模式'}"
                >
                    <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2"
                         stroke-linecap="round" stroke-linejoin="round">
                        <polyline points="16 18 22 12 16 6"></polyline>
                        <polyline points="8 6 2 12 8 18"></polyline>
                    </svg>
                </button>
            </div>
        `;
    }

    renderColorPanel() {
        if (!this._colorPanelVisible) return null;
        if (this._sourceMode) return null;

        return html`
            <div class="pe-color-panel" style="top:${this._colorPanelTop}px;left:${this._colorPanelLeft}px;">
                <div class="panel-title">文字颜色</div>
                <div class="color-grid">
                    ${TEXT_COLORS.map((color) => html`
                        <button
                                class="color-swatch ${this._currentColor === color ? 'is-active' : ''}"
                                style="background:${color};"
                                @click="${() => this._applyColor(color)}"
                                title="${color}"
                        ></button>
                    `)}
                </div>

                <div class="panel-title">背景颜色</div>
                <div class="color-grid">
                    ${TEXT_COLORS.map((color) => html`
                        <button
                                class="color-swatch ${this._currentBgColor === color ? 'is-active' : ''}"
                                style="background:${color};"
                                @click="${() => this._applyBgColor(color)}"
                                title="${color}"
                        ></button>
                    `)}
                </div>

                <div class="color-custom">
                    <input type="color" .value="${this._currentColor}" @change="${this._handleColorInput}"
                           title="自定义颜色"/>
                    <button class="color-clear" @click="${() => this._clearColor()}" title="清除格式">清</button>
                </div>
            </div>
        `;
    }

    renderLinkPanel() {
        if (!this._linkPanelVisible) return null;
        if (this._sourceMode) return null;

        const isEdit = this._linkEditMode === 'edit';

        return html`
            <div class="pe-link-panel" style="top:${this._linkPanelTop}px;left:${this._linkPanelLeft}px;"
                 @mousedown="${(e) => e.stopPropagation()}">
                <div class="panel-title">${isEdit ? '编辑链接' : '插入链接'}</div>

                <div class="form-row">
                    <label>地址</label>
                    <input
                            type="text"
                            class="pe-link-url-input"
                            placeholder="https://example.com"
                            .value="${this._linkUrl}"
                            @input="${(e) => this._linkUrl = e.target.value}"
                            @keydown="${(e) => {
                                if (e.key === 'Enter') {
                                    e.preventDefault();
                                    this._confirmLink();
                                } else if (e.key === 'Escape') {
                                    e.preventDefault();
                                    this._hideLinkPanel();
                                }
                            }}"
                    />
                </div>

                <div class="form-row">
                    <label>文字</label>
                    <input
                            type="text"
                            placeholder="链接文字（留空则使用地址）"
                            .value="${this._linkText}"
                            @input="${(e) => this._linkText = e.target.value}"
                            @keydown="${(e) => {
                                if (e.key === 'Enter') {
                                    e.preventDefault();
                                    this._confirmLink();
                                } else if (e.key === 'Escape') {
                                    e.preventDefault();
                                    this._hideLinkPanel();
                                }
                            }}"
                    />
                </div>

                <div class="form-row">
                    <label>打开</label>
                    <select @change="${(e) => this._linkTarget = e.target.value}">
                        <option value="_blank" ?selected="${this._linkTarget === '_blank'}">新窗口</option>
                        <option value="_self" ?selected="${this._linkTarget === '_self'}">当前窗口</option>
                    </select>
                </div>

                <div class="panel-actions">
                    ${isEdit ? html`
                        <button class="is-danger" @click="${() => this._removeLink()}">移除</button>
                    ` : ''}
                    <button @click="${() => this._hideLinkPanel()}">取消</button>
                    <button class="is-primary" @click="${() => this._confirmLink()}">确定</button>
                </div>
            </div>
        `;
    }

    renderContent() {
        if (this._sourceMode) {
            return html`
                <textarea
                        class="pe-source-textarea"
                        .value="${this._sourceHtml}"
                        ?readonly="${this.disabled || this.readonly}"
                        spellcheck="false"
                        @input="${this._handleSourceInput}"
                ></textarea>
            `;
        }

        return html`
            <div
                    class="pe-editor-content"
                    contenteditable="${!this.disabled && !this.readonly}"
                    data-placeholder="${this.placeholder}"
                    @input="${this._handleInput}"
                    @keydown="${this._handleKeydown}"
                    @keyup="${() => this._updateActiveFormats()}"
                    @mouseup="${() => this._updateActiveFormats()}"
                    @click="${this._handleContentClick}"
                    @paste="${this._handlePaste}"
                    @drop="${this._handleDrop}"
                    @dragover="${(e) => {
                        e.preventDefault();
                        e.stopPropagation();
                    }}"
                    @scroll="${() => {
                        if (this._selectedImage) this._positionImageOverlay();
                    }}"
            ></div>
        `;
    }

    render() {
        return html`
            <div class="pe-editor-root">
                ${this.renderLabel()}

                <div class="pe-editor-field">
                    <div
                            class="pe-editor ${this.disabled ? 'is-disabled' : ''} ${this.readonly ? 'is-readonly' : ''}"
                            style="${this.height ? `height:${this.height};` : ''}"
                    >
                        ${this.renderToolbar()}
                        ${this.renderContent()}
                        ${this.renderColorPanel()}
                        ${this.renderLinkPanel()}
                    </div>

                    ${this.renderMessage()}
                </div>
            </div>
        `;
    }
}

Pe.define('pe-editor', PeEditor);