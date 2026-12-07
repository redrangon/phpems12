// components/base/pe-upload.js

import {html, css} from 'lit';

class PeUpload extends Pe.LitElement {
    static properties = {
        accept: {type: String},
        multiple: {type: Boolean},
        maxSize: {type: Number},
        disabled: {type: Boolean, reflect: true},
        fileList: {type: Array},
        _dragOver: {state: true},
    };

    static styles = css`
        :host {
            display: block;
        }

        :host([disabled]) {
            opacity: 0.6;
            pointer-events: none;
        }

        .pe-upload-area {
            border: 2px dashed var(--pe-border-color, #d1d5db);
            border-radius: var(--pe-border-radius, 6px);
            padding: var(--pe-spacing-2xl, 32px);
            text-align: center;
            cursor: pointer;
            transition: border-color 0.2s, background 0.2s;
        }

        .pe-upload-area:hover,
        .pe-upload-area.drag-over {
            border-color: var(--pe-primary, #3b82f6);
            background: rgba(59, 130, 246, 0.04);
        }

        .pe-upload-icon {
            font-size: 40px;
            color: var(--pe-text-secondary, #9ca3af);
            margin-bottom: 8px;
        }

        .pe-upload-text {
            font-size: var(--pe-font-size-sm, 14px);
            color: var(--pe-text-secondary, #6b7280);
        }

        .pe-upload-text em {
            color: var(--pe-primary, #3b82f6);
            font-style: normal;
        }

        .pe-upload-hint {
            font-size: var(--pe-font-size-xs, 12px);
            color: var(--pe-text-placeholder, #9ca3af);
            margin-top: 4px;
        }

        input[type="file"] {
            display: none;
        }

        .pe-upload-list {
            margin-top: var(--pe-spacing-md, 12px);
            display: flex;
            flex-direction: column;
            gap: 6px;
        }

        .pe-upload-file {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 8px 12px;
            background: var(--pe-bg-secondary, #f9fafb);
            border-radius: var(--pe-border-radius, 4px);
            font-size: var(--pe-font-size-sm, 14px);
        }

        .pe-upload-file-name {
            flex: 1;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
            margin-right: 8px;
        }

        .pe-upload-file-size {
            color: var(--pe-text-secondary, #6b7280);
            font-size: var(--pe-font-size-xs, 12px);
            margin-right: 8px;
            flex-shrink: 0;
        }

        .pe-upload-file-remove {
            border: none;
            background: transparent;
            color: var(--pe-danger, #ef4444);
            cursor: pointer;
            font-size: 16px;
            padding: 0 4px;
            line-height: 1;
        }

        .pe-upload-file-remove:hover {
            color: #dc2626;
        }
    `;

    constructor() {
        super();
        this.accept = '';
        this.multiple = false;
        this.maxSize = 0; // 0 表示不限制，单位 MB
        this.disabled = false;
        this.fileList = [];
        this._dragOver = false;
    }

    get _input() {
        return this.shadowRoot.querySelector('input[type="file"]');
    }

    handleClick() {
        if (!this.disabled) {
            this._input.click();
        }
    }

    handleFileChange(e) {
        this._addFiles(e.target.files);
        e.target.value = '';
    }

    handleDragOver(e) {
        e.preventDefault();
        if (!this.disabled) {
            this._dragOver = true;
        }
    }

    handleDragLeave() {
        this._dragOver = false;
    }

    handleDrop(e) {
        e.preventDefault();
        this._dragOver = false;
        if (!this.disabled) {
            this._addFiles(e.dataTransfer.files);
        }
    }

    _addFiles(rawFiles) {
        const files = Array.from(rawFiles);
        const newFiles = [];

        for (const file of files) {
            if (this.maxSize > 0 && file.size > this.maxSize * 1024 * 1024) {
                Pe.emit(this, 'pe-error', {
                    file,
                    reason: 'size',
                    message: `文件 "${file.name}" 超过大小限制 (${this.maxSize}MB)`
                });
                continue;
            }
            newFiles.push(file);
        }

        if (newFiles.length > 0) {
            this.fileList = this.multiple ? [...this.fileList, ...newFiles] : newFiles.slice(0, 1);
            Pe.emit(this, 'pe-change', {fileList: this.fileList});
        }
    }

    removeFile(index) {
        const removed = this.fileList[index];
        this.fileList = this.fileList.filter((_, i) => i !== index);
        Pe.emit(this, 'pe-remove', {file: removed, fileList: this.fileList});
        Pe.emit(this, 'pe-change', {fileList: this.fileList});
    }

    _formatSize(bytes) {
        if (bytes < 1024) return bytes + ' B';
        if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + ' KB';
        return (bytes / (1024 * 1024)).toFixed(1) + ' MB';
    }

    render() {
        const areaClass = `pe-upload-area${this._dragOver ? ' drag-over' : ''}`;

        return html`
            <div
                    class=${areaClass}
                    @click=${this.handleClick}
                    @dragover=${this.handleDragOver}
                    @dragleave=${this.handleDragLeave}
                    @drop=${this.handleDrop}
            >
                <div class="pe-upload-icon">⬆</div>
                <div class="pe-upload-text">
                    将文件拖到此处，或 <em>点击上传</em>
                </div>
                <div class="pe-upload-hint">
                    ${this.accept ? `支持格式：${this.accept}` : ''}
                    ${this.maxSize > 0 ? ` 单文件不超过 ${this.maxSize}MB` : ''}
                </div>
            </div>

            <input
                    type="file"
                    .accept=${this.accept}
                    ?multiple=${this.multiple}
                    @change=${this.handleFileChange}
            />

            ${this.fileList.length > 0 ? html`
                <div class="pe-upload-list">
                    ${this.fileList.map((file, i) => html`
                        <div class="pe-upload-file">
                            <span class="pe-upload-file-name">${file.name}</span>
                            <span class="pe-upload-file-size">${this._formatSize(file.size)}</span>
                            <button
                                    class="pe-upload-file-remove"
                                    type="button"
                                    @click=${() => this.removeFile(i)}
                            >×
                            </button>
                        </div>
                    `)}
                </div>
            ` : ''}
        `;
    }
}

Pe.define('pe-upload', PeUpload);