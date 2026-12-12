{extends file="LayOut"}

{block name="appTitle"}错题本 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}
    <pe-card thin class="wrong-head-card">
        <h1>我的错题本</h1>
        <div class="wrong-head-stats">
            <span>待重做 <b>{$stats.pending}</b></span>
            <span>已掌握 <b>{$stats.mastered}</b></span>
        </div>
        <p>最近一次答对进入“已掌握”；强化训练按连续答对 5 次判定掌握。</p>
        <a class="wrong-export-phone" href="index.php/exam/phone/wrong/export?status={$status}&typeId={$typeId}">导出 Word（最多 100 题）</a>
    </pe-card>

    <pe-phone-tabs class="wrong-status-tabs" type="capsule" link-mode active-key="{$status}">
        <pe-phone-tab-pane key="pending" label="待重做" href="index.php/exam/phone/wrong/index?status=pending"></pe-phone-tab-pane>
        <pe-phone-tab-pane key="mastered" label="已掌握" href="index.php/exam/phone/wrong/index?status=mastered"></pe-phone-tab-pane>
    </pe-phone-tabs>

    <div class="wrong-list" id="wrongList" data-page="1" data-limit="{$limit}" data-total="{$total}" data-basic-id="{$basicId}" data-status="{$status}">
        {if $wrongs}
            {foreach $wrongs as $wrong}
                <pe-card thin class="wrong-card" data-id="{$wrong.id}">
                    <div class="wrong-card-top">
                        <div class="wrong-card-tags">
                            <span class="wrong-tag {$wrong.tagClass}">{$wrong.typeName}</span>
                            <span class="wrong-point">{$wrong.pointName}</span>
                        </div>
                        <span class="wrong-status{if $wrong.mastered} mastered{/if}">{$wrong.statusText}</span>
                    </div>
                    {if $wrong.hasParent}
                        <div class="parent-text">{$wrong.parentHtml|nofilter}</div>
                    {/if}
                    <div class="q-content">{$wrong.contentHtml|nofilter}</div>
                    {if $wrong.isChoice}
                        <div class="wrong-options">
                            {foreach $wrong.options as $option}
                                <div class="wrong-option{if $option.correct} correct{/if}">
                                    <span class="letter">{$option.letter}</span>
                                    <span class="text">{$option.text}</span>
                                </div>
                            {/foreach}
                        </div>
                    {/if}
                    <div class="wrong-answer">
                        <div><span>你的答案</span><b class="user">{if $wrong.lastAnswerEmpty}未作答{else}{$wrong.lastAnswer|escape}{/if}</b></div>
                        {if $wrong.showCorrectAnswer}
                            <div><span>正确答案</span><b>{$wrong.answer|escape}</b></div>
                        {else}
                            <div class="wrong-answer-tip"><span>判定</span><b>{$wrong.answerTip|escape}</b></div>
                        {/if}
                    </div>
                    {if $wrong.hasExplain && $wrong.answerMode != 'mastery'}
                        <div class="wrong-explain"><b>解析</b>{$wrong.explainHtml|nofilter}</div>
                    {/if}
                    <div class="wrong-card-foot">
                        <span>作答 {$wrong.attempts} 次 · 错 {$wrong.wrongCount} 次</span>
                        <a class="wrong-redo" href="index.php/exam/phone/exercise/paper?pointId={$wrong.pointId}&qid={$wrong.id}&redo=1">重做本题</a>
                    </div>
                </pe-card>
            {/foreach}
        {else}
            <pe-card thin class="empty-card"><div class="empty-tip">当前没有{if $status == 'mastered'}已掌握{else}待重做{/if}的错题。</div></pe-card>
        {/if}
    </div>

    <button class="load-more" type="button" id="wrongLoadMore">加载更多</button>
{/block}

<script type="module">
    {block name="appScript"}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();
        const list = document.getElementById('wrongList');
        const loadMore = document.getElementById('wrongLoadMore');
        if (!list || !loadMore) return;
        let page = 1;
        let loading = false;
        const total = Number(list.dataset.total) || 0;
        const limit = Number(list.dataset.limit) || 10;
        const basicId = Number(list.dataset.basicId) || 0;
        const status = list.dataset.status || 'pending';

        const updateLoadMore = function () {
            const loaded = list.querySelectorAll('.wrong-card').length;
            loadMore.classList.toggle('show', loaded < total);
            loadMore.disabled = false;
            loadMore.textContent = '加载更多';
        };

        const escapeHtml = function (text) {
            const div = document.createElement('div');
            div.textContent = text == null ? '' : String(text);
            return div.innerHTML;
        };

        const buildCard = function (item) {
            const card = document.createElement('pe-card');
            card.className = 'wrong-card';
            card.setAttribute('thin', '');
            card.dataset.id = item.id;
            let html = '<div class="wrong-card-top">' +
                '<div class="wrong-card-tags"><span class="wrong-tag ' + escapeHtml(item.tagClass) + '">' + escapeHtml(item.typeName) + '</span>' +
                '<span class="wrong-point">' + escapeHtml(item.pointName) + '</span></div>' +
                '<span class="wrong-status' + (item.mastered ? ' mastered' : '') + '">' + escapeHtml(item.statusText) + '</span></div>';
            if (item.hasParent) {
                html += '<div class="parent-text">' + item.parentHtml + '</div>';
            }
            html += '<div class="q-content">' + item.contentHtml + '</div>';
            if (item.isChoice) {
                html += '<div class="wrong-options">';
                item.options.forEach(function (option) {
                    html += '<div class="wrong-option' + (option.correct ? ' correct' : '') + '">' +
                        '<span class="letter">' + escapeHtml(option.letter) + '</span>' +
                        '<span class="text">' + escapeHtml(option.text) + '</span></div>';
                });
                html += '</div>';
            }
            html += '<div class="wrong-answer">' +
                '<div><span>你的答案</span><b class="user">' + (item.lastAnswerEmpty ? '未作答' : escapeHtml(item.lastAnswer)) + '</b></div>' +
                (item.showCorrectAnswer
                    ? '<div><span>正确答案</span><b>' + escapeHtml(item.answer) + '</b></div>'
                    : '<div class="wrong-answer-tip"><span>判定</span><b>' + escapeHtml(item.answerTip) + '</b></div>') +
                '</div>';
            if (item.hasExplain && item.answerMode !== 'mastery') {
                html += '<div class="wrong-explain"><b>解析</b>' + item.explainHtml + '</div>';
            }
            html += '<div class="wrong-card-foot"><span>作答 ' + item.attempts + ' 次 · 错 ' + item.wrongCount + ' 次</span>' +
                '<a class="wrong-redo" href="index.php/exam/phone/exercise/paper?basicId=' + basicId +
                '&pointId=' + item.pointId + '&qid=' + item.id + '&redo=1">重做本题</a></div>';
            card.innerHTML = html;
            return card;
        };

        updateLoadMore();
        loadMore.addEventListener('click', async function () {
            if (loading) return;
            loading = true;
            loadMore.disabled = true;
            loadMore.textContent = '加载中……';
            try {
                const result = await Phone.request('index.php/exam/phone/wrong/data', {
                    page: page + 1,
                    limit: limit,
                    status: status
                });
                const rows = result.data || [];
                rows.forEach(function (item) {
                    list.appendChild(buildCard(item));
                });
                page++;
                updateLoadMore();
            } catch (error) {
                Phone.fail(error);
                updateLoadMore();
            } finally {
                loading = false;
            }
        });
    });
    {/block}
</script>
