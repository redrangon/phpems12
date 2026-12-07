// components/base/pe-course-page.js
import {html, nothing} from 'lit';
import {unsafeHTML} from 'lit/directives/unsafe-html.js';
import {marked} from '../../markdown/marked.esm.js';
import './pe-video.js';

/**
 * 课程内容展示区。
 *
 * 职责：接收「当前选中的课程节点」，按 coursetype 渲染对应内容，
 *      课程树、选中/切换逻辑仍由页面（如 Detail.tpl）负责。
 *
 * 渲染规则：
 *   - coursetype === 'video'：使用 <pe-video>，src 取 coursepath（原样传入，不拼前缀）
 *   - coursetype === 'md'  ：把 coursedescribe 当作 Markdown，用 marked 转 HTML 后展示
 *   - 其他（html/dir 等）  ：把 coursedescribe 当作 HTML 片段直接展示
 *
 * 视频进度上报（仅 video 类型生效）：
 *   - 监听 pe-video 派发的 video-timeupdate / video-ended / video-play /
 *     video-seeking / player-ready 事件
 *   - 每 reportInterval 秒（默认 20）上报一次当前播放时间到 progressUrl
 *   - 播放完毕上报一次到 completeUrl
 *   - 也支持通过 onProgress / onComplete 回调自定义处理，
 *     以及监听 pe-course-progress / pe-course-complete 事件
 *
 * 说明：使用 light DOM（createRenderRoot 返回 this），
 *      以便站点全局样式能作用到课程正文内容。
 */
class PeCoursePage extends Pe.LitElement {
    static properties = {
        // 当前选中的课程节点对象
        course: {type: Object},
        // 透传给 pe-video 的播放选项
        autoplay: {type: Boolean},
        noSeek: {type: Boolean, attribute: 'no-seek'},
        loop: {type: Boolean},
        muted: {type: Boolean},

        // ===== 视频进度上报 =====
        // 进度上报接口（每 reportInterval 秒调用一次）
        progressUrl: {type: String, attribute: 'progress-url'},
        // 播放完成上报接口
        completeUrl: {type: String, attribute: 'complete-url'},
        // 上报间隔（秒），默认 20
        reportInterval: {type: Number, attribute: 'report-interval'},
        // 自定义进度回调：(payload) => void | Promise，传了则优先于 progressUrl
        onProgress: {type: Function, attribute: false},
        // 自定义完成回调：(payload) => void | Promise，传了则优先于 completeUrl
        onComplete: {type: Function, attribute: false},
    };

    constructor() {
        super();
        this.course = null;
        this.autoplay = false;
        this.noSeek = false;
        this.loop = false;
        this.muted = false;

        // 上报配置
        this.progressUrl = '';
        this.completeUrl = '';
        this.reportInterval = 20;
        this.onProgress = null;
        this.onComplete = null;

        // 内部上报状态（非响应式）
        this._lastReportAt = 0;   // 上次上报时的视频时间点
        this._completed = false;  // 本次播放是否已上报完成
        this._peVideo = null;     // 缓存的 pe-video 元素引用
        this._pendingPlay = null;
        this._startApplied = false; // 本次课程是否已完成起播定位
        this._startPending = false; // 是否正在等待 loadedmetadata
    }

    createRenderRoot() {
        // light DOM：让全局样式可作用于课程正文
        return this;
    }

    updated(changed) {
        // 切换课程时重置上报状态（仅影响上报，不影响渲染）
        if (changed.has('course')) {
            this._lastReportAt = 0;
            this._completed = false;
            this._peVideo = null;
            this._pendingPlay = null;
            this._startApplied = false;
            this._startPending = false;
            // 切换课时可能复用同一个 pe-video：等本轮 DOM 更新后再补一次定位
            requestAnimationFrame(() => this._applyStartTime());
        }
    }

    /** 归一化类型：优先 coursetype，回退 coursemodule */
    get _type() {
        return (this.course?.coursetype ?? this.course?.coursemodule ?? '').toString().toLowerCase();
    }

    get _isVideo() {
        return this._type === 'video';
    }

    /** 上次播放位置（秒），仅 video 类型且大于 0 时生效；无论是否完成都续播 */
    get _startTime() {
        if (!this._isVideo) return 0;
        const time = Number(this.course?.logprogress ?? 0);
        return Number.isFinite(time) && time > 0 ? time : 0;
    }

