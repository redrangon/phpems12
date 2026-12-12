{extends file="LayOut"}

{block name="appTitle"}{$point.point|default:"试题练习"} - 练习{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="bodyClass"}exercise-paper-body{/block}
{block name="appContent"}
    <pe-card thin class="point-head">
        <h1>{$point.point|default:"试题练习"}</h1>
        <p>{if $point.pointdescribe}{$point.pointdescribe}{else}按顺序逐题作答，选择型题目提交后会显示答案解析。{/if}</p>
        <div class="point-stats">
            <span>已答 <b id="answeredCount">{$pointStats.answered}</b></span>
            <span>对 <b class="right" id="rightCount">{$pointStats.right}</b></span>
            <span>错 <b class="wrong" id="wrongCount">{$pointStats.wrong}</b></span>
            <span>正确率 <b id="accuracyCount">{$pointStats.accuracyText}</b></span>
        </div>
        <div class="progress-line"><span id="progressBar" data-progress="{$progressPercent}"></span></div>
    </pe-card>

    {if $finished}
        <div class="finished-tip">本知识点已练完，下面从第一题重新开始。</div>
    {/if}

    <div id="questionWrap"
         data-point-id="{$point.pointid}"
         data-total="{$total}"
         data-start="{$start}">
        {if $questions}
            <pe-card thin class="question-card" id="questionCard">
                <div class="q-head">
                    <span class="q-no" id="qNo">第 1 题</span>
                    <span class="q-progress" id="progressText">1 / {$total}</span>
                    <span class="q-type" id="qType">试题</span>
                </div>
                <div id="materialBox" class="material" hidden></div>
                <div class="q-content" id="qContent"></div>
                <div class="options" id="optionList"></div>
                <div class="answer-actions">
                    <button class="submit-btn" type="button" id="submitBtn">提交答案</button>
                </div>
                <div id="resultBox" hidden></div>
            </pe-card>
        {else}
            <pe-card thin class="empty-card"><div class="empty-tip">该知识点暂无练习题。</div></pe-card>
        {/if}
    </div>

    {* 页脚操作条：上一题 / 收藏 / 题号 / 错题反馈 / 下一题 *}
    <footer class="paper-footer exercise-footer" id="exerciseFooter">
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
        const pointId = Number(wrap.dataset.pointId) || 0;
        const total = questions.length;
        if (!total) return;

        let index = Math.min(Number(wrap.dataset.start) || 0, total - 1);
        let answered = false;
        let selected = [];
        let touchStartX = 0;
        let touchStartY = 0;
        let touchTracking = false;
        let suppressClickUntil = 0;

        const card = document.getElementById('questionCard');
        const qNo = document.getElementById('qNo');
        const qType = document.getElementById('qType');
        const materialBox = document.getElementById('materialBox');
        const qContent = document.getElementById('qContent');
        const optionList = document.getElementById('optionList');
        const submitBtn = document.getElementById('submitBtn');
        const favorBtn = document.getElementById('favorBtn');
        const favorText = document.getElementById('favorText');
        const feedbackBtn = document.getElementById('feedbackBtn');
        const feedbackSheet = document.getElementById('feedbackSheet');
        const feedbackForm = document.getElementById('feedbackForm');
        const feedbackType = document.getElementById('feedbackType');
        const feedbackQuestionTip = document.getElementById('feedbackQuestionTip');
        const feedbackCancel = document.getElementById('feedbackCancel');
        const feedbackSubmit = document.getElementById('feedbackSubmit');
        let feedbackQuestionId = 0;
        let feedbackSubmitting = false;
        const feedbackTypes = ['答案错误', '题干错误', '知识点归类错误', '图片错误', '解析错误', '其他'];
        if (feedbackType) {
            feedbackType.options = feedbackTypes.map(function (value) {
                return {label: value, value: value};
            });
        }
        const sheetBtn = document.getElementById('sheetBtn');
        const resultBox = document.getElementById('resultBox');
        const prevBtn = document.getElementById('prevBtn');
        const nextBtn = document.getElementById('nextBtn');
        const nextText = document.getElementById('nextText');
        const progressText = document.getElementById('progressText');
        const progressBar = document.getElementById('progressBar');
        const answeredCount = document.getElementById('answeredCount');
        const rightCount = document.getElementById('rightCount');
        const wrongCount = document.getElementById('wrongCount');
        const accuracyCount = document.getElementById('accuracyCount');
        if (progressBar) {
            progressBar.style.width = (Number(progressBar.dataset.progress) || 0) + '%';
        }

        const renderStats = function (stats) {
            if (!stats) return;
            if (answeredCount) answeredCount.textContent = String(stats.answered || 0);
            if (rightCount) rightCount.textContent = String(stats.right || 0);
            if (wrongCount) wrongCount.textContent = String(stats.wrong || 0);
            if (accuracyCount) accuracyCount.textContent = String(stats.accuracyText || (String(stats.accuracy || 0) + '%'));
        };

        const request = function (url, data) {
            return Phone.request(url, data);
        };

        const renderResult = function (question, correct) {
            const subjective = question.answerMode === 'mastery';
            resultBox.hidden = false;
            if (correct === true) {
                resultBox.className = 'result-card ok';
                resultBox.innerHTML = '<b>' + (subjective ? '已标记为掌握' : '回答正确') + '</b>';
            } else if (correct === false) {
                resultBox.className = 'result-card bad';
                resultBox.innerHTML = '<b>' + (subjective ? '已标记为未掌握' : '回答错误') + '</b>';
                if (!subjective && question.answer) {
                    resultBox.innerHTML += '<div class="analysis">正确答案：' + escapeHtml(question.answer) + '</div>';
                }
            } else {
                resultBox.className = 'result-card info';
                resultBox.innerHTML = '<b>已提交，请对照参考答案</b>' + (question.answer ? '<div class="analysis">参考答案：' + escapeHtml(question.answer) + '</div>' : '');
            }
            if (question.explain && !subjective) {
                const analysis = document.createElement('div');
                analysis.className = 'analysis';
                analysis.innerHTML = '<b>解析：</b>' + question.explain;
                resultBox.appendChild(analysis);
            }
        };

        const render = function (direction) {
            // 始终只渲染当前题卡，不把全部题目铺成 slide，控制 iOS 上的 DOM 内存占用
            const question = questions[index];
            const mode = question.answerMode || 'choice';
            const subjective = mode === 'mastery';
            const exact = mode === 'exact';
            answered = Number(question.attempts) > 0;
            const rawAnswer = question.lastAnswer || '';
            selected = rawAnswer === '' ? [] : (mode === 'choice' ? rawAnswer.split('') : [rawAnswer]);
            resultBox.hidden = true;
            resultBox.className = '';
            resultBox.innerHTML = '';
            qNo.textContent = '第 ' + (index + 1) + ' 题';
            const typeLabel = question.typeName || (subjective ? '主观题' : (question.multi ? '多选题' : '单选题'));
            qType.textContent = typeLabel;
            qType.className = 'q-type ' + (question.tagClass || 'fill');
            qContent.textContent = question.content || '';
            if (question.material && question.material.content) {
                materialBox.hidden = false;
                materialBox.textContent = question.material.content;
            } else {
                materialBox.hidden = true;
                materialBox.textContent = '';
            }

            optionList.innerHTML = '';
            submitBtn.hidden = true;
            submitBtn.disabled = false;
            favorBtn.disabled = false;
            favorBtn.classList.remove('on');
            favorText.textContent = '收藏';

            if (mode === 'choice') {
                question.options.forEach(function (option) {
                    const button = document.createElement('button');
                    button.type = 'button';
                    button.className = 'option';
                    button.dataset.value = option.value;
                    button.innerHTML = '<span class="option-letter">' + option.value + '</span>' +
                        '<span class="option-text"></span>';
                    button.querySelector('.option-text').textContent = option.text;
                    button.addEventListener('click', function () {
                        if (answered || Date.now() < suppressClickUntil) return;
                        if (question.multi) {
                            button.classList.toggle('selected');
                            selected = Array.from(optionList.querySelectorAll('.option.selected')).map(function (item) {
                                return item.dataset.value;
                            });
                        } else {
                            selected = [option.value];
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
                input.value = rawAnswer;
                input.addEventListener('input', function () {
                    selected = input.value.trim() === '' ? [] : [input.value.trim()];
                });
                optionList.appendChild(input);
                submitBtn.hidden = false;
            } else {
                question.options.forEach(function (item) {
                    const button = document.createElement('button');
                    button.type = 'button';
                    button.className = 'option';
                    button.dataset.value = item.value;
                    button.innerHTML = '<span class="option-letter">' + item.value + '</span><span class="option-text"></span>';
                    button.querySelector('.option-text').textContent = item.text;
                    button.addEventListener('click', function () {
                        if (answered || Date.now() < suppressClickUntil) return;
                        selected = [item.value];
                        optionList.querySelectorAll('.option').forEach(function (option) {
                            option.classList.toggle('selected', option === button);
                        });
                        submit();
                    });
                    optionList.appendChild(button);
                });
            }

            if (answered) {
                submitBtn.disabled = true;
                const inferred = question.lastCorrect === true ? true : (question.lastCorrect === false ? false : null);
                const fill = optionList.querySelector('.fill-input');
                if (fill) {
                    fill.disabled = true;
                    fill.value = rawAnswer;
                }
                optionList.querySelectorAll('.option').forEach(function (item) {
                    const value = item.dataset.value;
                    item.disabled = true;
                    if (selected.indexOf(value) !== -1) item.classList.add('selected');
                    if (mode === 'mastery') {
                        if (item.dataset.value === selected[0]) {
                            item.classList.add(inferred === true ? 'correct' : 'wrong');
                        }
                        return;
                    }
                    if (question.answerLetters && question.answerLetters.indexOf(value) !== -1) {
                        item.classList.add('correct');
                    } else if (selected.indexOf(value) !== -1) {
                        item.classList.add('wrong');
                    }
                });
                renderResult(question, inferred);
            }

            prevBtn.disabled = index <= 0;
            nextText.textContent = index >= total - 1 ? '完成练习' : '下一题';
            progressText.textContent = (index + 1) + ' / ' + total;
            if (progressBar) progressBar.style.width = Math.round((index + 1) / total * 100) + '%';
            if (card && direction) {
                card.classList.remove('slide-next', 'slide-prev');
                void card.offsetWidth;
                card.classList.add(direction === 'prev' ? 'slide-prev' : 'slide-next');
            }
            window.scrollTo(0, 0);
        };

        const goTo = function (nextIndex, direction) {
            if (nextIndex < 0 || nextIndex >= total) return false;
            index = nextIndex;
            render(direction);
            return true;
        };

        const submit = async function () {
            if (answered) return;
            const question = questions[index];
            const submitIndex = index;
            const mode = question.answerMode || 'choice';
            const subjective = mode === 'mastery';
            if (mode === 'exact') {
                const fill = optionList.querySelector('.fill-input');
                const value = fill ? fill.value.trim() : '';
                if (!value) {
                    Phone.toast('请先填写答案');
                    return;
                }
                selected = [value];
            }
            if (!selected.length) {
                Phone.toast(subjective ? '请选择掌握情况' : '请先选择答案');
                return;
            }
            const answer = mode === 'choice' ? selected.slice().sort().join('') : selected[0];

            // 先锁定状态，避免请求返回前重复点击选项造成重复提交
            answered = true;
            submitBtn.disabled = true;
            try {
                const payload = {
                    pointId: pointId,
                    questionId: question.id,
                    answer: answer
                };
                const result = await request('index.php/exam/phone/exercise/answer', payload);

                // 请求期间如果已切到其他题，丢弃这次结果，避免污染新题卡
                if (index !== submitIndex) return;

                const correct = result.correct === true ? true : (result.correct === false ? false : null);

                optionList.querySelectorAll('.option').forEach(function (item) {
                    item.disabled = true;
                    if (mode === 'mastery') {
                        if (item.dataset.value === selected[0]) {
                            item.classList.add(correct === true ? 'correct' : 'wrong');
                        }
                        return;
                    }
                    const value = item.dataset.value;
                    if (result.answerLetters && result.answerLetters.indexOf(value) !== -1) {
                        item.classList.add('correct');
                    } else if (selected.indexOf(value) !== -1) {
                        item.classList.add('wrong');
                    }
                });
                const fill = optionList.querySelector('.fill-input');
                if (fill) {
                    fill.disabled = true;
                    fill.value = answer;
                }
                renderResult(question, correct);
                renderStats(result.stats);
                submitBtn.disabled = true;
            } catch (error) {
                if (index === submitIndex) {
                    answered = false;
                    submitBtn.disabled = false;
                }
                Phone.fail(error);
            }
        };

        const escapeHtml = function (text) {
            const div = document.createElement('div');
            div.textContent = text || '';
            return div.innerHTML;
        };

        prevBtn.addEventListener('click', function () {
            goTo(index - 1, 'prev');
        });

        nextBtn.addEventListener('click', function () {
            if (index >= total - 1) {
                window.location.href = 'index.php/exam/phone/exercise/page';
                return;
            }
            goTo(index + 1, 'next');
        });

        if (card) {
            card.addEventListener('touchstart', function (event) {
                if (event.touches.length !== 1) return;
                const target = event.target;
                if (target.closest && target.closest('button, input, a')) return;
                touchStartX = event.touches[0].clientX;
                touchStartY = event.touches[0].clientY;
                touchTracking = true;
            }, {passive: true});

            card.addEventListener('touchend', function (event) {
                if (!touchTracking || !event.changedTouches.length) return;
                touchTracking = false;
                const end = event.changedTouches[0];
                const dx = end.clientX - touchStartX;
                const dy = end.clientY - touchStartY;
                if (Math.abs(dx) < 60 || Math.abs(dx) < Math.abs(dy) * 1.3) return;
                // 滑动后短时间内不响应选项点击，避免误选
                suppressClickUntil = Date.now() + 320;
                if (dx < 0) {
                    goTo(index + 1, 'next');
                } else {
                    goTo(index - 1, 'prev');
                }
            }, {passive: true});
        }

        submitBtn.addEventListener('click', submit);

        favorBtn.addEventListener('click', async function () {
            const question = questions[index];
            favorBtn.disabled = true;
            try {
                await request('index.php/exam/app/favor/favor', {questionId: question.id});
                favorBtn.classList.add('on');
                favorText.textContent = '已收藏';
                Phone.toast('已加入收藏');
            } catch (error) {
                Phone.fail(error);
                favorBtn.disabled = false;
            }
        });

        // 错题反馈：底部弹层收集当前题目的反馈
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
                await request('index.php/exam/app/feed/add', {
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

        // 题号菜单：底部弹层列出全部题号，点选直接跳题（面板懒创建，只建一次）
        let sheetMask = null;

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

        render();
    });
    {/literal}
{/block}
</script>

