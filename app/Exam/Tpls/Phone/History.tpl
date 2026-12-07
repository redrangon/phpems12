{extends file="LayOut"}

{block name="appTitle"}考试记录 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}
    <pe-card title="考试记录" class="summary-card">
        <div class="stat-row">
            <div class="stat-item">
                <div class="stat-value">{$summary.count}</div>
                <div class="stat-label">考试场次</div>
            </div>
            <div class="stat-item">
                <div class="stat-value">{$summary.pass}</div>
                <div class="stat-label">通过次数</div>
            </div>
            <div class="stat-item">
                <div class="stat-value">{$summary.max}</div>
                <div class="stat-label">最高分</div>
            </div>
            <div class="stat-item">
                <div class="stat-value">{$summary.rateText}</div>
                <div class="stat-label">平均正确率</div>
            </div>
        </div>
    </pe-card>
    {if !$formal}
        <pe-phone-tabs class="history-tabs" type="capsule" link-mode active-key="{$examType}">
            {foreach $types as $type}
                <pe-phone-tab-pane key="{$type.type}" label="{$type.label}" href="index.php/exam/phone/history?examType={$type.type}"></pe-phone-tab-pane>
            {/foreach}
        </pe-phone-tabs>
    {/if}
    <div class="record-list" id="recordList"
         data-page="1"
         data-limit="{$limit}"
         data-total="{$total}"
         data-exam-type="{$examType}"
         data-basic-id="{$basic.basicid}">
        {if $records}
            {foreach $records as $record}
                <pe-card thin class="record-card">
                    <div class="record-head">
                        <div class="record-title">
                            <h2>{$record.exam}</h2>
                            <span class="record-tag {if $record.typeClass == 'formal'}formal{/if}">{$record.typeName}</span>
                        </div>
                        <div class="record-score">
                            <b>{$record.score}</b>
                            <span>满分：{$record.totalScore}</span>
                        </div>
                    </div>
                    <div class="record-meta">
                        <span>考试时间：{$record.startText}</span>
                        <span>答题时长：{$record.timeText}</span>
                        <span>正确率：{if $record.totalNumber > 0}{$record.rateText}（{$record.rightNumber}/{$record.totalNumber} 题）{else}—{/if}</span>
                        <span>状态：{$record.statusName}</span>
                    </div>
                    <div class="record-actions">
                        <a class="primary" href="index.php/exam/phone/history/result?ehId={$record.ehid}">成绩单</a>
                        {if $record.analysisable}
                            <a href="index.php/exam/phone/history/detail?ehId={$record.ehid}">解析</a>
                        {/if}
                        {if $record.retakeable}
                            <button type="button" data-retake="{$record.ehid}">重做</button>
                        {/if}
                        {if $record.wrongable}
                            <button type="button" disabled title="即将开放">错题</button>
                        {/if}
                        {if $record.deletable}
                            <button class="danger" type="button" data-delete="{$record.ehid}">删除</button>
                        {/if}
                    </div>
                </pe-card>
            {/foreach}
        {else}
            <pe-card thin class="empty-card"><div class="empty-tip">本考场暂无考试记录{if $formal}，完成正式考试后可在这里查看成绩{else}，先去练习中心练一练吧{/if}。</div></pe-card>
        {/if}
    </div>

    <button class="load-more" type="button" id="loadMore">加载更多</button>
{/block}


