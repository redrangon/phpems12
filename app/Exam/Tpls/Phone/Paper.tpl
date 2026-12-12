{extends file="LayOut"}

{block name="appTitle"}{$paper.exam|default:"答题"}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="bodyClass"}paper-page-body{/block}
{block name="appContent"}
    {if $error}
        <div class="error-card">
            {$error}
            <br />
            <a href="index.php/exam/phone">返回考试中心</a>
        </div>
    {else}
        <script type="application/json" id="paperQuestionData">{$questionsJson|nofilter}</script>
        <div class="paper-page"
             id="paperPage"
             data-session-id="{$sessionId}"
             data-total="{$totalNumber}"
             data-remaining="{$remaining}"
             data-formal="{if $formal}1{else}0{/if}"
             data-face="{if $faceRequired}1{else}0{/if}"
             data-face-interval="{$faceInterval}"
             data-screen="{$screenNumber}"
             data-answers="{$answersJson}"
             data-signs="{$signsJson}">
            <div class="paper-status">
                <span class="paper-timer" id="paperTimer">
                    <pe-icon name="time" size="18"></pe-icon>
                    <span id="timerText">--:--</span>
                </span>
                <span class="paper-state" id="saveState"></span>
            </div>

            <pe-card thin class="paper-summary">
                <h1>{$paper.exam}</h1>
                <p>{$paper.typeLabel} · 共 {$totalNumber} 题 · 已答 <span id="answeredCount">{$answeredNumber}</span> 题</p>
            </pe-card>

            <div id="questionCards">
                {if $groups}
                    <pe-card thin class="q-card" id="questionCard"
                             data-index="0" data-id="0" data-mode="text" data-type="">
                        <div class="q-head">
                            <span class="q-no"><b id="qNo">1</b><span id="qType"></span></span>
                        </div>
                        <div class="q-material" id="qMaterial" hidden></div>
                        <div class="q-content" id="qContent"></div>
                        <div class="q-options" id="qOptions"></div>
                        <textarea class="q-textarea" id="qAnswer" placeholder="请输入答案" hidden></textarea>
                    </pe-card>
                {/if}
            </div>

            {if !$groups}
                <pe-card thin class="empty-card"><div class="empty-tip">本场试卷没有题目，请联系监考老师。</div></pe-card>
            {/if}

            <div class="answer-sheet" id="answerSheet" aria-hidden="true">
                <div class="sheet-head">
                    <h2>答题卡</h2>
                    <button class="sheet-close" type="button" id="sheetClose">收起</button>
                </div>
                <div id="dotGroups">
                    {foreach $groups as $group}
                        <div class="dot-group">
                            <p class="dot-group-title">{$group.title}</p>
                            <div class="dot-grid">
                                {foreach $group.dots as $dot}
                                    <button class="sheet-dot{if $dot.answered} answered{/if}{if $dot.flagged} flagged{/if}" type="button" data-goto="{$dot.id}">{$dot.no}</button>
                                {/foreach}
                            </div>
                        </div>
                    {/foreach}
                </div>
            </div>

            <footer class="paper-footer" id="paperFooter">
                <button class="foot-action" type="button" id="prevBtn" aria-label="上一题">
                    <pe-icon name="arrow-left" size="22"></pe-icon>
                    <span>上一题</span>
                </button>
                <button class="foot-action" type="button" id="flagBtn" aria-label="标记本题">
                    <pe-icon name="star-outline" size="22" id="flagIcon"></pe-icon>
                    <span id="flagText">标记</span>
                </button>
                <button class="foot-submit" type="button" id="submitBtn">交卷</button>
                <button class="foot-action" type="button" id="sheetToggle" aria-label="打开答题卡">
                    <pe-icon name="grid" size="22"></pe-icon>
                    <span>答题卡</span>
                </button>
                <button class="foot-action" type="button" id="nextBtn" aria-label="下一题">
                    <pe-icon name="arrow-right" size="22"></pe-icon>
                    <span>下一题</span>
                </button>
            </footer>
        </div>

        <pe-camera id="faceCamera" title="实人确认" width="90vw" verify-url="index.php/exam/app/session/verify" field-name="face"></pe-camera>
    {/if}
{/block}


