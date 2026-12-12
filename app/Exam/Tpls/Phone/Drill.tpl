{extends file="LayOut"}

{block name="appTitle"}强化训练 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="bodyClass"}exercise-paper-body{/block}

{block name="appContent"}
    <pe-card thin class="point-head">
        <h1>强化训练</h1>
        <p>答错次日复习；答对后间隔逐步拉长，连续答对 5 次标记为已掌握。</p>
        <div class="point-stats">
            <span>今日待复习 <b>{$stats.due}</b></span>
            <span>复习题总量 <b>{$stats.total}</b></span>
            <span>已掌握 <b>{$stats.mastered}</b></span>
        </div>
        <div class="progress-line"><span id="progressBar" data-progress="0"></span></div>
    </pe-card>

    <pe-phone-tabs class="wrong-status-tabs" type="capsule" link-mode active-key="today">
        <pe-phone-tab-pane key="today" label="今日复习" href="index.php/exam/phone/drill/index"></pe-phone-tab-pane>
        <pe-phone-tab-pane key="history" label="复习记录" href="index.php/exam/phone/drill/history"></pe-phone-tab-pane>
    </pe-phone-tabs>

    {if $questions}
        <div id="questionWrap" data-total="{$questions|count}" data-start="0">
            <pe-card thin class="question-card" id="drillCard">
                <div class="q-head">
                    <span class="q-no" id="qNo">第 1 题</span>
                    <span class="q-progress" id="progressText">1 / {$questions|count}</span>
                    <span class="q-type" id="qType">试题</span>
                </div>
                <div class="drill-meta" id="qMeta"></div>
                <div class="material" id="materialBox" hidden></div>
                <div class="q-content" id="qContent"></div>
                <div class="options" id="optionList"></div>
                <div class="answer-actions">
                    <button class="submit-btn" type="button" id="submitBtn">提交答案</button>
                </div>
                <div id="resultBox" hidden></div>
            </pe-card>
        </div>

        {* 页脚操作条：上一题 / 收藏 / 题号 / 错题反馈 / 下一题 *}
        <footer class="paper-footer exercise-footer drill-footer" id="drillFooter">
            <button class="foot-action" type="button" id="prevBtn" aria-label="上一题">
                <pe-icon name="arrow-left" size="22"></pe-icon>
                <span>上一题</span>
            </button>
            <button class="foot-action" type="button" id="favorBtn" aria-label="收藏本题">
                <pe-icon name="star-outline" size="22"></pe-icon>
                <span id="favorText">收藏</span>
            </button>
            <button class="foot-action" type="button" id="sheetBtn" aria-label="题号">
                <pe-icon name="grid" size="22"></pe-icon>
                <span>题号</span>
            </button>
            <button class="foot-action" type="button" id="feedbackBtn" aria-label="错题反馈">
                <pe-icon name="message" size="22"></pe-icon>
                <span>错题反馈</span>
            </button>
            <button class="foot-action" type="button" id="nextBtn" aria-label="下一题">
                <pe-icon name="arrow-right" size="22"></pe-icon>
                <span id="nextText">下一题</span>
            </button>
        </footer>
    {else}
        <pe-card thin class="empty-card">
            <div class="empty-tip">今天没有到期的复习题。</div>
            <p class="drill-empty-tip">完成练习或错题后，系统会按复习间隔安排下一次复习。</p>
        </pe-card>
    {/if}

    <pe-phone-sheet id="feedbackSheet" title="错题反馈" mask-closable show-close>
        <div class="feedback-sheet-body">
            <p class="feedback-question-tip" id="feedbackQuestionTip">当前题目：第 1 题</p>
            <pe-form id="feedbackForm">
                <pe-phone-select id="feedbackType" name="fbtype" label="错误类型"
                                 placeholder="请选择错误类型" title="选择错误类型" required
                ></pe-phone-select>
                <pe-textarea id="feedbackContent" name="fbcontent" label="错误描述"
                             placeholder="请描述题目中的具体问题" rows="5" maxlength="500"
                             required rules="required|max:500"
                ></pe-textarea>
            </pe-form>
        </div>
        <div slot="footer" class="feedback-sheet-actions">
            <button type="button" class="secondary-btn feedback-cancel" id="feedbackCancel">取消</button>
            <button type="button" class="primary-btn feedback-submit" id="feedbackSubmit">提交反馈</button>
        </div>
    </pe-phone-sheet>

    {* 题目数据必须放在 appContent block 内：extends 模式下 block 外的顶层内容会被丢弃 *}
    <script type="application/json" id="questionData">{$questionsJson|nofilter}</script>
{/block}

