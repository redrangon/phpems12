{extends file="LayOut"}

{block name="appTitle"}习题收藏 - {$basic.basic}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}
    <pe-card thin class="fav-head">
        <h1>我的习题收藏</h1>
        <p>共收藏 <span id="favTotal">{$total}</span> 道试题，点击“取消收藏”可移出。</p>
    </pe-card>

    <div class="fav-list" id="favList" data-page="1" data-limit="{$limit}" data-total="{$total}">
        {if $favors}
            {foreach $favors as $favor}
                <pe-card thin class="fav-card" data-id="{$favor.id}">
                    <div class="fav-top">
                        <div class="fav-tags">
                            <span class="fav-tag">{$favor.typeName}</span>
                            <span class="fav-tag level">{$favor.levelName}</span>
                        </div>
                        <span class="fav-time">{$favor.timeText}</span>
                    </div>
                    {if $favor.hasParent}
                        <div class="parent-text">{$favor.parentHtml|nofilter}</div>
                    {/if}
                    <div class="q-content">{$favor.contentHtml|nofilter}</div>
                    {if $favor.isChoice}
                        <div class="fav-options">
                            {foreach $favor.options as $option}
                                <div class="fav-option{if $option.correct} correct{/if}">
                                    <span class="letter">{$option.letter}</span>
                                    <span class="text">{$option.text}</span>
                                </div>
                            {/foreach}
                        </div>
                    {/if}
                    {if $favor.answer}
                        <div class="fav-answer">正确答案：<b>{$favor.answer}</b></div>
                    {/if}
                    {if $favor.hasExplain}
                        <div class="fav-explain">
                            <b>解析</b>
                            {$favor.explainHtml|nofilter}
                        </div>
                    {/if}
                    <div class="fav-actions">
                        <button type="button" data-unfavor="{$favor.id}">取消收藏</button>
                    </div>
                </pe-card>
            {/foreach}
        {else}
            <pe-card thin class="empty-card"><div class="empty-tip">还没有收藏试题。练习时点击“收藏”即可加入这里。</div></pe-card>
        {/if}
    </div>

    <button class="load-more" type="button" id="loadMore">加载更多</button>
{/block}


<script type="module">
    {block name="appScript"}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();const list = document.getElementById('favList');
        const loadMore = document.getElementById('loadMore');
        if (!list || !loadMore) return;
        let page = 1;
        let loading = false;
        let total = Number(list.dataset.total) || 0;
        const limit = Number(list.dataset.limit) || 10;

        const updateLoadMore = function () {
            const loaded = list.querySelectorAll('.fav-card').length;
            loadMore.classList.toggle('show', loaded < total);
            loadMore.disabled = false;
            loadMore.textContent = '加载更多';
        };

        const escapeHtml = function (text) {
            const div = document.createElement('div');
            div.textContent = text == null ? '' : String(text);
            return div.innerHTML;
        };

        const buildCard = function (favor) {
            const card = document.createElement('pe-card');
            card.className = 'fav-card';
            card.setAttribute('thin', '');
            card.dataset.id = favor.id;
            let options = '';
            if (favor.isChoice && favor.options && favor.options.length) {
                options = '<div class="fav-options">' + favor.options.map(function (option) {
                    return '<div class="fav-option ' + (option.correct ? 'correct' : '') + '">' +
                        '<span class="letter">' + escapeHtml(option.letter) + '</span>' +
                        '<span class="text">' + escapeHtml(option.text) + '</span></div>';
                }).join('') + '</div>';
            }
            card.innerHTML =
                '<div class="fav-top">' +
                    '<div class="fav-tags"><span class="fav-tag"></span><span class="fav-tag level"></span></div>' +
                    '<span class="fav-time">' + escapeHtml(favor.timeText) + '</span>' +
                '</div>' +
                (favor.hasParent ? '<div class="parent-text">' + favor.parentHtml + '</div>' : '') +
                '<div class="q-content">' + favor.contentHtml + '</div>' + options +
                (favor.answer ? '<div class="fav-answer">正确答案：<b>' + escapeHtml(favor.answer) + '</b></div>' : '') +
                (favor.hasExplain ? '<div class="fav-explain"><b>解析</b>' + favor.explainHtml + '</div>' : '') +
                '<div class="fav-actions"><button type="button" data-unfavor="' + favor.id + '">取消收藏</button></div>';
            card.querySelector('.fav-tag').textContent = favor.typeName || '';
            card.querySelector('.fav-tag.level').textContent = favor.levelName || '';
            return card;
        };

        loadMore.addEventListener('click', async function () {
            if (loading) return;
            loading = true;
            loadMore.disabled = true;
            loadMore.textContent = '加载中…';
            try {
                page++;
                const result = await Phone.request('index.php/exam/phone/favor/data', {page: page, limit: limit});
                const rows = (result && result.data) ? result.data : (result || []);
                rows.forEach(function (favor) { list.appendChild(buildCard(favor)); });
                if (result && result.total) total = Number(result.total);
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
            const button = event.target.closest('[data-unfavor]');
            if (!button) return;
            const questionId = button.dataset.unfavor;
            const confirmed = await Phone.confirm('确定取消收藏这道试题吗？', {
                title: '取消收藏',
                confirmText: '取消收藏',
                cancelText: '再想想'
            });
            if (!confirmed) return;
            button.disabled = true;
            try {
                await Phone.request('index.php/exam/phone/favor/unfavor', {questionId: questionId});
                const card = button.closest('.fav-card');
                if (card) card.remove();
                total = Math.max(0, total - 1);
                const totalEl = document.getElementById('favTotal');
                if (totalEl) totalEl.textContent = String(total);
                updateLoadMore();
                Phone.toast('已取消收藏');
            } catch (error) {
                Phone.fail(error);
                button.disabled = false;
            }
        });

        updateLoadMore();
    });
    {/block}
</script>

