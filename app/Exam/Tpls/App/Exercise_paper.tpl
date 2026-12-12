{extends file="LayOut"}

{block name="appTitle"}试题练习{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="ExerciseMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="试题练习"></pe-breadcrumb>
                </pe-card>

                {if !$point.pointid}
                    <pe-card>
                        <pe-alert type="warning" title="请先选择知识点">请回到练习中心，从知识点列表里点「练习」进入本页。</pe-alert>
                    </pe-card>
                {else}
                    <div class="exercise-paper" id="paperRoot" data-basicid="{$basicId}" data-pointid="{$point.pointid}" data-start="{$start}" data-total="{$total}" data-progress="{$progress}">
                        <div class="paper-header">
                            <div>
                                <div class="paper-title">{$point.point}</div>
                                <div class="paper-info">
                                    <span>共 <strong>{$total}</strong> 题</span>
                                    <span>已练 <strong id="doneCount">{$progress}</strong> 题</span>
                                    <span>已答 <strong id="answeredCount">{$pointStats.answered}</strong> 题</span>
                                    <span class="info-right">对 <strong id="rightCount">{$pointStats.right}</strong></span>
                                    <span class="info-wrong">错 <strong id="wrongCount">{$pointStats.wrong}</strong></span>
                                    <span>正确率 <strong id="accuracyCount">{$pointStats.accuracyText}</strong></span>
                                    {if $progress > 0 && !$finished}<span>本次从第 <strong>{$startNo}</strong> 题继续</span>{/if}
                                </div>
                            </div>
                            <a class="paper-back" href="index.php/exam/app/exercise/page">
                                <pe-icon name="arrow-left" size="14"></pe-icon>练习中心
                            </a>
                        </div>

                        {if $finished}
                            <pe-alert type="success" title="该知识点已练完" style="margin-bottom: 10px;">可以继续重做，进度保持在全练完状态。</pe-alert>
                        {/if}

                        <div class="progress-bar-wrap">
                            <div class="progress-label">
                                <span>答题进度</span>
                                <span><strong id="progressCount">{$startNo}</strong> / <span id="totalCount">{$total}</span> 题</span>
                            </div>
                            <div class="progress-track">
                                <div class="progress-fill" id="progressFill" style="width: 0%;"></div>
                            </div>
                        </div>

                        <div class="question-nav-bar" id="questionNav">
                            {foreach $questions as $question}
                                <div class="q-dot{if $question.index == $start} active{/if}" data-index="{$question.index}" data-qid="{$question.id}">{$question.no}</div>
                            {/foreach}
                        </div>

                        {foreach $questions as $question}
                            <div class="question-area{if $question.index != $start} hidden{/if}" data-index="{$question.index}" data-qid="{$question.id}"
                                 data-type="{$question.type}" data-type-name="{$question.typeName}"
                                 data-answer="{$question.answerLetters}" data-choice="{if $question.choice}1{else}0{/if}"
                                 data-mode="{$question.answerMode}" data-exact="{if $question.exact}1{else}0{/if}"
                                 data-mastery="{if $question.mastery}1{else}0{/if}"
                                 data-multi="{if $question.multi}1{else}0{/if}" data-essay="{if $question.essay}1{else}0{/if}"
                                 data-attempts="{$question.attempts}"
                                 data-last-answer="{$question.lastAnswer|escape}"
                                 data-last-correct="{if $question.attempts > 0}{if $question.lastCorrect == true}1{elseif $question.lastCorrect == false}0{else}n{/if}{else}n{/if}">
                                <div class="paper-header">
                                    <div>
                                        <span class="question-number">{$question.no}</span>
                                        <span class="question-type-tag tag-{$question.tagClass}">{$question.typeName}</span>
                                        <span class="answer-status" data-role="answer-status"></span>
                                    </div>
                                    <div class="question-tools">
                                        <button type="button" class="flag-btn favor-btn" data-action="favor" data-qid="{$question.id}">
                                            <pe-icon name="star" size="14"></pe-icon><span class="favor-text">收藏</span>
                                        </button>
                                        <button type="button" class="flag-btn" data-action="flag">
                                            <pe-icon name="flag" size="14"></pe-icon><span class="flag-text">标记</span>
                                        </button>
                                        <button type="button" class="flag-btn feedback-btn" data-action="feedback">
                                            <pe-icon name="message" size="14"></pe-icon><span>错题反馈</span>
                                        </button>
                                        <button type="button" class="answer-toggle" data-action="toggle">显示答案</button>
                                    </div>
                                </div>

                                {if $question.material}
                                    <div class="material-box">
                                        <div class="material-label">材料</div>
                                        <div class="material-text">{$question.material.content}</div>
                                    </div>
                                {/if}

                                <div class="question-text">
                                    <span class="text-body">{$question.content}</span>
                                </div>

                                {if $question.answerMode == 'choice'}
                                    <ul class="options-list">
                                        {foreach $question.options as $option}
                                            <li class="option-item" data-value="{$option.value}">
                                                <span class="option-letter">{$option.value}</span>
                                                <span class="option-text">{$option.text}</span>
                                            </li>
                                        {/foreach}
                                    </ul>
                                    <div class="question-actions">
                                        {if $question.multi}
                                            <button type="button" class="show-answer-btn" data-action="confirm">确认作答</button>
                                        {/if}
                                    </div>
                                {elseif $question.answerMode == 'exact'}
                                    <div class="fill-box">
                                        <input type="text" class="fill-input" placeholder="请输入与标准答案完全一致的答案"
                                               autocomplete="off">
                                        <button type="button" class="show-answer-btn" data-action="confirm">提交答案</button>
                                    </div>
                                {else}
                                    <ul class="options-list mastery-options">
                                        {foreach $question.options as $option}
                                            <li class="option-item" data-value="{$option.value}">
                                                <span class="option-letter">{$option.value}</span>
                                                <span class="option-text">{$option.text}</span>
                                            </li>
                                        {/foreach}
                                    </ul>
                                {/if}

                                <div class="answer-section">
                                    <div class="answer-label">答案与解析</div>
                                    <div class="answer-content">
                                        {if $question.answerMode != 'mastery'}
                                            <p>正确答案：<span class="correct-answer">{$question.answer}</span></p>
                                        {/if}
                                        {if $question.explain && $question.answerMode != 'mastery'}<p><strong>解析：</strong>{$question.explain}</p>{/if}
                                        {if $question.answerMode == 'mastery'}<p class="answer-tip">本题为主观题，请选择掌握情况；选择「掌握」记为答对，选择「未掌握」记为答错。</p>{/if}
                                    </div>
                                    <div class="plugin-slot discuss-slot"
                                         data-plugin-slot="exercise.answer.after"
                                         data-basic-id="{$basicId}"
                                         data-point-id="{$point.pointid}"
                                         data-question-id="{$question.id}"
                                         data-attempts="{$question.attempts}"
                                         data-api-base="index.php/discuss/app/discuss"
                                         data-max-length="500"></div>
                                </div>
                            </div>
                        {/foreach}

                        <div class="paper-nav">
                            <button type="button" class="nav-btn prev" id="prevBtn">← 上一题</button>
                            <a class="nav-btn back" href="index.php/exam/app/exercise/page">返回练习中心</a>
                            <button type="button" class="nav-btn next" id="nextBtn">下一题 →</button>
                        </div>
                    </div>

                    <pe-modal id="feedbackModal" title="错题反馈" width="600px">
                        <div class="feedback-modal-body">
                            <p class="feedback-question-tip" id="feedbackQuestionTip">当前题目：第 1 题</p>
                            <pe-form id="feedbackForm">
                                <pe-select id="feedbackType" name="fbtype" label="错误类型"
                                           placeholder="请选择错误类型" required
                                ></pe-select>
                                <pe-textarea id="feedbackContent" name="fbcontent" label="错误描述"
                                             placeholder="请描述题目中的具体问题" rows="5" maxlength="500"
                                             required rules="required|max:500"
                                ></pe-textarea>
                            </pe-form>
                        </div>
                        <pe-button slot="footer" id="feedbackCancel">取消</pe-button>
                        <pe-button slot="footer" id="feedbackSubmit" type="primary">提交反馈</pe-button>
                    </pe-modal>
                {/if}
            </main>
        </div>
    </div>
{/block}
<script type="module">
    {block name="appScript"}
    {literal}
    import peRequest from './resources/components/core/pe-request.js';

    Pe.dom.ready(async function () {
        layOutInit();

        // 面包屑：首页 / 考试 / 分类祖先 / 考场 / 练习中心 / 知识点
        const pageCrumb = document.getElementById('pageCrumb');
        if (pageCrumb) {
            await Pe.utils.withMessage(async () => {
                const catId = Number(pageCrumb.dataset.catid) || 0;
                const breadCrumb = catId ? await peRequest.post('index.php/exam/app/category/bread', { catId }) : [];
                pageCrumb.items = [
                    { label: '首页', href: 'index.php' },
                    { label: '考试', href: 'index.php/exam/app' },
                    ...(breadCrumb ?? []).map(item => ({
                        label: item.title,
                        href: 'index.php/exam/app?catId=' + item.id
                    })),
                    {
                        label: pageCrumb.dataset.title || '考场详情',
                        href: 'index.php/exam/app/basic?basicId=' + (Number(pageCrumb.dataset.basicid) || 0)
                    },
                    { label: '练习中心', href: 'index.php/exam/app/exercise/page' },
                    { label: pageCrumb.dataset.center || '试题练习' }
                ];
            });
        }

        const root = document.getElementById('paperRoot');
        if (!root) return;

        const areas = [...root.querySelectorAll('.question-area')];
        const dots = [...root.querySelectorAll('.q-dot')];
        const prevBtn = document.getElementById('prevBtn');
        const nextBtn = document.getElementById('nextBtn');
        const doneCount = document.getElementById('doneCount');
        const answeredCount = document.getElementById('answeredCount');
        const rightCount = document.getElementById('rightCount');
        const wrongCount = document.getElementById('wrongCount');
        const accuracyCount = document.getElementById('accuracyCount');
        const progressCount = document.getElementById('progressCount');
        const progressFill = document.getElementById('progressFill');
        const feedbackModal = document.getElementById('feedbackModal');
        const feedbackForm = document.getElementById('feedbackForm');
        const feedbackType = document.getElementById('feedbackType');
        const feedbackQuestionTip = document.getElementById('feedbackQuestionTip');
        const feedbackCancel = document.getElementById('feedbackCancel');
        const feedbackSubmit = document.getElementById('feedbackSubmit');
        let feedbackQuestionId = 0;
        let feedbackSubmitting = false;
        const feedbackTypes = ['答案错误', '题干错误', '知识点归类错误', '图片错误', '解析错误', '其他'];
        if (feedbackType) {
            feedbackType.options = feedbackTypes.map((value) => ({label: value, value}));
        }
        const pointId = Number(root.dataset.pointid) || 0;
        const basicId = Number(root.dataset.basicid) || 0;
        const total = areas.length;
        // 每题状态：服务端带回的答题记录优先，保证刷新后恢复选项、对错和填空内容
        const state = areas.map((area) => {
            const attempts = Number(area.dataset.attempts) || 0;
            const last = area.dataset.lastCorrect || 'n';
            const raw = area.dataset.lastAnswer || '';
            const mode = area.dataset.mode || 'choice';
            const mastery = mode === 'mastery';
            const exact = mode === 'exact';
            const choice = mode === 'choice';
            const chosen = raw === '' ? [] : (choice ? raw.split('') : [raw]);
            const correct = last === '1' ? true : (last === '0' ? false : null);
            return { judged: attempts > 0, correct, chosen, flagged: false, attempts, mode, mastery, exact, choice };
        });
        let current = Math.min(Math.max(Number(root.dataset.start) || 0, 0), Math.max(total - 1, 0));

        const renderDots = () => {
            dots.forEach((dot, i) => {
                dot.classList.toggle('active', i === current);
                dot.classList.toggle('answered', state[i].judged && state[i].correct === true);
                dot.classList.toggle('wrong', state[i].judged && state[i].correct === false);
                dot.classList.toggle('done', state[i].judged && state[i].correct === null);
                dot.classList.toggle('flagged', state[i].flagged);
            });
        };

        const renderStats = (stats) => {
            if (!stats) return;
            if (answeredCount) answeredCount.textContent = String(stats.answered ?? 0);
            if (rightCount) rightCount.textContent = String(stats.right ?? 0);
            if (wrongCount) wrongCount.textContent = String(stats.wrong ?? 0);
            if (accuracyCount) accuracyCount.textContent = String(stats.accuracyText ?? (String(stats.accuracy ?? 0) + '%'));
        };

        const renderProgress = (done) => {
            if (doneCount) doneCount.textContent = String(done);
            progressCount.textContent = String(current + 1);
            progressFill.style.width = Math.round((done / Math.max(total, 1)) * 100) + '%';
        };

        const paintOptions = (area, index) => {
            const qState = state[index];
            const answerLetters = (area.dataset.answer || '').toUpperCase();
            area.querySelectorAll('.option-item').forEach((option) => {
                const value = option.dataset.value;
                option.classList.remove('selected', 'correct', 'wrong');
                if (qState.chosen.includes(value)) option.classList.add('selected');
                if (!qState.judged) return;
                if (qState.mastery) {
                    if (value === qState.chosen[0]) {
                        option.classList.add(qState.correct === true ? 'correct' : 'wrong');
                    }
                    return;
                }
                if (answerLetters.includes(value)) option.classList.add('correct');
                else if (qState.chosen.includes(value)) option.classList.add('wrong');
            });
            const status = area.querySelector('[data-role="answer-status"]');
            if (status) {
                status.className = 'answer-status';
                status.textContent = '';
                if (qState.judged) {
                    if (qState.mastery) {
                        if (qState.correct === true) {
                            status.classList.add('is-right');
                            status.textContent = '已掌握';
                        } else if (qState.correct === false) {
                            status.classList.add('is-wrong');
                            status.textContent = '未掌握';
                        } else {
                            status.classList.add('is-info');
                            status.textContent = '已作答';
                        }
                    } else if (qState.correct === true) {
                        status.classList.add('is-right');
                        status.textContent = '已答对';
                    } else if (qState.correct === false) {
                        status.classList.add('is-wrong');
                        status.textContent = '已答错';
                    } else {
                        status.classList.add('is-info');
                        status.textContent = '已作答';
                    }
                }
            }
            const fill = area.querySelector('.fill-input');
            if (fill) {
                fill.disabled = qState.judged;
                if (qState.chosen[0] !== undefined) fill.value = qState.chosen[0];
            }
            const confirmBtn = area.querySelector('[data-action="confirm"]');
            if (confirmBtn) confirmBtn.disabled = qState.judged;
        };

        const show = (index) => {
            current = index;
            areas.forEach((area, i) => { area.classList.toggle('hidden', i !== index); });
            paintOptions(areas[index], index);
            prevBtn.disabled = index === 0;
            nextBtn.disabled = index >= total - 1;
            nextBtn.textContent = index >= total - 1 ? '已是最后一题' : '下一题 →';
            renderDots();
            renderProgress(Number(root.dataset.progress) || 0);
        };

        const judge = async (area, index, answer) => {
            const qState = state[index];
            if (qState.judged || !answer) return;
            let resp;
            try {
                resp = await peRequest.post('index.php/exam/app/exercise/answer', {
                    pointId,
                    questionId: Number(area.dataset.qid),
                    answer
                });
            } catch (e) {
                Pe.utils.error(e.message || '判题失败，请稍后重试');
                return;
            }
            qState.judged = true;
            qState.correct = resp.correct === true ? true : (resp.correct === false ? false : null);
            qState.attempts = Number(resp.attempts) || 1;
            area.dataset.attempts = String(qState.attempts);
            root.dataset.progress = String(resp.number ?? total);
            renderStats(resp.stats);
            paintOptions(area, index);
            document.dispatchEvent(new CustomEvent('exercise:answer-submitted', {
                detail: {
                    basicId,
                    pointId,
                    questionId: Number(area.dataset.qid),
                    attempts: qState.attempts
                }
            }));
            // 判完先只标对错，解析仍靠「显示答案」展开
            if (qState.correct === false) {
                Pe.utils.error(qState.mastery ? '已标记为未掌握，已加入复习' : '答错了，可以点「显示答案」看看解析');
            }
            show(current);
        };

        areas.forEach((area, index) => {
            area.classList.toggle('hidden', index !== current);

            area.querySelectorAll('.option-item').forEach((option) => {
                option.addEventListener('click', async () => {
                    const qState = state[index];
                    if (qState.judged) return;
                    const value = option.dataset.value;
                    if (area.dataset.multi === '1') {
                        // 多选/不定项：可反复勾选，点「确认作答」再判
                        const pos = qState.chosen.indexOf(value);
                        if (pos >= 0) qState.chosen.splice(pos, 1);
                        else qState.chosen.push(value);
                        paintOptions(area, index);
                        return;
                    }
                    qState.chosen = [value];
                    paintOptions(area, index);
                    await judge(area, index, value);
                });
            });

            const confirmBtn = area.querySelector('[data-action="confirm"]');
            if (confirmBtn) {
                const fill = area.querySelector('.fill-input');
                if (fill) {
                    fill.addEventListener('input', () => {
                        const qState = state[index];
                        if (qState.judged) return;
                        const value = fill.value.trim();
                        qState.chosen = value === '' ? [] : [value];
                    });
                }
                confirmBtn.addEventListener('click', async () => {
                    const qState = state[index];
                    const fill = area.querySelector('.fill-input');
                    if (fill) {
                        const value = fill.value.trim();
                        if (!value) return Pe.utils.error('请先填写答案');
                        qState.chosen = [value];
                        await judge(area, index, value);
                        return;
                    }
                    if (!qState.chosen.length) return Pe.utils.error('请先选择答案');
                    await judge(area, index, qState.chosen.join(''));
                });
            }

            area.querySelector('[data-action="toggle"]').addEventListener('click', (event) => {
                const section = area.querySelector('.answer-section');
                section.classList.toggle('show');
                event.currentTarget.textContent = section.classList.contains('show') ? '隐藏答案' : '显示答案';
            });

            // 收藏 / 取消收藏：走 Favor 控制器，正式考试期间接口会拒绝
            const favorBtn = area.querySelector('[data-action="favor"]');
            if (favorBtn) {
                favorBtn.addEventListener('click', async () => {
                    const questionId = Number(area.dataset.qid);
                    const favored = favorBtn.classList.contains('favored');
                    try {
                        await peRequest.post('index.php/exam/app/favor/' + (favored ? 'unfavor' : 'favor'), { questionId });
                        favorBtn.classList.toggle('favored', !favored);
                        const text = favorBtn.querySelector('.favor-text');
                        if (text) text.textContent = favored ? '收藏' : '已收藏';
                        Pe.utils.success(favored ? '已取消收藏' : '收藏成功');
                    } catch (e) {
                        Pe.utils.error(e.message || '操作失败，请稍后重试');
                    }
                });
            }

            const feedbackBtn = area.querySelector('[data-action="feedback"]');
            if (feedbackBtn) {
                feedbackBtn.addEventListener('click', () => {
                    feedbackQuestionId = Number(area.dataset.qid) || 0;
                    if (!feedbackQuestionId) {
                        Pe.utils.error('题目信息异常，请刷新后重试');
                        return;
                    }
                    feedbackQuestionTip.textContent = '当前题目：第 ' + (index + 1) + ' 题';
                    feedbackForm.reset();
                    feedbackModal.open = true;
                });
            }

            area.querySelector('[data-action="flag"]').addEventListener('click', (event) => {
                state[index].flagged = !state[index].flagged;
                const btn = event.currentTarget;
                btn.classList.toggle('flagged', state[index].flagged);
                btn.querySelector('.flag-text').textContent = state[index].flagged ? '已标记' : '标记';
                renderDots();
            });
        });

        feedbackCancel.addEventListener('pe-click', () => {
            feedbackModal.close();
        });

        feedbackSubmit.addEventListener('pe-click', async () => {
            if (feedbackSubmitting) return;
            const result = await feedbackForm.validate();
            if (!result.valid) return;
            const values = feedbackForm.getValues();
            const fbtype = String(values.fbtype || '').trim();
            const fbcontent = String(values.fbcontent || '').trim();
            if (!feedbackQuestionId || !fbtype || !fbcontent) {
                Pe.utils.error('请完整填写反馈内容');
                return;
            }

            feedbackSubmitting = true;
            feedbackSubmit.loading = true;
            try {
                await peRequest.post('index.php/exam/app/feed/add', {
                    fbquestionid: feedbackQuestionId,
                    fbtype: fbtype,
                    fbcontent: fbcontent
                });
                Pe.utils.success('反馈已提交');
                feedbackModal.close();
                feedbackForm.reset();
            } catch (e) {
                Pe.utils.error(e.message || '提交失败，请稍后重试');
            } finally {
                feedbackSubmitting = false;
                feedbackSubmit.loading = false;
            }
        });

        prevBtn.addEventListener('click', () => {
            const canPrev = current > 0;
            if (canPrev) show(current - 1);
        });
        nextBtn.addEventListener('click', () => {
            const canNext = current < total - 1;
            if (canNext) show(current + 1);
        });
        dots.forEach((dot) => dot.addEventListener('click', () => show(Number(dot.dataset.index))));

        show(current);
    });
    {/literal}
    {/block}
</script>