{if !$error}
<script type="module">
    {block name="appScript"}
    import peRequest from './resources/components/core/pe-request.js';
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();const page = document.getElementById('paperPage');
        if (!page) return;

        const sessionId = page.dataset.sessionId || '';
        const total = Number(page.dataset.total) || 0;
        const formal = page.dataset.formal === '1';
        const faceRequired = page.dataset.face === '1';
        const faceInterval = Number(page.dataset.faceInterval) || 0;
        const screenNumber = Number(page.dataset.screen) || 0;
        const answers = {};
        const signs = {};
        const parseJson = function (text) {
            try { return JSON.parse(text || '{}') || {}; } catch (error) { return {}; }
        };
        const serverAnswers = parseJson(page.dataset.answers);
        const serverSigns = parseJson(page.dataset.signs);
        Object.keys(serverAnswers).forEach(function (id) { answers[id] = String(serverAnswers[id] ?? ''); });
        Object.keys(serverSigns).forEach(function (id) { signs[id] = String(serverSigns[id] ?? ''); });

        const questions = (function () {
            try {
                const data = JSON.parse(document.getElementById('paperQuestionData').textContent || '[]');
                return Array.isArray(data) ? data : [];
            } catch (error) {
                return [];
            }
        })();
        const card = document.getElementById('questionCard');
        const qNo = document.getElementById('qNo');
        const qType = document.getElementById('qType');
        const qMaterial = document.getElementById('qMaterial');
        const qContent = document.getElementById('qContent');
        const qOptions = document.getElementById('qOptions');
        const qAnswer = document.getElementById('qAnswer');
        const flagBtn = document.getElementById('flagBtn');
        const flagText = document.getElementById('flagText');
        const flagIcon = document.getElementById('flagIcon');
        let current = 0;
        let finished = false;
        let saving = false;
        let dirty = false;
        let saveTimer = null;
        let autoSaveTimer = null;
        let countdownTimer = null;
        let leaveCount = 0;
        let touchStartX = 0;
        let touchStartY = 0;
        let touchTracking = false;
        let suppressClickUntil = 0;

        const lettersOf = function (value) {
            return String(value ?? '').toUpperCase().replace(/[^A-Z]/g, '').split('').filter(Boolean).sort();
        };

        const answeredCount = function () {
            let count = 0;
            Object.keys(answers).forEach(function (id) {
                const value = String(answers[id] ?? '').trim();
                if (value !== '') count++;
            });
            return count;
        };

        const nowText = function () {
            const date = new Date();
            return String(date.getHours()).padStart(2, '0') + ':' + String(date.getMinutes()).padStart(2, '0');
        };

        const setSaveState = function (text) {
            const el = document.getElementById('saveState');
            if (el) el.textContent = text || '';
        };

        const refreshCard = function (id) {
            if (!card || Number(card.dataset.id) !== Number(id)) return;
            const letters = lettersOf(answers[id]);
            card.querySelectorAll('.q-option').forEach(function (option) {
                option.classList.toggle('selected', letters.indexOf(option.dataset.letter) !== -1);
            });
            if (qAnswer && !qAnswer.hidden) {
                const value = String(answers[id] ?? '');
                if (qAnswer.value !== value) qAnswer.value = value;
            }
        };

        const refreshDots = function () {
            document.querySelectorAll('.sheet-dot').forEach(function (dot) {
                const id = dot.dataset.goto;
                dot.classList.toggle('answered', String(answers[id] ?? '').trim() !== '');
                dot.classList.toggle('flagged', !!signs[id]);
                dot.classList.toggle('current', Number(dot.textContent) === current + 1);
            });
            const counter = document.getElementById('answeredCount');
            if (counter) counter.textContent = String(answeredCount());
        };

        const showQuestion = function (index, direction) {
            if (!card || index < 0 || index >= questions.length) return;
            const question = questions[index];
            current = index;
            card.dataset.index = String(index);
            card.dataset.id = String(question.id);
            card.dataset.mode = question.mode || 'text';
            card.dataset.type = question.typeName || '';
            qNo.textContent = String(question.no ?? index + 1);
            qType.textContent = question.typeName || '';
            qType.className = 'q-type' + (question.tagClass ? ' ' + question.tagClass.replace('tag-', '') : '');

            flagBtn.classList.toggle('on', !!signs[question.id]);
            if (flagText) flagText.textContent = signs[question.id] ? '已标记' : '标记';
            if (flagIcon) flagIcon.setAttribute('name', signs[question.id] ? 'star' : 'star-outline');

            if (question.hasParent && question.parentHtml) {
                qMaterial.hidden = false;
                qMaterial.innerHTML = question.parentHtml;
            } else {
                qMaterial.hidden = true;
                qMaterial.innerHTML = '';
            }
            qContent.innerHTML = question.contentHtml || '';

            qOptions.innerHTML = '';
            const answer = String(answers[question.id] ?? question.answer ?? '');
            if (question.isChoice) {
                qAnswer.hidden = true;
                qAnswer.value = '';
                (question.options || []).forEach(function (option) {
                    const button = document.createElement('button');
                    button.type = 'button';
                    button.className = 'q-option';
                    button.dataset.letter = option.letter;
                    button.innerHTML = '<span class="letter">' + option.letter + '</span><span class="text"></span>';
                    button.querySelector('.text').textContent = option.text;
                    button.classList.toggle('selected', lettersOf(answer).indexOf(option.letter) !== -1);
                    button.addEventListener('click', function () {
                        if (finished || Date.now() < suppressClickUntil) return;
                        const id = Number(question.id);
                        const letter = option.letter;
                        if (question.mode === 'multi') {
                            const set = new Set(lettersOf(answers[id]));
                            if (set.has(letter)) set.delete(letter);
                            else set.add(letter);
                            answers[id] = Array.from(set).sort().join('');
                        } else {
                            answers[id] = letter;
                        }
                        dirty = true;
                        refreshCard(id);
                        refreshDots();
                        scheduleSave();
                    });
                    qOptions.appendChild(button);
                });
            } else {
                qAnswer.hidden = false;
                qAnswer.value = answer;
                qAnswer.placeholder = '请输入答案';
            }

            document.getElementById('prevBtn').disabled = current <= 0;
            document.getElementById('nextBtn').disabled = current >= questions.length - 1;
            refreshDots();
            window.scrollTo(0, 0);

            if (direction) {
                card.classList.remove('slide-next', 'slide-prev');
                void card.offsetWidth;
                card.classList.add(direction === 'prev' ? 'slide-prev' : 'slide-next');
            }
        };

        const save = async function (force) {
            if (finished || saving || !sessionId) return;
            if (!dirty && !force) return;
            saving = true;
            setSaveState('保存中…');
            try {
                const result = await peRequest.post('index.php/exam/app/session/save', {
                    sessionId: sessionId,
                    userAnswer: answers,
                    signs: signs
                });
                dirty = false;
                setSaveState('已保存 ' + nowText());
                if (result && Number(result.faceVerify) === 1 && faceRequired) openCamera();
            } catch (error) {
                setSaveState('保存失败，稍后重试');
            } finally {
                saving = false;
            }
        };

        const scheduleSave = function () {
            clearTimeout(saveTimer);
            saveTimer = setTimeout(function () { save(false); }, 1200);
        };

        const openCamera = function () {
            const camera = document.getElementById('faceCamera');
            if (!camera) return;
            camera.extraData = {sessionid: sessionId};
            camera.open = true;
        };

        const finish = async function (auto) {
            if (finished) return;
            const unanswered = total - answeredCount();
            if (!auto) {
                const text = unanswered > 0
                    ? '还有 ' + unanswered + ' 题未作答，确定交卷吗？交卷后不能修改。'
                    : '确定交卷吗？交卷后不能修改。';
                const confirmed = await Phone.confirm(text, {
                    title: '交卷确认',
                    confirmText: '交卷',
                    cancelText: '继续答题'
                });
                if (!confirmed) return;
            }
            finished = true;
            clearInterval(countdownTimer);
            clearInterval(autoSaveTimer);
            clearTimeout(saveTimer);
            setSaveState('正在交卷…');
            try {
                const result = await peRequest.post('index.php/exam/app/session/finish', {
                    sessionId: sessionId,
                    userAnswer: answers
                });
                if (!result || !result.ehid) throw new Error('交卷失败，请稍后重试');
                window.location.href = 'index.php/exam/phone/history/result?ehId=' + encodeURIComponent(result.ehid);
            } catch (error) {
                finished = false;
                setSaveState('');
                Phone.fail(error);
            }
        };

        if (qAnswer) {
            qAnswer.addEventListener('input', function () {
                if (finished) return;
                const question = questions[current];
                if (!question || question.isChoice) return;
                answers[question.id] = qAnswer.value;
                dirty = true;
                refreshDots();
                scheduleSave();
            });
            qAnswer.addEventListener('blur', function () { save(false); });
        }

        if (flagBtn) {
            flagBtn.addEventListener('click', function () {
                if (finished) return;
                const question = questions[current];
                if (!question) return;
                const id = Number(question.id);
                if (signs[id]) delete signs[id];
                else signs[id] = String(id);
                flagBtn.classList.toggle('on', !!signs[id]);
                if (flagText) flagText.textContent = signs[id] ? '已标记' : '标记';
                if (flagIcon) flagIcon.setAttribute('name', signs[id] ? 'star' : 'star-outline');
                dirty = true;
                refreshDots();
                scheduleSave();
            });
        }

        document.getElementById('prevBtn').addEventListener('click', function () {
            showQuestion(current - 1, 'prev');
        });
        document.getElementById('nextBtn').addEventListener('click', function () {
            showQuestion(current + 1, 'next');
        });

        // 原生左右滑动切题，不引入 swiper，避免额外 DOM 和依赖
        if (card) {
            card.addEventListener('touchstart', function (event) {
                if (event.touches.length !== 1) return;
                if (event.target.closest('button, textarea, input, a')) return;
                touchStartX = event.touches[0].clientX;
                touchStartY = event.touches[0].clientY;
                touchTracking = true;
            }, {passive: true});
            card.addEventListener('touchend', function (event) {
                if (!touchTracking) return;
                touchTracking = false;
                const touch = event.changedTouches[0];
                if (!touch) return;
                const dx = touch.clientX - touchStartX;
                const dy = touch.clientY - touchStartY;
                if (Math.abs(dx) < 60 || Math.abs(dx) < Math.abs(dy) * 1.3) return;
                suppressClickUntil = Date.now() + 320;
                if (dx < 0) showQuestion(current + 1, 'next');
                else showQuestion(current - 1, 'prev');
            }, {passive: true});
            card.addEventListener('touchcancel', function () {
                touchTracking = false;
            }, {passive: true});
        }

        const sheet = document.getElementById('answerSheet');
        const toggleSheet = function (open) {
            if (!sheet) return;
            sheet.classList.toggle('open', open);
            sheet.setAttribute('aria-hidden', open ? 'false' : 'true');
        };
        document.getElementById('sheetToggle').addEventListener('click', function () { toggleSheet(true); });
        document.getElementById('sheetClose').addEventListener('click', function () { toggleSheet(false); });
        document.querySelectorAll('.sheet-dot').forEach(function (dot) {
            dot.addEventListener('click', function () {
                const id = Number(dot.dataset.goto);
                const nextIndex = questions.findIndex(function (item) { return Number(item.id) === id; });
                if (nextIndex !== -1) showQuestion(nextIndex, nextIndex < current ? 'prev' : 'next');
                toggleSheet(false);
            });
        });

        document.getElementById('submitBtn').addEventListener('click', function () { finish(false); });

        // 计时：服务端剩余秒数为基线
        const remaining = Number(page.dataset.remaining) || 0;
        const expiredAtStart = remaining <= 0;
        const deadline = Date.now() + remaining * 1000;
        const timerEl = document.getElementById('paperTimer');
        const timerText = document.getElementById('timerText');
        const formatTime = function (seconds) {
            if (seconds >= 3600) {
                return String(Math.floor(seconds / 3600)).padStart(2, '0') + ':' +
                    String(Math.floor((seconds % 3600) / 60)).padStart(2, '0') + ':' +
                    String(seconds % 60).padStart(2, '0');
            }
            return String(Math.floor(seconds / 60)).padStart(2, '0') + ':' + String(seconds % 60).padStart(2, '0');
        };
        const tick = function () {
            const left = Math.max(0, Math.round((deadline - Date.now()) / 1000));
            if (timerText) timerText.textContent = formatTime(left);
            if (timerEl) timerEl.classList.toggle('urgent', left <= 300);
            if (left <= 0) {
                clearInterval(countdownTimer);
                if (!finished && !expiredAtStart) finish(true);
            }
        };
        tick();
        countdownTimer = setInterval(tick, 1000);
        autoSaveTimer = setInterval(function () { save(true); }, 30000);

        // 正式考试定时实人认证
        if (faceRequired && faceInterval > 0) {
            setInterval(function () {
                const shouldOpen = !finished;
                if (shouldOpen) openCamera();
            }, faceInterval * 60 * 1000);
        }
        const camera = document.getElementById('faceCamera');
        if (camera) {
            camera.extraData = {sessionid: sessionId};
            camera.addEventListener('pe-camera-success', function () { Phone.toast('实人认证通过'); });
            camera.addEventListener('pe-camera-close', function () {});
        }

        // 切屏检测
        if (formal && screenNumber > 0) {
            document.addEventListener('visibilitychange', function () {
                if (document.visibilityState !== 'hidden' || finished) return;
                leaveCount++;
                if (leaveCount >= screenNumber) {
                    Phone.toast('您已切屏 ' + leaveCount + ' 次，系统将自动交卷');
                    finish(true);
                } else {
                    Phone.toast('检测到切屏（第 ' + leaveCount + ' 次），累计 ' + screenNumber + ' 次将自动交卷');
                }
            });
        }

        // 离开页面前确认：后退使用项目确认组件；刷新/关闭仍由浏览器原生提醒兜底
        let leaveAllowed = false;
        let leaveConfirming = false;
        let leaveGuardReady = false;
        const initialHistoryLength = window.history.length;

        const onBeforeUnload = function (event) {
            if (finished || leaveAllowed) return;
            event.preventDefault();
            event.returnValue = '';
        };
        window.addEventListener('beforeunload', onBeforeUnload);

        const pushLeaveGuard = function () {
            if (finished || leaveAllowed) return;
            try {
                window.history.pushState({paperLeaveGuard: true}, '', window.location.href);
                leaveGuardReady = true;
            } catch (error) {
                // 浏览器不允许改写历史时，继续依赖原生 beforeunload
            }
        };

        const leavePage = function (fallbackHref) {
            leaveAllowed = true;
            window.removeEventListener('beforeunload', onBeforeUnload);
            if (leaveGuardReady && initialHistoryLength > 1) {
                window.history.go(-2);
                return;
            }
            window.location.href = fallbackHref || 'index.php/exam/phone';
        };

        const confirmLeave = function (fallbackHref) {
            if (finished || leaveAllowed) return Promise.resolve(true);
            if (leaveConfirming) return Promise.resolve(false);
            leaveConfirming = true;
            return Phone.confirm('当前试卷尚未交卷，离开后未保存的作答可能丢失。确定要离开吗？', {
                title: '离开答题页？',
                confirmText: '离开',
                cancelText: '继续答题',
                maskClosable: false
            }).then(function (ok) {
                leaveConfirming = false;
                if (!ok || finished) return false;
                leavePage(fallbackHref);
                return true;
            });
        };

        pushLeaveGuard();

        window.addEventListener('popstate', function () {
            if (finished || leaveAllowed) return;
            // 退回守卫记录后立刻补回，保证取消后下一次后退仍会被拦截
            pushLeaveGuard();
            confirmLeave('index.php/exam/phone');
        });

        // 头部返回按钮默认会直接 history.back，这里改走同一套离开确认
        const paperHeader = document.querySelector('pe-phone-header');
        if (paperHeader) {
            paperHeader.addEventListener('pe-back', function (event) {
                if (finished || leaveAllowed) return;
                event.preventDefault();
                confirmLeave((event.detail && event.detail.href) || 'index.php/exam/phone');
            });
        }

        // 从未作答的第一题开始；全部答完则从第一题开始检查
        let startIndex = 0;
        for (let i = 0; i < questions.length; i++) {
            if (String(answers[Number(questions[i].id)] ?? '').trim() === '') {
                startIndex = i;
                break;
            }
        }
        showQuestion(startIndex);
        refreshDots();
    });
    {/block}
</script>
{/if}

