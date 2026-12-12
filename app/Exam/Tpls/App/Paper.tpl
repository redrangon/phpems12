<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>{if $exam}答题 - {$exam}{else}无法进入考试{/if} - PHPEMS 在线模拟考试系统</title>
    <meta name="robots" content="noindex,nofollow" />
    <base href="{$style.baseUrl}" />
    {$style.css|nofilter}
    {$style.js|nofilter}
</head>
<body class="paper-body-page">
{if $error}
    <div class="paper-error">
        <div class="paper-error-box">
            <div class="paper-error-title">无法进入本场考试</div>
            <p class="paper-error-text">{$error}</p>
            <div class="paper-error-actions">
                <a class="nav-btn next" href="index.php/exam/app/mock">返回模拟考试</a>
                <a class="nav-btn back" href="index.php/exam/app/history">考试记录</a>
            </div>
        </div>
    </div>
{else}
    <div class="paper-page{if $displayMode == 1} single-mode{/if}" id="paperPage"
         data-sessionid="{$sessionId}"
         data-remaining="{$remaining}"
         data-formal="{$formal}"
         data-face="{$faceRequired}"
         data-screen="{$screenNumber}"
         data-total="{$totalNumber}"
         data-display="{$displayMode}"
         data-answers="{$answersJson}"
         data-signs="{$signsJson}">

        <header class="paper-header">
            <div class="paper-header-inner">
                <div class="paper-header-left">
                    <span class="paper-type-badge{if $formal} formal{else} mock{/if}">{$paper.typeLabel}</span>
                    <span class="paper-exam-name">{$paper.exam}</span>
                </div>
                <div class="paper-header-right">
                    <span class="paper-timer" id="paperTimer">
                        <pe-icon name="time" size="16"></pe-icon>
                        <span id="paperTimerText">--:--</span>
                    </span>
                    <span class="paper-save-state" id="saveState"></span>
                    <button type="button" class="paper-submit" id="submitBtn">交卷</button>
                </div>
            </div>
        </header>

        <div class="paper-shell">
            <aside class="paper-side">
                <div class="paper-side-user">
                    <div class="paper-avatar">{$userInitial}</div>
                    <div class="paper-user-name">{$userName}</div>
                    <div class="paper-user-meta">准考证号 <b>{$passport}</b></div>
                </div>
                <div class="paper-navcard">
                    <div class="paper-navcard-head">
                        <span class="paper-navcard-title">答题卡</span>
                        <span class="paper-navcard-progress"><b id="answeredCount">{$answeredNumber}</b> / {$totalNumber}</span>
                    </div>
                    {foreach $groups as $group}
                        <div class="paper-navgroup">
                            <div class="paper-navgroup-title">
                                {$group.title}
                                <span class="paper-navgroup-count">{$group.count} 题</span>
                            </div>
                            <div class="paper-dots">
                                {foreach $group.dots as $dot}
                                    <button type="button" class="rd-dot{if $dot.answered} answered{/if}{if $dot.flagged} flagged{/if}" data-goto="{$dot.id}" data-index="{$dot.index}">{$dot.no}</button>
                                {/foreach}
                            </div>
                        </div>
                    {/foreach}
                    <div class="paper-legend">
                        <span class="paper-legend-item"><i class="rd-legend-dot blank"></i>未作答</span>
                        <span class="paper-legend-item"><i class="rd-legend-dot correct"></i>已作答</span>
                        <span class="paper-legend-item"><i class="rd-legend-dot partial"></i>已标记</span>
                    </div>
                </div>
            </aside>

            <main class="paper-main">
                <div class="paper-body" id="paperBody">
                    {foreach $groups as $group}
                        <section class="paper-group">
                            <pe-card thin>
                                <h2 style="margin: 0">{$group.title}<span class="paper-group-count" style="margin-left: 20px;">共 {$group.count} 题</span></h2>
                            </pe-card>
                            {foreach $group.questions as $q}
                                <article class="paper-q" id="q-{$q.id}" data-id="{$q.id}" data-mode="{$q.mode}">
                                    <div class="paper-q-head">
                                        <div class="paper-q-head-left">
                                            <span class="paper-q-no{if $q.answered} answered{/if}" data-qno="{$q.id}">{$q.no}</span>
                                            <span class="question-type-tag {$q.tagClass}">{$q.typeName}</span>
                                            {if $q.isMulti}<span class="paper-q-hint">可多选</span>{/if}
                                        </div>
                                        <button type="button" class="flag-btn{if $q.flagged} flagged{/if}" data-flag="{$q.id}">
                                            <pe-icon name="flag" size="14"></pe-icon><span>标记</span>
                                        </button>
                                    </div>
                                    {if $q.hasParent}
                                        <div class="material-box">
                                            <div class="material-label">材料</div>
                                            <div class="material-text">{$q.parentHtml}</div>
                                        </div>
                                    {/if}
                                    <div class="question-text">{$q.contentHtml}</div>
                                    {if $q.isChoice}
                                        <ul class="options-list">
                                            {foreach $q.options as $option}
                                                <li class="option-item{if $option.selected} selected{/if}" data-letter="{$option.letter}">
                                                    <span class="option-letter">{$option.letter}</span>
                                                    <span class="option-text">{$option.text}</span>
                                                </li>
                                            {/foreach}
                                        </ul>
                                    {else}
                                        <div class="fill-box">
                                            <textarea class="fill-input" rows="3" data-input="{$q.id}" placeholder="请输入你的答案">{$q.answer}</textarea>
                                        </div>
                                    {/if}
                                </article>
                            {/foreach}
                        </section>
                    {/foreach}
                </div>

                {* 一页一题模式：固定在底部翻题 *}
                <div class="paper-single-bar" id="singleBar">
                    <button type="button" class="nav-btn prev" id="prevQBtn">
                        <pe-icon name="arrow-left" size="14"></pe-icon><span>上一题</span>
                    </button>
                    <div class="paper-single-meta">
                        <span class="paper-single-index" id="pagerText">1 / {$totalNumber}</span>
                        <span class="paper-single-tip">当前第 <b id="pagerNo">1</b> 题，共 {$totalNumber} 题</span>
                    </div>
                    <button type="button" class="nav-btn next" id="nextQBtn">
                        <span>下一题</span><pe-icon name="arrow-right" size="14"></pe-icon>
                    </button>
                </div>
            </main>
        </div>
    </div>
    {* 正式考试需要实人认证时由页面唤起，模拟考试不会触发 *}
    <pe-camera id="faceCamera" title="实人确认" width="520px" verify-url="index.php/exam/app/session/verify" field-name="face"></pe-camera>
{/if}

