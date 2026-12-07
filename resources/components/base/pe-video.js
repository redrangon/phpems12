// components/base/pe-video.js
import {html, css} from 'lit';
import videojs from '../../videojs/video.esm.min.js';

class PeVideo extends Pe.LitElement {
    static properties = {
        src: {type: String},
        poster: {type: String},
        type: {type: String},
        autoplay: {type: Boolean},
        controls: {type: Boolean},
        loop: {type: Boolean},
        muted: {type: Boolean},
        fluid: {type: Boolean},
        aspectRatio: {type: String},
        playsinline: {type: Boolean},
        preload: {type: String},
        crossorigin: {type: String},
        currentTime: {type: Number},
        options: {type: Object},
        shadow: {type: String},
        bordered: {type: Boolean},
        noSeek: {type: Boolean, attribute: 'no-seek'},
    };

    static styles = css`
        :host {
            display: block;
            box-sizing: border-box;
            background: var(--pe-video-bg, #000);
            border-radius: var(--pe-border-radius, 8px);
            overflow: hidden;
            transition: all 0.3s;
            margin-bottom: 10px;
            border: 1px solid transparent;
            box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
        }

        :host([bordered]) {
            border: 1px solid var(--pe-border-color, #e5e7eb);
            box-shadow: none;
        }

        :host([shadow="hover"]) {
            box-shadow: 0 1px 2px -2px rgba(0, 0, 0, 0.1);
        }

        :host([shadow="hover"]:hover) {
            box-shadow: 0 6px 16px -8px rgba(0, 0, 0, 0.08),
            0 9px 28px 0 rgba(0, 0, 0, 0.05),
            0 12px 48px 16px rgba(0, 0, 0, 0.03);
            transform: translateY(-2px);
        }

        :host([shadow="never"]) {
            box-shadow: none;
            border: 1px solid var(--pe-border-color, #e5e7eb);
        }

        .pe-video-wrapper {
            position: relative;
            width: 100%;
            height: 100%;
        }

        .pe-video-wrapper .video-js {
            width: 100%;
            height: 100%;
            border-radius: inherit;
        }

        .pe-video-wrapper .vjs-big-play-centered .vjs-big-play-button {
            top: 50%;
            left: 50%;
            transform: translate(-50%, -50%);
        }

        /* 兜底：禁止拖拽时隐藏进度条 */
        :host([no-seek]) .video-js .vjs-progress-control {
            display: none !important;
        }
    `;

    constructor() {
        super();
        this.controls = true;
        this.noSeek = false;
        this.fluid = true;
        this.aspectRatio = '16:9';
        this.playsinline = true;
        this.preload = 'metadata';
        this.shadow = 'always';
        this.bordered = false;
        this._player = null;
        this._videoEl = null;
        this._pendingSeek = null;
        this._initScheduled = false;
    }

    createRenderRoot() {
        return this;
    }

    firstUpdated() {
        this._scheduleInit();
    }

    updated(changedProps) {
        // player 还没初始化，等 firstUpdated / 排队的初始化
        if (!this._player) return;

        // 源变化：用 player API 更新，不重建
        if (changedProps.has('src') || changedProps.has('type')) {
            if (this.src) {
                this._player.src({
                    src: this.src,
                    type: this.type || 'video/mp4',
                });
            }
        }

        if (changedProps.has('poster')) {
            this._player.poster(this.poster || '');
        }

        if (changedProps.has('currentTime') && this.currentTime != null) {
            this.seekTo(this.currentTime);
        }

        // 影响结构/行为的属性：重建
        const needRebuild =
            changedProps.has('options') ||
            changedProps.has('controls') ||
            changedProps.has('autoplay') ||
            changedProps.has('loop') ||
            changedProps.has('muted') ||
            changedProps.has('fluid') ||
            changedProps.has('aspectRatio') ||
            changedProps.has('playsinline') ||
            changedProps.has('preload') ||
            changedProps.has('crossorigin') ||
            changedProps.has('noSeek');

        if (needRebuild) {
            this._scheduleInit();
        }
    }

    disconnectedCallback() {
        super.disconnectedCallback();
        this._destroyPlayer();
    }

    /* ------------------ 对外 API ------------------ */

    seekTo(time) {
        const t = Number(time);
        if (!Number.isFinite(t) || t < 0) return;
        if (this._player && !this._player.isDisposed()) {
            this._player.currentTime(t);
        } else {
            this._pendingSeek = t;
        }
    }

    seekAndPlay(time) {
        this.seekTo(time);
        this.play();
    }