    /** 等播放器拿到元数据后，把起播位置对齐到上次进度 */
    _applyStartTime() {
        if (this._startApplied || this._startPending) return;
        const start = this._startTime;
        if (start <= 0) return;

        const pv = this._getPeVideo();
        const player = pv?.getPlayer?.();
        if (!player || player.isDisposed?.()) return;

        const apply = () => {
            this._startPending = false;
            if (pv !== this._getPeVideo() || player.isDisposed?.()) return;
            const duration = Number(player.duration?.() ?? 0);
            const target = Number.isFinite(duration) && duration > 0
                ? Math.min(start, Math.max(0, duration - 0.5))
                : start;
            player.currentTime(target);
            this._lastReportAt = target;
            this._startApplied = true;
        };

        if (Number(player.readyState?.() ?? 0) >= 1) apply();
        else {
            this._startPending = true;
            player.one?.('loadedmetadata', apply);
        }
    }

    /** Markdown 转 HTML，出错时降级为纯文本转义，避免整页崩溃 */
    _markdownToHtml(raw) {
        try {
            return marked.parse(raw, {async: false});
        } catch (err) {
            console.warn('[pe-course-page] Markdown 解析失败，降级为纯文本', err);
            const div = document.createElement('div');
            div.textContent = raw;
            return `<pre>${div.innerHTML}</pre>`;
        }
    }

    _renderVideo() {
        const src = this.course?.coursepath ?? '';
        const poster = this.course?.coursethumb ?? '';
        if (!src) {
            return html`<div class="pe-course-empty">该视频课件未配置资源地址</div>`;
        }
        return html`
            <pe-video
                src=${src}
                poster=${poster}
                ?autoplay=${this.autoplay}
                ?no-seek=${this.noSeek}
                ?loop=${this.loop}
                ?muted=${this.muted}
                @video-timeupdate=${this._handleTimeUpdate}
                @video-ended=${this._handleEnded}
                @video-play=${this._handlePlay}
                @video-seeking=${this._handleSeeking}
                @video-canplay=${this._handleCanPlay}
                @player-ready=${this._handlePlayerReady}
            ></pe-video>
        `;
    }

    _renderContent() {
        const raw = this.course?.coursedescribe ?? '';
        if (!raw || !String(raw).trim()) {
            return html`<div class="pe-course-empty">暂无内容</div>`;
        }
        const htmlStr = this._type === 'md'
            ? this._markdownToHtml(String(raw))
            : String(raw);
        return html`
            <div class="pe-course-content ${this._type === 'md' ? 'is-markdown' : 'is-html'}">
                ${unsafeHTML(htmlStr)}
            </div>
        `;
    }

