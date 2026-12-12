{extends file="LayOut"}

{block name="appTitle"}强化训练 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <div class="exam-layout">
            {include file="ExerciseMenu"}

            <main>
                <pe-card thin style="margin: 10px auto;">
                    <pe-breadcrumb id="pageCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-title="{$basic.basic}" data-center="强化训练"></pe-breadcrumb>
                </pe-card>

                <pe-card title="强化训练">
                    <div class="drill-summary">
                        <div class="drill-summary-item">
                            <span class="drill-summary-value">{$stats.due}</span>
                            <span class="drill-summary-label">今日待复习</span>
                        </div>
                        <div class="drill-summary-item">
                            <span class="drill-summary-value">{$stats.total}</span>
                            <span class="drill-summary-label">复习题总量</span>
                        </div>
                        <div class="drill-summary-item">
                            <span class="drill-summary-value mastered">{$stats.mastered}</span>
                            <span class="drill-summary-label">已掌握</span>
                        </div>
                        <div class="drill-summary-tip">答错次日复习；答对按 1、2、4、7、15、30 天逐步拉长间隔，连续答对 5 次标记为已掌握。</div>
                    </div>

                    <div class="drill-tabs">
                        <a class="drill-tab active" href="index.php/exam/app/drill/index">今日复习</a>
                        <a class="drill-tab" href="index.php/exam/app/drill/history">复习记录</a>
                    </div>

                    {if $questions}
                        <div class="exercise-paper drill-paper" id="drillPaper" data-total="{$questions|count}">
                            <div class="progress-bar-wrap">
                                <div class="progress-label">
                                    <span>复习进度</span>
                                    <span><strong id="progressCount">1</strong> / <span id="totalCount">{$questions|count}</span> 题</span>
                                </div>
                                <div class="progress-track">
                                    <div class="progress-fill" id="progressFill" style="width: 0%;"></div>
                                </div>
                            </div>

                            <div class="question-nav-bar" id="questionNav">
                                {foreach $questions as $question}
                                    <div class="q-dot{if $question.index == 0} active{/if}" data-index="{$question.index}" data-qid="{$question.id}">{$question.no}</div>
                                {/foreach}
                            </div>

                            {foreach $questions as $question}
                                <div class="question-area{if $question.index != 0} hidden{/if}" data-index="{$question.index}" data-qid="{$question.id}"
                                     data-type="{$question.typeId}" data-type-name="{$question.typeName}"
                                     data-answer="{$question.answerLetters}" data-choice="{if $question.isChoice}1{else}0{/if}"
                                     data-mode="{$question.answerMode}" data-exact="{if $question.exact}1{else}0{/if}"
                                     data-mastery="{if $question.mastery}1{else}0{/if}"
                                     data-multi="{if $question.isMulti}1{else}0{/if}" data-essay="{if $question.isEssay}1{else}0{/if}"
                                     data-favorited="{if $question.favorited}1{else}0{/if}">
                                    <div class="paper-header">
                                        <div>
                                            <span class="question-number">{$question.no}</span>
                                            <span class="question-type-tag {$question.tagClass}">{$question.typeName}</span>
                                            <span class="answer-status" data-role="answer-status"></span>
                                        </div>
                                        <div class="question-tools">
                                            <button type="button" class="flag-btn favor-btn{if $question.favorited} favored{/if}" data-action="favor" data-qid="{$question.id}">
                                                <pe-icon name="star" size="14"></pe-icon><span class="favor-text">{if $question.favorited}已收藏{else}收藏{/if}</span>
                                            </button>
                                            <button type="button" class="flag-btn feedback-btn" data-action="feedback">
                                                <pe-icon name="message" size="14"></pe-icon><span>错题反馈</span>
                                            </button>
                                        </div>
                                    </div>

                                    <div class="drill-question-meta">
                                        <span class="drill-point">{$question.pointName}</span>
                                        <span>阶段 {$question.stage} · 连续答对 {$question.streak} 次 · 累计答错 {$question.wrongCount} 次</span>
                                    </div>

                                    {if $question.hasParent}
                                        <div class="material-box">
                                            <div class="material-label">材料</div>
                                            <div class="material-text">{$question.parentHtml|nofilter}</div>
                                        </div>
                                    {/if}

                                    <div class="question-text">
                                        <span class="text-body">{$question.contentHtml|nofilter}</span>
                                    </div>

                                    {if $question.isChoice}
                                        <ul class="options-list">
                                            {foreach $question.options as $option}
                                                <li class="option-item" data-value="{$option.letter}">
                                                    <span class="option-letter">{$option.letter}</span>
                                                    <span class="option-text">{$option.text}</span>
                                                </li>
                                            {/foreach}
                                        </ul>
                                        {if $question.isMulti}
                                            <div class="question-actions">
                                                <button type="button" class="show-answer-btn" data-action="confirm">确认作答</button>
                                            </div>
                                        {/if}
                                    {elseif $question.exact}
                                        <div class="fill-box">
                                            <input type="text" class="fill-input" placeholder="请输入与标准答案完全一致的答案"
                                                   autocomplete="off">
                                            <button type="button" class="show-answer-btn" data-action="confirm">提交答案</button>
                                        </div>
                                    {else}
                                        <ul class="options-list mastery-options">
                                            {foreach $question.options as $option}
                                                <li class="option-item" data-value="{$option.letter}">
                                                    <span class="option-letter">{$option.letter}</span>
                                                    <span class="option-text">{$option.text}</span>
                                                </li>
                                            {/foreach}
                                        </ul>
                                    {/if}

                                    <div class="answer-section" data-role="answer-section">
                                        <div class="answer-label">答案与解析</div>
                                        <div class="answer-content">
                                            {if $question.answerMode != 'mastery'}
                                                <p>正确答案：<span class="correct-answer">{$question.answer|escape}</span></p>
                                            {/if}
                                            {if $question.explain && $question.answerMode != 'mastery'}<p><strong>解析：</strong>{$question.explain|escape}</p>{/if}
                                            {if $question.mastery}<p class="answer-tip">本题为主观题，请选择掌握情况；选择「掌握」记为答对，选择「未掌握」记为答错。</p>{/if}
                                            <p class="drill-next" data-role="next-time">下次复习：{$question.nextTimeText|escape}</p>
                                        </div>
                                    </div>
                                </div>
                            {/foreach}

                            <div class="paper-nav">
                                <button type="button" class="nav-btn prev" id="prevBtn">← 上一题</button>
                                <a class="nav-btn back" href="index.php/exam/app/drill/index">返回强化训练</a>
                                <button type="button" class="nav-btn next" id="nextBtn">下一题 →</button>
                            </div>
                        </div>
                    {else}
                        <div class="drill-empty">
                            <p>今天没有到期的复习题。</p>
                            <p class="drill-empty-tip">完成练习或错题后，系统会按复习间隔安排下一次复习。</p>
                        </div>
                    {/if}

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
                </pe-card>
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
                    { label: '强化训练' }
                ];
            });
        }

        const root = document.getElementById('drillPaper');
        if (!root) return;

        const areas = [...root.querySelectorAll('.question-area')];
        const dots = [...root.querySelectorAll('.q-dot')];
        const prevBtn = document.getElementById('prevBtn');
        const nextBtn = document.getElementById('nextBtn');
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
            feedbackType.options = feedbackTypes.map((value) => ({ label: value, value }));
        }

        const state = areas.map((area) => ({
            judged: false,
            correct: null,
            chosen: [],
            favorited: area.dataset.favorited === '1',
            mode: area.dataset.mode || 'choice',
            mastery: (area.dataset.mode || 'choice') === 'mastery',
            exact: (area.dataset.mode || 'choice') === 'exact'
        }));
        let current = 0;

        const renderDots = () => {
            dots.forEach((dot, i) => {
                dot.classList.toggle('active', i === current);
                dot.classList.toggle('answered', state[i].judged && state[i].correct === true);
                dot.classList.toggle('wrong', state[i].judged && state[i].correct === false);
            });
        };

        const renderProgress = () => {
            const done = state.filter((item) => item.judged).length;
            progressCount.textContent = String(current + 1);
            progressFill.style.width = Math.round((done / Math.max(areas.length, 1)) * 100) + '%';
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
                    } else {
                        status.classList.add('is-wrong');
                        status.textContent = '已答错';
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
            const answerSection = area.querySelector('[data-role="answer-section"]');
            if (answerSection) answerSection.classList.toggle('show', qState.judged);
        };

        const show = (index) => {
            current = index;
            areas.forEach((area, i) => { area.classList.toggle('hidden', i !== index); });
            paintOptions(areas[index], index);
            prevBtn.disabled = index === 0;
            nextBtn.disabled = index >= areas.length - 1;
            nextBtn.textContent = index >= areas.length - 1 ? '已是最后一题' : '下一题 →';
            renderDots();
            renderProgress();
        };

        const submitCurrent = async () => {
            const index = current;
            const area = areas[index];
            const qState = state[index];
            if (!qState || qState.judged) return;
            const fill = area.querySelector('.fill-input');
            if (fill) {
                const value = fill.value.trim();
                if (!value) {
                    Pe.utils.error('请先填写答案');
                    return;
                }
                qState.chosen = [value];
            }
            if (!qState.chosen.length) {
                Pe.utils.error(qState.mastery ? '请选择掌握情况' : '请先选择答案');
                return;
            }
            const confirmBtn = area.querySelector('[data-action="confirm"]');
            if (confirmBtn) confirmBtn.disabled = true;
            try {
                const response = await peRequest.post('index.php/exam/app/drill/submit', {
                    questionId: Number(area.dataset.qid),
                    answer: qState.chosen.slice().sort().join('')
                });
                qState.judged = true;
                qState.correct = response.correct === true ? true : (response.correct === false ? false : null);
                const answerEl = area.querySelector('.correct-answer');
                if (answerEl && response.answer) answerEl.textContent = response.answer;
                const nextEl = area.querySelector('[data-role="next-time"]');
                if (nextEl && response.nextTimeText) nextEl.textContent = '下次复习：' + response.nextTimeText;
                if (index === current) paintOptions(area, index);
                renderDots();
                renderProgress();
                Pe.utils.success(qState.correct === true
                    ? (qState.mastery ? '已记录为掌握' : '已记录，继续保持')
                    : (qState.mastery ? '已记录为未掌握，已加入复习' : '已记录，下次复习会及时安排'));
            } catch (error) {
                if (confirmBtn) confirmBtn.disabled = false;
                Pe.utils.error(error.message || '提交失败');
            }
        };

        areas.forEach((area, index) => {
            area.querySelectorAll('.option-item').forEach((option) => {
                option.addEventListener('click', async () => {
                    const qState = state[index];
                    if (qState.judged) return;
                    const value = option.dataset.value;
                    if (area.dataset.multi === '1') {
                        const pos = qState.chosen.indexOf(value);
                        if (pos >= 0) qState.chosen.splice(pos, 1);
                        else qState.chosen.push(value);
                        paintOptions(area, index);
                        return;
                    }
                    qState.chosen = [value];
                    paintOptions(area, index);
                    await submitCurrent();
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
                confirmBtn.addEventListener('click', submitCurrent);
            }

            const favorBtn = area.querySelector('[data-action="favor"]');
            if (favorBtn) {
                favorBtn.addEventListener('click', async () => {
                    const questionId = Number(area.dataset.qid);
                    const qState = state[index];
                    const favored = qState.favorited;
                    try {
                        await peRequest.post('index.php/exam/app/favor/' + (favored ? 'unfavor' : 'favor'), { questionId });
                        qState.favorited = !favored;
                        favorBtn.classList.toggle('favored', qState.favorited);
                        const text = favorBtn.querySelector('.favor-text');
                        if (text) text.textContent = qState.favorited ? '已收藏' : '收藏';
                        Pe.utils.success(qState.favorited ? '收藏成功' : '已取消收藏');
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
            if (current > 0) show(current - 1);
        });
        nextBtn.addEventListener('click', () => {
            if (current < areas.length - 1) show(current + 1);
        });
        dots.forEach((dot) => dot.addEventListener('click', () => show(Number(dot.dataset.index))));

        show(0);
    });
    {/literal}
    {/block}
</script>