    play() {
        if (this._player && !this._player.isDisposed()) {
            const p = this._player.play();
            if (p && typeof p.catch === 'function') p.catch(() => {});
        }
    }

    pause() {
        if (this._player && !this._player.isDisposed()) {
            this._player.pause();
        }
    }

    getCurrentTime() {
        return this._player && !this._player.isDisposed()
            ? this._player.currentTime()
            : 0;
    }

    getPlayer() {
        return this._player;
    }

    /* ------------------ 内部实现 ------------------ */

    /**
     * 统一调度初始化：
     * 先销毁旧 player，再在微任务里初始化，避免 dispose 异步竞争。
     */
    _scheduleInit() {
        if (this._initScheduled) return;
        this._initScheduled = true;

        this._destroyPlayer();

        queueMicrotask(() => {
            this._initScheduled = false;
            this._initPlayer();
        });
    }

    _initPlayer() {
        // 元素已经在 render() 模板里，直接拿
        const videoEl = this.querySelector('.pe-video-wrapper video');
        if (!videoEl) {
            // 极端情况下模板还没 patch 完，再等一帧
            requestAnimationFrame(() => this._initPlayer());
            return;
        }

        this._videoEl = videoEl;
        this._applyVideoAttributes(videoEl);

        // 根据 noSeek 决定控制条子组件
        const controlBarChildren = [
            'playToggle',
            'volumePanel',
            'currentTimeDisplay',
            'timeDivider',
            'durationDisplay',
            'remainingTimeDisplay',
            'fullscreenToggle',
        ];
        if (!this.noSeek) {
            controlBarChildren.splice(2, 0, 'progressControl');
        }

        const baseOptions = {
            controls: this.controls !== false,
            autoplay: this.autoplay ? 'muted' : false,
            loop: !!this.loop,
            muted: !!this.muted,
            fluid: this.fluid !== false,
            aspectRatio: this.aspectRatio || '16:9',
            playsinline: this.playsinline !== false,
            preload: this.preload || 'metadata',
            poster: this.poster || '',
            sources: this.src
                ? [{src: this.src, type: this.type || 'video/mp4'}]
                : [],
            controlBar: {
                children: controlBarChildren,
                ...(this.options?.controlBar || {}),
            },
            userActions: {
                hotkeys: false,
                ...(this.options?.userActions || {}),
            },
        };

        const playerOptions = {
            ...baseOptions,
            ...(this.options || {}),
            controlBar: {
                children: controlBarChildren,
                ...(this.options?.controlBar || {}),
            },
            userActions: {
                hotkeys: false,
                ...(this.options?.userActions || {}),
            },
        };

        // videojs 会接管这个 video 元素
        this._player = videojs(videoEl, playerOptions, () => {
            if (this._pendingSeek != null) {
                this._player.currentTime(this._pendingSeek);
                this._pendingSeek = null;
            }
            this.dispatchEvent(new CustomEvent('player-ready', {
                detail: {player: this._player},
                bubbles: true,
                composed: true,
            }));
        });

        const events = [
            'play', 'pause', 'ended', 'timeupdate', 'volumechange',
            'seeked', 'seeking', 'waiting', 'canplay', 'error',
        ];
        events.forEach((evt) => {
            this._player.on(evt, () => {
                this.dispatchEvent(new CustomEvent(`video-${evt}`, {
                    detail: {player: this._player, currentTime: this._player.currentTime()},
                    bubbles: true,
                    composed: true,
                }));
            });
        });
    }

    _applyVideoAttributes(videoEl) {
        if (this.playsinline) {
            videoEl.setAttribute('playsinline', '');
            videoEl.setAttribute('webkit-playsinline', '');
        }
        if (this.crossorigin) {
            videoEl.setAttribute('crossorigin', this.crossorigin);
        }
        if (this.preload) {
            videoEl.setAttribute('preload', this.preload);
        }
        if (this.poster) {
            videoEl.setAttribute('poster', this.poster);
        }
        // 注意：src 不在这里设置，交给 videojs sources 处理，
        // 避免原生 src 与 videojs source 冲突
    }

    _destroyPlayer() {
        if (this._player) {
            try {
                this._player.dispose();
            } catch (e) {
                // ignore
            }
            this._player = null;
        }
        this._videoEl = null;
    }

    render() {
        // 关键：<video> 必须出现在模板里，这样 Lit 重渲染时不会被清掉。
        // videojs 会把这个元素改造成播放器容器。
        return html`
            <div class="pe-video-wrapper">
                <video
                    class="video-js vjs-big-play-centered"
                    playsinline
                    preload="metadata"
                ></video>
            </div>
        `;
    }
}

Pe.define('pe-video', PeVideo);