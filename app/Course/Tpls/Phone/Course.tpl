{extends file="LayOut"}

{block name="appTitle"}{$pageTitle|default:"课程学习"}{/block}
{block name="appMeta"}
    {if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}
{/block}

{block name="appContent"}
    {if $subject.csid}
        <pe-card title="{$subject.cstitle}">
            <p>按目录顺序学习，视频进度会自动保存。</p>
            <div class="learn-progress">
                <span>共 <b>{$lessonCount}</b> 课时</span>
                <span>已学完 <b>{$doneCount}</b> 课时</span>
            </div>
        </pe-card>

        <pe-card thin class="lesson-card">
            <div class="lesson-head">
                <h2 id="lessonTitle">{$active.coursetitle|default:"请选择课时"}</h2>
                <span class="lesson-type" id="lessonType">{$active.typeLabel|default:"课程"}</span>
            </div>
            <div class="lesson-stage" id="lessonStage"
                 data-course-id="{$active.courseid|default:0}"
                 data-subject-id="{$subject.csid}"
                 data-face-mode="{if $faceMode}1{else}0{/if}"
                 data-no-seek="{if $noSeek}1{else}0{/if}">
                {if $active}
                    <div class="lesson-placeholder">正在加载课程内容…</div>
                {else}
                    <div class="lesson-placeholder">本课程还没有可学习的内容。</div>
                {/if}
            </div>
            <div class="finish-wrap">
                <button type="button" class="finish-btn" id="finishBtn"{if !$active || $active.logstatus > 0} disabled{/if}>
                    <pe-icon name="check" size="18"></pe-icon>
                    <span id="finishText">{if $active && $active.logstatus > 0}已学完{else}标记本课时已学完{/if}</span>
                </button>
            </div>
        </pe-card>

        {if $faceMode}
            <pe-camera id="courseCamera" title="实人认证" width="92vw" verify-url="index.php/course/app/course/verify" field-name="face"></pe-camera>
        {/if}

        {if $outline}
            <pe-phone-drawer id="outlineDrawer" class="outline-drawer" title="课程目录">
                <div class="outline-tree">
                    <pe-phone-course-tree id="outlineTree"></pe-phone-course-tree>
                </div>
                <script type="application/json" id="outlineData">{$outlineJson|nofilter}</script>
            </pe-phone-drawer>

            <button class="page-fab" id="outlineFab" type="button"
                    data-label="课程目录" data-open-icon="list" data-close-icon="close"
                    aria-label="打开课程目录" aria-controls="outlineDrawer" aria-expanded="false">
                <pe-icon name="list" size="22"></pe-icon>
            </button>
        {/if}
    {else}
        <pe-card thin class="empty-card">
            <div class="empty-tip">课程不存在或已下架。</div>
        </pe-card>
        <a class="secondary-btn empty-back" href="index.php/course/phone">返回课程列表</a>
    {/if}
{/block}
<script type="module">
{block name="appScript"}
    import Phone from './resources/components/phone/pe-phone-utils.js';
    import './resources/components/base/pe-video.js';
    import {marked} from './resources/markdown/marked.esm.js';

    Pe.dom.ready(function () {
        layOutInit();
        const stage = document.getElementById('lessonStage');
        if (!stage) return;

        const titleEl = document.getElementById('lessonTitle');
        const typeEl = document.getElementById('lessonType');
        const finishBtn = document.getElementById('finishBtn');
        const finishText = document.getElementById('finishText');
        const courseCamera = document.getElementById('courseCamera');
        const outlineDrawer = document.getElementById('outlineDrawer');
        const outlineTree = document.getElementById('outlineTree');
        const outlineDataEl = document.getElementById('outlineData');
        const subjectId = Number(stage.dataset.subjectId) || 0;
        const faceMode = stage.dataset.faceMode === '1';
        const noSeek = stage.dataset.noSeek === '1';
        let currentId = Number(stage.dataset.courseId) || 0;
        let currentVideo = null;
        let lastReport = 0;
        let completed = false;
        let wasPlaying = false;

        const request = async function (url, data) {
            return Phone.request(url, data);
        };

        const toast = function (message) {
            Phone.toast(message);
        };

        const escapeHtml = function (text) {
            const div = document.createElement('div');
            div.textContent = text || '';
            return div.innerHTML;
        };

        const syncFinish = function (module, hasVideo = true) {
            const autoFinish = module === 'video' && hasVideo;
            const showFinishBtn = !autoFinish || (!noSeek && !faceMode);
            if (finishBtn) finishBtn.style.display = showFinishBtn ? '' : 'none';
        };

        const openFaceVerify = function () {
            if (!courseCamera || !currentId) return;
            if (currentVideo) {
                const player = currentVideo.getPlayer?.();
                wasPlaying = !(player?.paused?.() ?? true);
                currentVideo.pause?.();
            }
            courseCamera.extraData = {courseid: currentId};
            courseCamera.open = true;
        };

        const renderContent = function (course) {
            currentId = Number(course.courseid) || 0;
            const module = String(course.coursemodule || '').toLowerCase();
            const startTime = Math.max(0, Math.floor(Number(course.logprogress) || 0));
            const typeLabel = module === 'video' ? '视频' : (module === 'md' || module === 'html' ? '图文' : '内容');
            titleEl.textContent = course.coursetitle || '课程内容';
            typeEl.textContent = typeLabel;

            stage.innerHTML = '';
            currentVideo = null;
            completed = false;
            lastReport = startTime;

            if (module === 'video') {
                if (!course.coursepath) {
                    stage.innerHTML = '<div class="lesson-placeholder">该视频课时未配置资源地址。</div>';
                } else {
                    const video = document.createElement('pe-video');
                    video.className = 'lesson-video';
                    video.controls = true;
                    video.playsinline = true;
                    video.preload = 'metadata';
                    video.src = course.coursepath;
                    video.noSeek = noSeek;
                    video.addEventListener('video-timeupdate', function () {
                        if (currentVideo !== video) return;
                        const time = Math.floor(video.getCurrentTime?.() ?? 0);
                        if (time - lastReport < 20) return;
                        lastReport = time;
                        request('index.php/course/app/course/progress', {
                            courseid: currentId,
                            time: time
                        }).then(function (res) {
                            if (res && Number(res.faceVerify) === 1) {
                                openFaceVerify();
                            }
                        }).catch(function () {});
                    });
                    video.addEventListener('video-ended', function () {
                        if (currentVideo !== video) return;
                        completeCourse();
                    });
                    if (startTime > 0) {
                        const applyStart = function () {
                            if (currentVideo !== video) return;
                            const player = video.getPlayer?.();
                            if (!player || player.isDisposed?.()) return;
                            const setStart = function () {
                                if (currentVideo !== video || player.isDisposed?.()) return;
                                const duration = Number(player.duration?.() ?? 0);
                                const target = Number.isFinite(duration) && duration > 0
                                    ? Math.min(startTime, Math.max(0, duration - 0.5))
                                    : startTime;
                                video.seekTo?.(target);
                                lastReport = target;
                            };
                            if (Number(player.readyState?.() ?? 0) >= 1) setStart();
                            else player.one?.('loadedmetadata', setStart);
                        };
                        video.addEventListener('player-ready', applyStart, {once: true});
                    }
                    stage.appendChild(video);
                    currentVideo = video;
                }
            } else {
                const body = document.createElement('div');
                body.className = 'lesson-body';
                const raw = String(course.coursedescribe || '');
                if (module === 'md') {
                    try {
                        body.innerHTML = marked.parse(raw || '');
                    } catch (error) {
                        body.innerHTML = '<pre>' + escapeHtml(raw) + '</pre>';
                    }
                } else {
                    body.innerHTML = raw;
                }
                if (!raw.trim()) body.innerHTML = '<div class="lesson-placeholder">暂无内容</div>';
                stage.appendChild(body);
            }

            if (outlineTree) {
                outlineTree.activeKey = String(currentId);
            }
            if (finishBtn) {
                const done = Number(course.logstatus) > 0;
                finishBtn.disabled = done;
                finishBtn.classList.toggle('done', done);
                if (finishText) finishText.textContent = done ? '已学完' : '标记本课时已学完';
            }
            syncFinish(module, !!course.coursepath);
        };

        const completeCourse = async function () {
            if (!currentId || completed) return;
            completed = true;
            try {
                const time = Math.floor(Number(currentVideo?.getCurrentTime?.() ?? 0));
                await request('index.php/course/app/course/finish', {courseid: currentId, time: time});
                lastReport = time;
                if (finishBtn) {
                    finishBtn.classList.add('done');
                    finishBtn.disabled = true;
                }
                if (finishText) finishText.textContent = '已学完';
                if (outlineTree && Array.isArray(outlineTree.data)) {
                    const nodes = outlineTree.data.map(function (section) {
                        let changed = false;
                        const children = (section.children || []).map(function (lesson) {
                            if (Number(lesson.id) === currentId) {
                                changed = true;
                                return Object.assign({}, lesson, {subtitle: '已学完'});
                            }
                            return lesson;
                        });
                        if (changed && section.progress) {
                            const done = Math.min(
                                Number(section.progress.total) || 0,
                                (Number(section.progress.done) || 0) + 1
                            );
                            return Object.assign({}, section, {
                                children,
                                progress: Object.assign({}, section.progress, {done}),
                            });
                        }
                        return section;
                    });
                    outlineTree.data = nodes;
                }
                toast('本课时已学完');
            } catch (error) {
                completed = false;
                toast(error.message || '保存学习进度失败');
            }
        };

        const loadCourse = async function (courseId) {
            if (!courseId) return false;
            try {
                const course = await request('index.php/course/app/course/item', {courseId: courseId});
                if (!course || !course.courseid) throw new Error('课时不存在');
                renderContent(course);
                return true;
            } catch (error) {
                stage.innerHTML = '<div class="lesson-placeholder">' + escapeHtml(error.message || '课程加载失败') + '</div>';
                toast(error.message || '课程加载失败');
                return false;
            }
        };

        const initOutline = function () {
            if (!outlineTree || !outlineDataEl) return;
            try {
                outlineTree.nodeKey = 'id';
                outlineTree.props = {label: 'label', children: 'children', progress: 'progress'};
                outlineTree.defaultExpandAll = true;
                outlineTree.showPractice = false;
                outlineTree.activeKey = String(currentId);
                outlineTree.data = JSON.parse(outlineDataEl.textContent || '[]');
            } catch (error) {
                outlineTree.data = [];
            }
        };

        initOutline();

        if (outlineTree) {
            outlineTree.addEventListener('pe-node-click', async function (event) {
                const node = event.detail?.node;
                if (!node || node.isDir) {
                    outlineTree.activeKey = String(currentId);
                    return;
                }
                const courseId = Number(node.id) || 0;
                if (!courseId) {
                    outlineTree.activeKey = String(currentId);
                    return;
                }
                const loaded = await loadCourse(courseId);
                if (loaded) {
                    const drawer = outlineDrawer;
                    if (drawer) drawer.open = false;
                } else {
                    outlineTree.activeKey = String(currentId);
                }
            });
        }

        if (finishBtn) {
            finishBtn.addEventListener('click', function () {
                if (finishBtn.disabled) return;
                completeCourse();
            });
        }

        if (courseCamera) {
            courseCamera.addEventListener('pe-camera-success', function () {
                toast('实人认证通过');
                if (wasPlaying && currentVideo) currentVideo.play?.();
                wasPlaying = false;
            });
            courseCamera.addEventListener('pe-camera-fail', function () {
                wasPlaying = false;
            });
            courseCamera.addEventListener('pe-camera-close', function () {
                wasPlaying = false;
            });
        }

        if (currentId) {
            loadCourse(currentId);
        }
    });
{/block}
</script>

