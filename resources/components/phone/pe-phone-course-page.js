// components/phone/pe-phone-course-page.js
// 手机端课程内容区：接收课程节点，按 coursetype 渲染视频 / Markdown / HTML。
// 与 base pe-course-page 的字段约定保持一致，只把桌面阅读区改成手机单列。

import {html, css, nothing} from 'lit';
import {unsafeHTML} from 'lit/directives/unsafe-html.js';
import {marked} from '../../markdown/marked.esm.js';
import '../base/pe-video.js';

class PePhoneCoursePage extends Pe.LitElement {
    static properties = {
        course: {type: Object},
        autoplay: {type: Boolean},
        noSeek: {type: Boolean, attribute: 'no-seek'},
        loop: {type: Boolean},
        muted: {type: Boolean},
        emptyText: {type: String, attribute: 'empty-text'},
    };

    static styles = css`
        :host {
            display: block;
            font-family: var(--pe-font-family, sans-serif);
            color: var(--pe-phone-text, #1f2937);
        }

        .course-page {
            background: #fff;
            border-radius: 16px;
            overflow: hidden;
        }

        .course-head {
            padding: 14px 16px 10px;
            border-bottom: 1px solid #f3f4f6;
        }

        .course-title {
            margin: 0;
            font-size: 18px;
            line-height: 1.45;
            font-weight: 650;
            color: #111827;
        }

        .course-meta {
            display: flex;
            flex-wrap: wrap;
            gap: 6px 12px;
            margin-top: 6px;
            color: #9ca3af;
            font-size: 12px;
        }

        .course-video {
            padding: 10px 12px 0;
        }

        .course-body {
            padding: 14px 16px 20px;
            font-size: 15px;
            line-height: 1.75;
            color: #374151;
            overflow-wrap: anywhere;
        }

        .course-body :where(img, video, iframe) {
            max-width: 100%;
            height: auto;
        }

        .course-empty {
            padding: 40px 16px;
            color: #9ca3af;
            font-size: 13px;
            text-align: center;
        }
    `;

    constructor() {
        super();
        this.course = null;
        this.autoplay = false;
        this.noSeek = false;
        this.loop = false;
        this.muted = false;
        this.emptyText = '请选择课程内容';
    }

    _type() {
        return String(this.course?.coursetype ?? this.course?.coursemodule ?? '').toLowerCase();
    }

    _title() {
        return this.course?.coursetitle || this.course?.course || this.course?.label || '';
    }

    _meta() {
        return this.course?.coursemeta || this.course?.subtitle || '';
    }

    _html() {
        const raw = this.course?.coursedescribe ?? this.course?.content ?? '';
        if (!raw) return '';
        if (this._type() === 'md') {
            try {
                return marked.parse(raw);
            } catch (e) {
                return raw;
            }
        }
        return raw;
    }

    render() {
        if (!this.course) {
            return html`<div class="course-page"><div class="course-empty">${this.emptyText}</div></div>`;
        }

        const type = this._type();
        const src = this.course?.coursepath ?? this.course?.src ?? '';
        const content = this._html();

        return html`
            <div class="course-page">
                <div class="course-head">
                    <h2 class="course-title">${this._title()}</h2>
                    ${this._meta() ? html`<div class="course-meta">${this._meta()}</div>` : nothing}
                </div>
                ${type === 'video' && src ? html`
                    <div class="course-video">
                        <pe-video
                            src="${src}"
                            controls
                            playsinline
                            ?autoplay=${this.autoplay}
                            ?loop=${this.loop}
                            ?muted=${this.muted}
                            ?no-seek=${this.noSeek}
                        ></pe-video>
                    </div>
                ` : nothing}
                ${content ? html`
                    <div class="course-body">${unsafeHTML(content)}</div>
                ` : (type === 'video' && src ? nothing : html`
                    <div class="course-empty">本课程暂无文字内容</div>
                `)}
            </div>
        `;
    }
}

Pe.define('pe-phone-course-page', PePhoneCoursePage);