    _renderStyle() {
        // light DOM 下 static styles 不生效，这里随模板注入一次样式
        return html`
            <style>
                /* 站点 style.css 有全局通配重置（margin/padding 归零），
                   marked 输出的标签默认样式全部被清空，因此这里逐个补回排版规则。
                   注意：本文件用 JS 模板字符串包裹 CSS，注释内不可出现反引号。 */
                .pe-course-page { box-sizing: border-box; }
                .pe-course-empty {
                    padding: 40px 16px;
                    text-align: center;
                    color: #9ca3af;
                    font-size: 14px;
                }
                .pe-course-content {
                    /* 页面常把本组件放进深色播放器容器（如 .course-player 黑底），
                       这里显式给白底，保证正文可读 */
                    background: #fff;
                    padding: 24px 28px;
                    font-size: 15px;
                    line-height: 1.8;
                    color: #374151;
                    word-wrap: break-word;
                    overflow-wrap: break-word;
                }
                /* 首尾元素不留多余空白 */
                .pe-course-content > :first-child { margin-top: 0; }
                .pe-course-content > :last-child { margin-bottom: 0; }

                /* ---- 标题 ---- */
                .pe-course-content h1,
                .pe-course-content h2,
                .pe-course-content h3,
                .pe-course-content h4,
                .pe-course-content h5,
                .pe-course-content h6 {
                    color: #0f766e;
                    font-weight: 600;
                    line-height: 1.4;
                    margin: 1.6em 0 0.8em;
                }
                .pe-course-content h1 { font-size: 26px; padding-bottom: 10px; border-bottom: 2px solid #d1fae5; }
                .pe-course-content h2 { font-size: 21px; padding-bottom: 8px; border-bottom: 1px solid #e5e7eb; }
                .pe-course-content h3 { font-size: 18px; }
                .pe-course-content h4 { font-size: 16px; }
                .pe-course-content h5 { font-size: 15px; }
                .pe-course-content h6 { font-size: 14px; color: #6b7280; }

                /* ---- 段落与行内文本 ---- */
                .pe-course-content p { margin: 0.9em 0; }
                .pe-course-content strong { color: #065f46; font-weight: 600; }
                .pe-course-content em { font-style: italic; }
                .pe-course-content del { color: #9ca3af; }
                .pe-course-content a {
                    color: #0f766e;
                    text-decoration: none;
                    border-bottom: 1px solid rgba(15, 118, 110, 0.3);
                }
                .pe-course-content a:hover { color: #065f46; border-bottom-color: #065f46; }

                /* ---- 列表：全局重置清掉了缩进，必须补回 ---- */
                .pe-course-content ul,
                .pe-course-content ol {
                    margin: 0.9em 0;
                    padding-left: 1.8em;
                }
                .pe-course-content ul { list-style: disc; }
                .pe-course-content ol { list-style: decimal; }
                .pe-course-content ul ul { list-style: circle; }
                .pe-course-content ul ul ul { list-style: square; }
                .pe-course-content li { margin: 0.35em 0; }
                .pe-course-content li > p { margin: 0.4em 0; }
                .pe-course-content li > ul,
                .pe-course-content li > ol { margin: 0.4em 0; }
                /* GFM 任务列表 */
                .pe-course-content li input[type="checkbox"] { margin-right: 6px; }

                /* ---- 引用 ---- */
                .pe-course-content blockquote {
                    margin: 1em 0;
                    padding: 10px 16px;
                    border-left: 4px solid #0f766e;
                    background: #f0fdf4;
                    color: #4b5563;
                    border-radius: 0 6px 6px 0;
                }
                .pe-course-content blockquote p { margin: 0.4em 0; }

                /* ---- 代码 ---- */
                .pe-course-content code {
                    font-family: Consolas, Monaco, "Courier New", monospace;
                    background: #f3f4f6;
                    color: #be185d;
                    padding: 2px 6px;
                    border-radius: 4px;
                    font-size: 0.9em;
                }
                .pe-course-content pre {
                    margin: 1em 0;
                    padding: 14px 16px;
                    background: #1f2937;
                    border-radius: 8px;
                    overflow-x: auto;
                    line-height: 1.6;
                }
                .pe-course-content pre code {
                    background: transparent;
                    color: #e5e7eb;
                    padding: 0;
                    border-radius: 0;
                    font-size: 13px;
                }

                /* ---- 表格 ---- */
                .pe-course-content table {
                    border-collapse: collapse;
                    width: 100%;
                    margin: 1em 0;
                    font-size: 14px;
                }
                .pe-course-content th {
                    background: #f0fdf4;
                    color: #065f46;
                    font-weight: 600;
                    text-align: left;
                }
                .pe-course-content th,
                .pe-course-content td { border: 1px solid #e5e7eb; padding: 9px 12px; }
                .pe-course-content tbody tr:nth-child(even) { background: #f9fafb; }
                .pe-course-content tbody tr:hover { background: #f0fdf4; }

                /* ---- 分割线 ---- */
                .pe-course-content hr {
                    border: none;
                    border-top: 1px solid #e5e7eb;
                    margin: 1.6em 0;
                }

                /* ---- 图片与媒体 ---- */
                .pe-course-content img,
                .pe-course-content video { max-width: 100%; height: auto; border-radius: 6px; }
                .pe-course-content img { margin: 0.8em 0; }
            </style>
        `;
    }

    render() {
        return html`
            ${this._renderStyle()}
            <div class="pe-course-page">
                ${!this.course
            ? html`<div class="pe-course-empty">请选择要学习的内容</div>`
            : this._isVideo
                ? this._renderVideo()
                : this._renderContent()}
            </div>
        `;
    }

    // ==================== 视频进度上报（仅 video 类型） ====================

    /** 拿缓存的 pe-video 元素 */
    _getPeVideo() {
        if (this._peVideo && this._peVideo.isConnected) return this._peVideo;
        this._peVideo = this.querySelector('pe-video');
        return this._peVideo;
    }

    /** 通过 pe-video 的 getCurrentTime / getPlayer 取播放信息 */
    _getPlayState() {
        const pv = this._getPeVideo();
        if (!pv) return {currentTime: 0, duration: 0};
        const player = pv.getPlayer?.();
        return {
            currentTime: Number(pv.getCurrentTime?.() ?? 0),
            duration: Number(player?.duration?.() ?? 0),
        };
    }