<script type="module">
    {block name="appScript"}
    {literal}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();

        const dataEl = document.getElementById('questionData');
        if (!dataEl) return;
        const wrap = document.getElementById('questionWrap');
        if (!wrap) return;
        const questions = JSON.parse(dataEl.textContent);
        const total = questions.length;
        if (!total) return;

        let index = Math.min(Number(wrap.dataset.start) || 0, total - 1);
        let touchStartX = 0;
        let touchStartY = 0;
        let touchTracking = false;
        let suppressClickUntil = 0;
        const state = questions.map((question) => ({
            answered: false,
            correct: null,
            selected: [],
            exactValue: '',
            favorited: !!question.favorited
        }));

        const card = document.getElementById('drillCard');
        const qNo = document.getElementById('qNo');
        const qType = document.getElementById('qType');
        const qMeta = document.getElementById('qMeta');
        const materialBox = document.getElementById('materialBox');
        const qContent = document.getElementById('qContent');
        const optionList = document.getElementById('optionList');
        const submitBtn = document.getElementById('submitBtn');
        const favorBtn = document.getElementById('favorBtn');
        const favorText = document.getElementById('favorText');
        const sheetBtn = document.getElementById('sheetBtn');
        const feedbackBtn = document.getElementById('feedbackBtn');
        const feedbackSheet = document.getElementById('feedbackSheet');
        const feedbackForm = document.getElementById('feedbackForm');
        const feedbackType = document.getElementById('feedbackType');
        const feedbackQuestionTip = document.getElementById('feedbackQuestionTip');
        const feedbackCancel = document.getElementById('feedbackCancel');
        const feedbackSubmit = document.getElementById('feedbackSubmit');
        const resultBox = document.getElementById('resultBox');
        const prevBtn = document.getElementById('prevBtn');
        const nextBtn = document.getElementById('nextBtn');
        const nextText = document.getElementById('nextText');
        const progressText = document.getElementById('progressText');
        const progressBar = document.getElementById('progressBar');
        let feedbackQuestionId = 0;
        let feedbackSubmitting = false;
        let sheetMask = null;
        const feedbackTypes = ['答案错误', '题干错误', '知识点归类错误', '图片错误', '解析错误', '其他'];
        if (feedbackType) {
            feedbackType.options = feedbackTypes.map(function (value) {
                return { label: value, value: value };
            });
        }

        const renderResult = function (question, correct, response) {
            resultBox.hidden = false;
            resultBox.replaceChildren();
            const subjective = question.answerMode === 'mastery';
            resultBox.className = 'result-card ' + (correct === true ? 'ok' : (correct === false ? 'bad' : 'info'));
            const title = document.createElement('b');
            title.textContent = correct === true
                ? (subjective ? '已标记为掌握' : '回答正确')
                : (correct === false ? (subjective ? '已标记为未掌握' : '回答错误') : '已提交，请对照参考答案');
            resultBox.appendChild(title);

            const answer = response && response.answer ? response.answer : (question.answer || '');
            if (!subjective && answer) {
                const answerLine = document.createElement('div');
                answerLine.className = 'analysis';
                answerLine.textContent = '正确答案：' + answer;
                resultBox.appendChild(answerLine);
            }
            const explain = response && response.explain ? response.explain : (question.explain || '');
            if (explain && !subjective) {
                const explainLine = document.createElement('div');
                explainLine.className = 'analysis';
                explainLine.textContent = '解析：' + explain;
                resultBox.appendChild(explainLine);
            }
            const nextTime = response && response.nextTimeText ? response.nextTimeText : '';
            if (nextTime) {
                const nextLine = document.createElement('div');
                nextLine.className = 'analysis drill-next';
                nextLine.textContent = '下次复习：' + nextTime;
                resultBox.appendChild(nextLine);
            }
        };

        const render = function () {
            const question = questions[index];
            const qState = state[index];
            const mode = question.answerMode || 'choice';
            const subjective = mode === 'mastery';
            const exact = mode === 'exact';
            const typeClass = (question.tagClass || 'single').replace('tag-', '');

            qNo.textContent = '第 ' + (index + 1) + ' 题';
            qType.textContent = question.typeName || (subjective ? '主观题' : '试题');
            qType.className = 'q-type ' + typeClass;
            qMeta.replaceChildren();
            const pointSpan = document.createElement('span');
            pointSpan.className = 'drill-point';
            pointSpan.textContent = question.pointName || '强化训练';
            qMeta.appendChild(pointSpan);
            const metaText = document.createElement('span');
            metaText.textContent = ' · 阶段 ' + (question.stage || 0)
                + ' · 连续答对 ' + (question.streak || 0) + ' 次'
                + ' · 累计答错 ' + (question.wrongCount || 0) + ' 次';
            qMeta.appendChild(metaText);
            progressText.textContent = (index + 1) + ' / ' + total;
            if (progressBar) {
                progressBar.style.width = Math.round((index + 1) / total * 100) + '%';
            }

            qContent.textContent = question.content || '';
            if (question.material) {
                materialBox.hidden = false;
                materialBox.textContent = question.material;
            } else {
                materialBox.hidden = true;
                materialBox.textContent = '';
            }

            optionList.replaceChildren();
            submitBtn.hidden = true;
            submitBtn.disabled = qState.answered;
            resultBox.hidden = true;
            resultBox.replaceChildren();
            resultBox.className = '';

            if (mode === 'choice') {
                question.options.forEach(function (option) {
                    const button = document.createElement('button');
                    button.type = 'button';
                    button.className = 'option';
                    button.dataset.value = option.letter;
                    const letter = document.createElement('span');
                    letter.className = 'option-letter';
                    letter.textContent = option.letter;
                    const text = document.createElement('span');
                    text.className = 'option-text';
                    text.textContent = option.text;
                    button.appendChild(letter);
                    button.appendChild(text);
                    button.addEventListener('click', function () {
                        if (qState.answered || Date.now() < suppressClickUntil) return;
                        if (question.multi) {
                            const pos = qState.selected.indexOf(option.letter);
                            if (pos >= 0) qState.selected.splice(pos, 1);
                            else qState.selected.push(option.letter);
                            button.classList.toggle('selected');
                            submitBtn.hidden = false;
                        } else {
                            qState.selected = [option.letter];
                            optionList.querySelectorAll('.option').forEach(function (item) {
                                item.classList.toggle('selected', item === button);
                            });
                            submit();
                        }
                    });
                    optionList.appendChild(button);
                });
                if (question.multi) submitBtn.hidden = false;
            } else if (exact) {
                const input = document.createElement('input');
                input.type = 'text';
                input.className = 'fill-input';
                input.autocomplete = 'off';
                input.placeholder = '请输入与标准答案完全一致的答案';
                input.value = qState.exactValue || '';
                input.addEventListener('input', function () {
                    qState.exactValue = input.value;
                    qState.selected = input.value.trim() === '' ? [] : [input.value.trim()];
                });
                optionList.appendChild(input);
                submitBtn.hidden = false;
            } else {
                question.options.forEach(function (item) {
                    const button = document.createElement('button');
                    button.type = 'button';
                    button.className = 'option';
                    button.dataset.value = item.letter;
                    const letter = document.createElement('span');
                    letter.className = 'option-letter';
                    letter.textContent = item.letter;
                    const text = document.createElement('span');
                    text.className = 'option-text';
                    text.textContent = item.text;
                    button.appendChild(letter);
                    button.appendChild(text);
                    button.addEventListener('click', function () {
                        if (qState.answered || Date.now() < suppressClickUntil) return;
                        qState.selected = [item.letter];
                        optionList.querySelectorAll('.option').forEach(function (option) {
                            option.classList.toggle('selected', option === button);
                        });
                        submit();
                    });
                    optionList.appendChild(button);
                });
            }

            if (qState.answered) {
                submitBtn.disabled = true;
                const fill = optionList.querySelector('.fill-input');
                if (fill) {
                    fill.disabled = true;
                    fill.value = qState.exactValue || qState.selected[0] || '';
                }
                optionList.querySelectorAll('.option').forEach(function (item) {
                    item.disabled = true;
                    if (qState.selected.indexOf(item.dataset.value) !== -1) item.classList.add('selected');
                    if (mode === 'mastery') {
                        if (item.dataset.value === qState.selected[0]) {
                            item.classList.add(qState.correct === true ? 'correct' : 'wrong');
                        }
                        return;
                    }
                    if (question.answerLetters && question.answerLetters.indexOf(item.dataset.value) !== -1) {
                        item.classList.add('correct');
                    } else if (qState.selected.indexOf(item.dataset.value) !== -1) {
                        item.classList.add('wrong');
                    }
                });
                renderResult(question, qState.correct);
            }

            favBtnState(qState.favorited);
            prevBtn.disabled = index <= 0;
            nextText.textContent = index >= total - 1 ? '完成复习' : '下一题';
            if (card) {
                card.classList.remove('slide-next', 'slide-prev');
                void card.offsetWidth;
                if (index > 0) card.classList.add('slide-next');
            }
            window.scrollTo(0, 0);
        };

        const favBtnState = function (favorited) {
            if (!favorBtn) return;
            favorBtn.classList.toggle('on', favorited);
            favorText.textContent = favorited ? '已收藏' : '收藏';
        };

        const goTo = function (nextIndex, direction) {
            if (nextIndex < 0 || nextIndex >= total) return false;
            index = nextIndex;
            render();
            if (card && direction) {
                card.classList.remove('slide-next', 'slide-prev');
                void card.offsetWidth;
                card.classList.add(direction === 'prev' ? 'slide-prev' : 'slide-next');
            }
            return true;
        };

        const closeSheet = function () {
            if (!sheetMask) return;
            sheetMask.hidden = true;
            document.body.classList.remove('qsheet-open');
        };

        const openSheet = function () {
            if (!sheetMask) {
                sheetMask = document.createElement('div');
                sheetMask.className = 'qsheet-mask';
                sheetMask.hidden = true;
                sheetMask.innerHTML = '<div class="qsheet-panel" role="dialog" aria-label="题号导航">' +
                    '<div class="qsheet-head"><b>题号</b>' +
                    '<button type="button" class="qsheet-close" aria-label="关闭">×</button></div>' +
                    '<div class="qsheet-grid"></div></div>';
                document.body.appendChild(sheetMask);
                sheetMask.addEventListener('click', function (event) {
                    if (event.target === sheetMask) closeSheet();
                });
                sheetMask.querySelector('.qsheet-close').addEventListener('click', closeSheet);
            }
            const grid = sheetMask.querySelector('.qsheet-grid');
            grid.innerHTML = '';
            questions.forEach(function (question, i) {
                const button = document.createElement('button');
                button.type = 'button';
                button.className = 'qsheet-item' + (i === index ? ' on' : '');
                button.textContent = String(i + 1);
                button.addEventListener('click', function () {
                    closeSheet();
                    if (i !== index) goTo(i, i > index ? 'next' : 'prev');
                });
                grid.appendChild(button);
            });
            sheetMask.hidden = false;
            document.body.classList.add('qsheet-open');
        };

        sheetBtn.addEventListener('click', openSheet);

        const submit = async function () {
            const qState = state[index];
            const question = questions[index];
            if (qState.answered) return;
            const mode = question.answerMode || 'choice';
            const subjective = mode === 'mastery';
            if (mode === 'exact') {
                const fill = optionList.querySelector('.fill-input');
                const value = fill ? fill.value.trim() : '';
                if (!value) {
                    Phone.toast('请先填写答案');
                    return;
                }
                qState.selected = [value];
                qState.exactValue = value;
            }
            if (!qState.selected.length) {
                Phone.toast(subjective ? '请选择掌握情况' : '请先选择答案');
                return;
            }
            const submitIndex = index;
            const answer = mode === 'choice' ? qState.selected.slice().sort().join('') : qState.selected[0];
            qState.answered = true;
            submitBtn.disabled = true;
            try {
                const payload = {
                    questionId: question.id,
                    answer: answer
                };
                const response = await Phone.request('index.php/exam/phone/drill/submit', payload);
                if (index !== submitIndex) return;
                qState.correct = response.correct === true ? true : (response.correct === false ? false : null);
                const fill = optionList.querySelector('.fill-input');
                if (fill) {
                    fill.disabled = true;
                    fill.value = answer;
                }
                optionList.querySelectorAll('.option').forEach(function (item) {
                    item.disabled = true;
                    if (mode === 'mastery') {
                        if (item.dataset.value === answer) {
                            item.classList.add(qState.correct === true ? 'correct' : 'wrong');
                        }
                        return;
                    }
                    if (response.answerLetters && response.answerLetters.indexOf(item.dataset.value) !== -1) {
                        item.classList.add('correct');
                    } else if (qState.selected.indexOf(item.dataset.value) !== -1) {
                        item.classList.add('wrong');
                    }
                });
                renderResult(question, qState.correct, response);
                Phone.toast.success(qState.correct ? (subjective ? '已记录为掌握' : '已记录，继续保持') : (subjective ? '已记录为未掌握，已加入复习' : '已记录，下次复习会及时安排'));
            } catch (error) {
                if (index === submitIndex) {
                    qState.answered = false;
                    submitBtn.disabled = false;
                }
                Phone.fail(error);
            }
        };

        prevBtn.addEventListener('click', function () {
            goTo(index - 1, 'prev');
        });
        nextBtn.addEventListener('click', function () {
            if (index >= total - 1) {
                window.location.href = 'index.php/exam/phone/drill/index';
                return;
            }
            goTo(index + 1, 'next');
        });

        if (card) {
            card.addEventListener('touchstart', function (event) {
                if (event.touches.length !== 1) return;
                if (event.target.closest && event.target.closest('button, input, a')) return;
                touchStartX = event.touches[0].clientX;
                touchStartY = event.touches[0].clientY;
                touchTracking = true;
            }, { passive: true });

            card.addEventListener('touchend', function (event) {
                if (!touchTracking || !event.changedTouches.length) return;
                touchTracking = false;
                const end = event.changedTouches[0];
                const dx = end.clientX - touchStartX;
                const dy = end.clientY - touchStartY;
                if (Math.abs(dx) < 60 || Math.abs(dx) < Math.abs(dy) * 1.3) return;
                suppressClickUntil = Date.now() + 320;
                if (dx < 0) goTo(index + 1, 'next');
                else goTo(index - 1, 'prev');
            }, { passive: true });
        }

        submitBtn.addEventListener('click', submit);

        favorBtn.addEventListener('click', async function () {
            const qState = state[index];
            const question = questions[index];
            try {
                await Phone.request('index.php/exam/app/favor/' + (qState.favorited ? 'unfavor' : 'favor'), {
                    questionId: question.id
                });
                qState.favorited = !qState.favorited;
                favBtnState(qState.favorited);
                Phone.toast(qState.favorited ? '已加入收藏' : '已取消收藏');
            } catch (error) {
                Phone.fail(error);
            }
        });

        const closeFeedback = function () {
            feedbackSheet.open = false;
        };

        const openFeedback = function () {
            const question = questions[index];
            feedbackQuestionId = Number(question && question.id) || 0;
            if (!feedbackQuestionId) {
                Phone.fail('题目信息异常，请刷新后重试');
                return;
            }
            feedbackQuestionTip.textContent = '当前题目：第 ' + (index + 1) + ' 题';
            feedbackForm.reset();
            feedbackSheet.open = true;
        };

        feedbackBtn.addEventListener('click', openFeedback);
        feedbackCancel.addEventListener('click', closeFeedback);
        feedbackSubmit.addEventListener('click', async function () {
            if (feedbackSubmitting) return;
            const result = await feedbackForm.validate();
            if (!result.valid) return;
            const values = feedbackForm.getValues();
            const fbtype = String(values.fbtype || '').trim();
            const fbcontent = String(values.fbcontent || '').trim();
            if (!feedbackQuestionId || !fbtype || !fbcontent) {
                Phone.fail('请完整填写反馈内容');
                return;
            }
            feedbackSubmitting = true;
            feedbackSubmit.disabled = true;
            try {
                await Phone.request('index.php/exam/app/feed/add', {
                    fbquestionid: feedbackQuestionId,
                    fbtype: fbtype,
                    fbcontent: fbcontent
                });
                Phone.toast('反馈已提交');
                feedbackSheet.open = false;
                feedbackForm.reset();
            } catch (error) {
                Phone.fail(error);
            } finally {
                feedbackSubmitting = false;
                feedbackSubmit.disabled = false;
            }
        });

        render();
    });
    {/literal}
    {/block}
</script>