<script type="module">
    {block name="appScript"}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();const list = document.getElementById('recordList');
        const loadMore = document.getElementById('loadMore');
        if (!list || !loadMore) return;
        let page = 1;
        let loading = false;
        const limit = Number(list.dataset.limit) || 10;
        let total = Number(list.dataset.total) || 0;
        const examType = Number(list.dataset.examType) || 0;
        const basicId = Number(list.dataset.basicId) || 0;

        const updateLoadMore = function () {
            const loaded = list.querySelectorAll('.record-card').length;
            loadMore.classList.toggle('show', loaded < total);
            loadMore.disabled = false;
            loadMore.textContent = '加载更多';
        };

        const buildCard = function (record) {
            const card = document.createElement('pe-card');
            card.className = 'record-card';
            card.setAttribute('thin', '');
            const rate = record.totalNumber > 0
                ? record.rateText + '（' + record.rightNumber + '/' + record.totalNumber + ' 题）'
                : '—';
            card.innerHTML =
                '<div class="record-head">' +
                    '<div class="record-title"><h2></h2><span class="record-tag ' + (record.typeClass === 'formal' ? 'formal' : '') + '"></span></div>' +
                    '<div class="record-score"><b>' + escapeHtml(record.score) + '</b><span>/ ' + escapeHtml(record.totalScore) + '</span></div>' +
                '</div>' +
                '<div class="record-meta">' +
                    '<span>考试时间：' + escapeHtml(record.startText) + '</span>' +
                    '<span>答题时长：' + escapeHtml(record.timeText) + '</span>' +
                    '<span>正确率：' + escapeHtml(rate) + '</span>' +
                    '<span>状态：' + escapeHtml(record.statusName) + '</span>' +
                '</div>' +
                '<div class="record-actions">' +
                    '<a class="primary" href="index.php/exam/phone/history/result?ehId=' + encodeURIComponent(record.ehid) + '">成绩单</a>' +
                    (record.analysisable ? '<a href="index.php/exam/phone/history/detail?ehId=' + encodeURIComponent(record.ehid) + '">查看解析</a>' : '') +
                    (record.retakeable ? '<button type="button" data-retake="' + record.ehid + '">重做</button>' : '') +
                    (record.wrongable ? '<button type="button" disabled title="即将开放">错题</button>' : '') +
                    (record.deletable ? '<button class="danger" type="button" data-delete="' + record.ehid + '">删除记录</button>' : '') +
                '</div>';
            card.querySelector('h2').textContent = record.exam || '';
            card.querySelector('.record-tag').textContent = record.typeName || '';
            return card;
        };

        const escapeHtml = function (text) {
            const div = document.createElement('div');
            div.textContent = text == null ? '' : String(text);
            return div.innerHTML;
        };

        loadMore.addEventListener('click', async function () {
            if (loading) return;
            loading = true;
            loadMore.disabled = true;
            loadMore.textContent = '加载中…';
            try {
                page++;
                const result = await Phone.request('index.php/exam/phone/history/data', {
                    page: page,
                    limit: limit,
                    examType: examType
                });
                const rows = (result && result.data) ? result.data : (result || []);
                rows.forEach(function (record) {
                    list.appendChild(buildCard(record));
                });
                updateLoadMore();
            } catch (error) {
                page--;
                Phone.fail(error);
                updateLoadMore();
            } finally {
                loading = false;
            }
        });

        document.addEventListener('click', async function (event) {
            const retakeButton = event.target.closest('[data-retake]');
            if (retakeButton) {
                if (!basicId) return;
                retakeButton.disabled = true;
                try {
                    const data = await Phone.request('index.php/exam/app/session/retest', {ehId: retakeButton.dataset.retake??0});
                    window.location.href = 'index.php/exam/phone/paper?sessionId='+data.sessionid;
                } catch (error) {
                    Phone.fail(error);
                    retakeButton.disabled = false;
                }
                return;
            }

            const button = event.target.closest('[data-delete]');
            if (!button) return;
            const ehId = button.dataset.delete;
            const confirmed = await Phone.confirm('确定删除这条考试记录吗？删除后不可恢复。', {
                title: '删除记录',
                confirmText: '删除',
                cancelText: '取消'
            });
            if (!confirmed) return;
            button.disabled = true;
            try {
                await Phone.request('index.php/exam/phone/history/delete', {ehId: ehId});
                const card = button.closest('.record-card');
                if (card) card.remove();
                total = Math.max(0, total - 1);
                updateLoadMore();
                Phone.toast('已删除');
            } catch (error) {
                Phone.fail(error);
                button.disabled = false;
            }
        });

        updateLoadMore();
    });
    {/block}
</script>