<script type="module">
    {literal}
    import peRequest from './resources/components/core/pe-request.js';

    Pe.dom.ready(function () {
        const page = document.getElementById('paperPage');
        if (!page) return;

        const sessionId = page.dataset.sessionid || '';
        const totalNumber = Number(page.dataset.total) || 0;
        const formal = page.dataset.formal === '1';
        const faceRequired = page.dataset.face === '1';
        const screenNumber = Number(page.dataset.screen) || 0;
        // 1 = 一页一题，0 = 整页显示
        const singleMode = page.dataset.display === '1';

        const parseJson = (text) => {
            try {
                return JSON.parse(text || '{}') || {};
            } catch (e) {
                return {};
            }
        };
        let answers = parseJson(page.dataset.answers);
        let signs = parseJson(page.dataset.signs);

        let dirty = false;
        let finished = false;
        let saving = false;
        let saveTimer = null;
        let autoSaveTimer = null;
        let countdownTimer = null;

        const lettersOf = (value) => String(value ?? '').toUpperCase().replace(/[^A-Z]/g, '').split('').filter(Boolean).sort();
        const isAnswered = (id) => String(answers[id] ?? '').trim() !== '';
        const cardOf = (id) => document.getElementById('q-' + id);
        const dotOf = (id) => document.querySelector('.rd-dot[data-goto="' + id + '"]');

        const answeredCount = () => {
            let count = 0;
            document.querySelectorAll('.paper-q').forEach((card) => {
                if (isAnswered(Number(card.dataset.id))) count++;
            });
            return count;
        };

        const updateProgress = () => {
            const el = document.getElementById('answeredCount');
            if (el) el.textContent = String(answeredCount());
        };

        // 单题状态回显：已选项 / 答题卡点 / 标记按钮
        const refreshCard = (id) => {
            const card = cardOf(id);
            if (!card) return;
            const letters = lettersOf(answers[id]);
            card.querySelectorAll('.option-item').forEach((item) => {
                item.classList.toggle('selected', letters.includes(item.dataset.letter));
            });
            card.querySelectorAll('[data-input]').forEach((input) => {
                const value = String(answers[id] ?? '');
                if (input.value !== value) input.value = value;
            });
            const flagBtn = card.querySelector('[data-flag]');
            if (flagBtn) flagBtn.classList.toggle('flagged', Boolean(signs[id]));
            // 已作答时给题目卡左侧序号点亮颜色，便于快速识别做过/没做
            const noEl = card.querySelector('.paper-q-no');
            if (noEl) noEl.classList.toggle('answered', isAnswered(id));
            const dot = dotOf(id);
            if (dot) {
                dot.classList.toggle('answered', isAnswered(id));
                dot.classList.toggle('flagged', Boolean(signs[id]));
            }
            updateProgress();
        };

        const setSaveState = (text) => {
            const el = document.getElementById('saveState');
            if (el) el.textContent = text || '';
        };

        const nowText = () => {
            const d = new Date();
            return String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0') + ':' + String(d.getSeconds()).padStart(2, '0');
        };

        const openCamera = () => {
            const camera = document.getElementById('faceCamera');
            if (!camera) return;
            camera.extraData = { sessionid: sessionId };
            camera.open = true;
        };

        // 作答保存：Session::Save 返回 faceVerify=1 表示到了实人认证时间点
        const save = async (reason) => {
            if (finished || saving || !sessionId) return;
            if (!dirty && reason !== 'force') return;
            saving = true;
            setSaveState('保存中…');
            try {
                const res = await peRequest.post('index.php/exam/app/session/save', {
                    sessionId,
                    userAnswer: answers,
                    signs,
                });
                dirty = false;
                setSaveState('已保存 ' + nowText());
                if (res && Number(res.faceVerify) === 1 && faceRequired) openCamera();
            } catch (e) {
                setSaveState('保存失败，稍后重试');
            } finally {
                saving = false;
            }
        };

        const scheduleSave = () => {
            clearTimeout(saveTimer);
            saveTimer = setTimeout(() => save('input'), 1200);
        };

        // 选项作答
        document.querySelectorAll('.option-item').forEach((item) => {
            item.addEventListener('click', () => {
                const card = item.closest('.paper-q');
                if (!card || finished) return;
                const id = Number(card.dataset.id);
                const letter = item.dataset.letter;
                if (card.dataset.mode === 'multi') {
                    const set = new Set(lettersOf(answers[id]));
                    if (set.has(letter)) set.delete(letter);
                    else set.add(letter);
                    answers[id] = Array.from(set).sort().join('');
                } else {
                    answers[id] = letter;
                }
                dirty = true;
                refreshCard(id);
                scheduleSave();
            });
        });

        // 主观题作答
        document.querySelectorAll('[data-input]').forEach((input) => {
            input.addEventListener('input', () => {
                if (finished) return;
                const id = Number(input.dataset.input);
                answers[id] = input.value;
                dirty = true;
                refreshCard(id);
                scheduleSave();
            });
            input.addEventListener('blur', () => save('input'));
        });

        // 标记题
        document.querySelectorAll('[data-flag]').forEach((btn) => {
            btn.addEventListener('click', () => {
                if (finished) return;
                const id = Number(btn.dataset.flag);
                if (signs[id]) delete signs[id];
                else signs[id] = String(id);
                dirty = true;
                refreshCard(id);
                scheduleSave();
            });
        });

        // 答题卡定位：一页一题模式直接翻到该题，整页模式滚动定位
        const cards = [...document.querySelectorAll('.paper-q')];
        const sections = [...document.querySelectorAll('.paper-group')];
        const pagerText = document.getElementById('pagerText');
        const pagerNo = document.getElementById('pagerNo');
        const prevQBtn = document.getElementById('prevQBtn');
        const nextQBtn = document.getElementById('nextQBtn');
        let currentIndex = 0;

        const paintPager = (index) => {
            if (pagerText) pagerText.textContent = (index + 1) + ' / ' + (cards.length || totalNumber);
            if (pagerNo) pagerNo.textContent = String(index + 1);
            if (prevQBtn) prevQBtn.disabled = index <= 0;
            if (nextQBtn) nextQBtn.disabled = index >= cards.length - 1;
        };

        const showQuestion = (index, scrollToTop) => {
            if (!cards.length) return;
            currentIndex = Math.min(Math.max(index, 0), cards.length - 1);
            cards.forEach((card, i) => card.classList.toggle('hidden', i !== currentIndex));
            // 分组标题跟随当前题所在分组显示，避免出现空分组头
            sections.forEach((section) => {
                const hasVisible = [...section.querySelectorAll('.paper-q')].some((card) => !card.classList.contains('hidden'));
                section.classList.toggle('hidden', !hasVisible);
            });
            document.querySelectorAll('.rd-dot').forEach((dot) => {
                dot.classList.toggle('active', Number(dot.dataset.index ?? 0) === currentIndex);
            });
            paintPager(currentIndex);
            if (scrollToTop) {
                const card = cards[currentIndex];
                if (card) {
                    const top = card.getBoundingClientRect().top + window.scrollY - 96;
                    window.scrollTo({ top, behavior: 'smooth' });
                }
            }
        };

        document.querySelectorAll('.rd-dot').forEach((dot) => {
            dot.addEventListener('click', () => {
                const id = Number(dot.dataset.goto);
                const index = cards.findIndex((card) => Number(card.dataset.id) === id);
                if (index < 0) return;
                if (singleMode) {
                    showQuestion(index, true);
                    return;
                }
                const card = cards[index];
                card.scrollIntoView({ behavior: 'smooth', block: 'start' });
                card.classList.add('active');
                setTimeout(() => card.classList.remove('active'), 1600);
            });
        });

        if (prevQBtn) prevQBtn.addEventListener('click', () => showQuestion(currentIndex - 1, true));
        if (nextQBtn) nextQBtn.addEventListener('click', () => showQuestion(currentIndex + 1, true));

        // 倒计时：服务端给出剩余秒数作为基线，前端按真实时间递减
        const totalSeconds = Number(page.dataset.remaining) || 0;
        const expiredAtStart = totalSeconds <= 0;
        const deadline = Date.now() + totalSeconds * 1000;
        const timerEl = document.getElementById('paperTimer');
        const timerTextEl = document.getElementById('paperTimerText');

        const formatTime = (seconds) => {
            if (seconds >= 3600) {
                const h = Math.floor(seconds / 3600);
                const m = Math.floor((seconds % 3600) / 60);
                const s = seconds % 60;
                return h + ':' + String(m).padStart(2, '0') + ':' + String(s).padStart(2, '0');
            }
            const m = Math.floor(seconds / 60);
            const s = seconds % 60;
            return String(m).padStart(2, '0') + ':' + String(s).padStart(2, '0');
        };

        const tickTimer = () => {
            const left = Math.max(0, Math.round((deadline - Date.now()) / 1000));
            if (timerTextEl) timerTextEl.textContent = formatTime(left);
            if (timerEl) timerEl.classList.toggle('urgent', left <= 300);
            if (left <= 0) {
                clearInterval(countdownTimer);
                if (!finished && !expiredAtStart) finish(true);
            }
        };

        const setButtonsDisabled = (disabled) => {
            document.querySelectorAll('.paper-submit').forEach((btn) => {
                btn.disabled = disabled;
            });
        };

        // 交卷：实际交卷由 Session::Finish 完成，返回 ehid 后跳阅卷详情
        async function finish(auto) {
            if (finished) return;
            const unanswered = totalNumber - answeredCount();
            if (!auto) {
                const ok = await Pe.utils.confirm({
                    title: '交卷确认',
                    content: unanswered > 0 ? '还有 ' + unanswered + ' 题未作答，确定要交卷吗？' : '确定要交卷吗？',
                    okText: '交卷',
                    okType: 'danger',
                });
                if (!ok) return;
            }
            finished = true;
            setButtonsDisabled(true);
            clearInterval(countdownTimer);
            clearInterval(autoSaveTimer);
            clearTimeout(saveTimer);
            Pe.utils.showLoading('正在提交试卷……');
            try {
                const res = await peRequest.post('index.php/exam/app/session/finish', {
                    sessionId,
                    userAnswer: answers,
                });
                const ehid = res && res.ehid;
                if (!ehid) throw new Error('交卷失败，请稍后重试');
                window.location = 'index.php/exam/app/history/result?ehId=' + encodeURIComponent(ehid);
            } catch (e) {
                finished = false;
                setButtonsDisabled(false);
                Pe.utils.error(e.message || '交卷失败，请稍后重试');
            } finally {
                Pe.utils.hideLoading();
            }
        }

        document.querySelectorAll('.paper-submit').forEach((btn) => {
            btn.addEventListener('click', () => finish(false));
        });

        // 实人认证：pe-camera 拍照上传后由 Session::FaceVerify 校验
        const camera = document.getElementById('faceCamera');
        if (camera) {
            camera.extraData = { sessionid: sessionId };
            camera.addEventListener('pe-camera-success', () => {
                Pe.utils.success('实人确认通过');
            });
            camera.addEventListener('pe-camera-fail', () => {
                Pe.utils.error('实人确认未通过，请重新拍照');
            });
        }

        // 正式考试开启切屏检测：达到上限自动交卷
        if (formal && screenNumber > 0) {
            let leaveCount = 0;
            document.addEventListener('visibilitychange', () => {
                if (document.visibilityState !== 'hidden' || finished) return;
                leaveCount++;
                if (leaveCount >= screenNumber) {
                    Pe.utils.error('您已切屏 ' + leaveCount + ' 次，系统将自动交卷');
                    finish(true);
                } else {
                    Pe.utils.error('检测到切屏（第 ' + leaveCount + ' 次），累计 ' + screenNumber + ' 次将自动交卷');
                }
            });
        }

        // 离开页面前确认：后退使用项目确认组件；刷新/关闭仍由浏览器原生提醒兜底
        let leaveAllowed = false;
        let leaveConfirming = false;
        let leaveGuardReady = false;
        const initialHistoryLength = window.history.length;

        const onBeforeUnload = (event) => {
            if (finished || leaveAllowed) return;
            event.preventDefault();
            event.returnValue = '';
        };
        window.addEventListener('beforeunload', onBeforeUnload);

        const pushLeaveGuard = () => {
            if (finished || leaveAllowed) return;
            try {
                window.history.pushState({ paperLeaveGuard: true }, '', window.location.href);
                leaveGuardReady = true;
            } catch (error) {
                // 浏览器不允许改写历史时，继续依赖原生 beforeunload
            }
        };

        const leavePage = (fallback) => {
            leaveAllowed = true;
            window.removeEventListener('beforeunload', onBeforeUnload);
            if (leaveGuardReady && initialHistoryLength > 1) {
                window.history.go(-2);
                return;
            }
            window.location.href = fallback;
        };

        const confirmLeave = async (fallback) => {
            if (finished || leaveAllowed) return true;
            if (leaveConfirming) return false;
            leaveConfirming = true;
            const ok = await Pe.utils.confirm({
                title: '离开答题页？',
                content: '当前试卷尚未交卷，离开后未保存的作答可能丢失。确定要离开吗？',
                okText: '离开',
                cancelText: '继续答题',
                okType: 'danger',
                maskClosable: false,
            });
            leaveConfirming = false;
            if (!ok || finished) return false;
            leavePage(fallback);
            return true;
        };

        pushLeaveGuard();

        window.addEventListener('popstate', () => {
            if (finished || leaveAllowed) return;
            // 退回守卫记录后立刻补回，保证取消后下一次后退仍会被拦截
            pushLeaveGuard();
            confirmLeave('index.php/exam/app');
        });

        if (expiredAtStart) {
            if (timerTextEl) timerTextEl.textContent = '00:00';
            Pe.utils.error('本场考试时间已结束，请交卷');
        } else {
            tickTimer();
            countdownTimer = setInterval(tickTimer, 1000);
        }

        // 兜底定时保存，避免长时间停留未触发保存
        autoSaveTimer = setInterval(() => {
            if (dirty) save('tick');
        }, 20000);

        updateProgress();
        // 一页一题模式初始化，整页模式保持全部可见
        if (singleMode) showQuestion(0, false);
    });
    {/literal}
</script>
</body>
</html>