    /** 构造上报 payload */
    _buildPayload(type) {
        const {currentTime, duration} = this._getPlayState();
        const course = this.course ?? {};
        return {
            courseid: course.courseid ?? null,
            coursecsid: course.coursecsid ?? null,
            coursedirid: course.coursedirid ?? null,
            coursetype: this._type,
            time:currentTime,
            duration,
            percent: duration > 0
                ? Math.min(100, Math.round((currentTime / duration) * 100))
                : 0,
            type, // 'progress' | 'complete'
            at: Date.now(),
        };
    }

    /** 统一上报：优先回调，其次 URL，并派发自定义事件 */
    async _report(type) {
        const payload = this._buildPayload(type);
        const cb = type === 'progress' ? this.onProgress : this.onComplete;
        const url = type === 'progress' ? this.progressUrl : this.completeUrl;

        Pe.emit(this, type === 'progress' ? 'pe-course-progress' : 'pe-course-complete', payload);

        try {
            if (typeof cb === 'function') {
                await cb(payload);
            } else if (url) {
                await Pe.request.post(url, payload);
            }
        } catch (err) {
            console.warn(`[pe-course-page] ${type} 上报失败`, err);
        }
    }

    /** timeupdate：每 reportInterval 秒采样一次 */
    _handleTimeUpdate = () => {
        const {currentTime, duration} = this._getPlayState();
        if (!duration || duration <= 0) return;

        // pe-video 没直接暴露 paused，用 player.paused()
        const player = this._getPeVideo()?.getPlayer?.();
        if (player?.paused?.()) return;

        const interval = Math.max(1, Number(this.reportInterval) || 20);
        // 距离上次上报点超过 interval 秒才报
        if (currentTime - this._lastReportAt >= interval) {
            this._lastReportAt = currentTime;
            this._report('progress');
        }
    };

    /** canplay：首次加载或切换 src 后，补一次起播定位 */
    _handleCanPlay = () => {
        this._applyStartTime();
    };

    /** play：重置完成标记，允许重播后再次上报完成 */
    _handlePlay = () => {
        this._completed = false;
    };

    /** seeking：拖动后重置基准点，避免刚拖完就立刻上报 */
    _handleSeeking = () => {
        const {currentTime} = this._getPlayState();
        this._lastReportAt = currentTime;
    };

    /** ended：播放完成上报一次 */
    _handleEnded = () => {
        if (this._completed) return;
        this._completed = true;
        this._report('complete');
    };

    // ==================== 对外播放控制 ====================

    /** 标记当前课时已完成（防止重复调用完成接口，进度仍可继续上报） */
    markCompleted() {
        if (!this._isVideo) return false;
        this._completed = true;
        this._lastReportAt = this._getPlayState().currentTime;
        return true;
    }

    /** 当前播放位置（秒），供页面手动完成时提交 */
    getCurrentTime() {
        return this._getPlayState().currentTime;
    }

    play() {
        if (!this._isVideo) return false;
        return this._doPlay();
    }

    pause() {
        if (!this._isVideo) return false;
        return this._doPause();
    }

    toggle() {
        if (!this._isVideo) return null;
        const player = this._getPeVideo()?.getPlayer?.();
        if (!player) {
            const next = !(this._pendingPlay ?? false);
            next ? this.play() : this.pause();
            return next;
        }
        const willPlay = player.paused?.() ?? true;
        willPlay ? this.play() : this.pause();
        return willPlay;
    }

    _doPlay() {
        const pv = this._getPeVideo();
        if (pv?.play) {
            pv.play();
            this._pendingPlay = null;
            Pe.emit(this, 'pe-course-play', {course: this.course});
            return true;
        }
        this._pendingPlay = true;
        return false;
    }

    _doPause() {
        const pv = this._getPeVideo();
        if (pv?.pause) {
            pv.pause();
            this._pendingPlay = null;
            Pe.emit(this, 'pe-course-pause', {course: this.course});
            return true;
        }
        this._pendingPlay = false;
        return false;
    }

    _handlePlayerReady = () => {
        const {currentTime} = this._getPlayState();
        const start = this._startTime;
        this._lastReportAt = start > 0 ? start : currentTime;
        this._completed = false;
        this._applyStartTime();

        if (this._pendingPlay !== null) {
            const action = this._pendingPlay;
            this._pendingPlay = null;
            action ? this._doPlay() : this._doPause();
        }
    };
}

Pe.define('pe-course-page', PeCoursePage);