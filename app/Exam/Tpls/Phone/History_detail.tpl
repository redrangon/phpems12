{extends file="LayOut"}

{block name="appTitle"}阅卷解析 - {$record.exam|default:"考试记录"}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}
{block name="appContent"}
    {if $error}
        <div class="error-card">{$error}</div>
        <div class="action-row">
            <a class="primary" href="index.php/exam/phone/history">返回考试记录</a>
        </div>
    {else}
        <div class="paper-page review-page" id="reviewPage" data-total="{$paper.totalNumber}">
            <pe-card thin class="summary-card">
                <h1>{$record.exam}</h1>
                <div class="summary-meta">
                    <span>{$record.typeName}</span>
                    <span>{$record.startText}</span>
                    <span>用时 {$record.timeText}</span>
                    <span>答对 {$paper.rightNumber} / {$paper.totalNumber} 题</span>
                </div>
                <div class="summary-score">
                    <b>{$record.score}</b>
                    <span>/ {$record.totalScore} 分</span>
                    <span class="summary-status {if $record.statusClass == 'pass'}status-pass{elseif $record.statusClass == 'fail'}status-fail{else}status-pending{/if}">{$record.statusName}</span>
                </div>
                <div class="action-row review-summary-actions">
                    <a href="index.php/exam/phone/history">返回记录</a>
                    <a class="primary" href="index.php/exam/phone/history/result?ehId={$record.ehid}">成绩单</a>
                </div>
            </pe-card>

            {if $paper.questions}
                <div id="reviewCards">
                    {foreach $paper.questions as $q}
                        <pe-card thin class="review-card {$q.status}" data-index="{$q.index}"{if !$q.isFirst} hidden{/if}>
                            <div class="review-head">
                                <span class="review-no"><b>{$q.no}</b>{$q.typeName}</span>
                                <span class="review-score">{$q.statusName} · 得分 <b>{$q.score}</b> / {$q.fullScore}</span>
                            </div>
                            {if $q.hasMaterial}
                                <div class="material-box">
                                    <div class="material-box-label">材料</div>
                                    <div class="material-box-text">{$q.materialHtml|nofilter}</div>
                                </div>
                            {/if}
                            <div class="q-content">{$q.contentHtml|nofilter}</div>
                            {if $q.choice}
                                <div class="options">
                                    {foreach $q.options as $option}
                                        <div class="option {$option.state}">
                                            <span class="letter">{$option.letter}</span>
                                            <span class="text">{$option.text}</span>
                                            {if $option.mark}<span class="mark">{$option.mark}</span>{/if}
                                        </div>
                                    {/foreach}
                                </div>
                            {/if}
                            <div class="answer-line">
                                你的答案：
                                {if $q.userAnswer}
                                    <b class="{if $q.status == 'correct'}right{elseif $q.status == 'wrong'}wrong{/if}">{$q.userAnswer}</b>
                                {else}
                                    <b class="wrong">未作答</b>
                                {/if}
                                {if $q.correctAnswer}
                                    <span>　正确答案：<b class="right">{$q.correctAnswer}</b></span>
                                {/if}
                            </div>
                            {if $q.hasExplain}
                                <div class="explain-box">
                                    <b>解析</b>
                                    {$q.explainHtml|nofilter}
                                </div>
                            {/if}
                            {if $q.points}
                                <div class="points-line">知识点：{foreach $q.points as $point}{$point}{if !$q.isLast}、{/if}{/foreach}</div>
                            {/if}
                        </pe-card>
                    {/foreach}
                </div>

                <div class="answer-sheet" id="reviewSheet" aria-hidden="true">
                    <div class="sheet-head">
                        <h2>答题卡</h2>
                        <button class="sheet-close" type="button" id="reviewSheetClose">收起</button>
                    </div>
                    <div id="reviewDotGroups">
                        {foreach $paper.groups as $group}
                            <div class="dot-group">
                                <p class="dot-group-title">{$group.title}</p>
                                <div class="dot-grid">
                                    {foreach $group.dots as $dot}
                                        <button class="sheet-dot {$dot.status}{if $dot.index == 0} current{/if}" type="button" data-index="{$dot.index}">{$dot.no}</button>
                                    {/foreach}
                                </div>
                            </div>
                        {/foreach}
                    </div>
                </div>

                <footer class="paper-footer review-footer" id="reviewFooter">
                    <button class="foot-action" type="button" id="reviewPrev" aria-label="上一题" disabled>
                        <pe-icon name="arrow-left" size="22"></pe-icon>
                        <span>上一题</span>
                    </button>
                    <button class="foot-submit review-sheet-toggle" type="button" id="reviewSheetToggle" aria-label="打开题卡">
                        <span id="reviewCounter"> 1 / {$paper.totalNumber}</span>
                    </button>
                    <button class="foot-action" type="button" id="reviewNext" aria-label="下一题">
                        <pe-icon name="arrow-right" size="22"></pe-icon>
                        <span>下一题</span>
                    </button>
                </footer>
            {else}
                <pe-card thin class="empty-card"><div class="empty-tip">暂无阅卷明细。</div></pe-card>
            {/if}
        </div>
    {/if}
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();

        const page = document.getElementById('reviewPage');
        if (!page) return;

        const cards = Array.from(document.querySelectorAll('#reviewCards .review-card'));
        if (!cards.length) return;

        const prevBtn = document.getElementById('reviewPrev');
        const nextBtn = document.getElementById('reviewNext');
        const sheet = document.getElementById('reviewSheet');
        const sheetToggle = document.getElementById('reviewSheetToggle');
        const sheetClose = document.getElementById('reviewSheetClose');
        const counter = document.getElementById('reviewCounter');
        const dots = Array.from(document.querySelectorAll('#reviewDotGroups .sheet-dot'));
        const total = cards.length;
        let current = 0;
        let touchStartX = null;
        let touchStartY = null;

        const closeSheet = function () {
            if (!sheet) return;
            sheet.classList.remove('open');
            sheet.setAttribute('aria-hidden', 'true');
        };

        const openSheet = function () {
            if (!sheet) return;
            sheet.classList.add('open');
            sheet.setAttribute('aria-hidden', 'false');
        };

        const showCard = function (index, direction) {
            if (index < 0 || index >= total) return;
            current = index;

            cards.forEach(function (card, cardIndex) {
                card.hidden = cardIndex !== current;
            });
            dots.forEach(function (dot) {
                dot.classList.toggle('current', Number(dot.dataset.index) === current);
            });

            prevBtn.disabled = current === 0;
            nextBtn.disabled = current === total - 1;
            if (counter) counter.textContent = ' ' + (current + 1) + ' / ' + total;

            window.scrollTo(0, 0);

            if (direction) {
                const card = cards[current];
                card.classList.remove('slide-next', 'slide-prev');
                void card.offsetWidth;
                card.classList.add(direction === 'prev' ? 'slide-prev' : 'slide-next');
            }
        };

        prevBtn.addEventListener('click', function () {
            showCard(current - 1, 'prev');
        });
        nextBtn.addEventListener('click', function () {
            showCard(current + 1, 'next');
        });
        sheetToggle.addEventListener('click', function () {
            if (sheet.classList.contains('open')) closeSheet();
            else openSheet();
        });
        sheetClose.addEventListener('click', closeSheet);
        dots.forEach(function (dot) {
            dot.addEventListener('click', function () {
                showCard(Number(dot.dataset.index));
                closeSheet();
            });
        });

        cards.forEach(function (card) {
            card.addEventListener('touchstart', function (event) {
                if (event.touches.length !== 1) return;
                touchStartX = event.touches[0].clientX;
                touchStartY = event.touches[0].clientY;
            }, {passive: true});
            card.addEventListener('touchend', function (event) {
                if (touchStartX === null || !event.changedTouches.length) return;
                const touch = event.changedTouches[0];
                const offsetX = touch.clientX - touchStartX;
                const offsetY = touch.clientY - touchStartY;
                touchStartX = null;
                touchStartY = null;
                if (Math.abs(offsetX) < 60 || Math.abs(offsetX) <= Math.abs(offsetY)) return;
                if (offsetX < 0) showCard(current + 1, 'next');
                else showCard(current - 1, 'prev');
            }, {passive: true});
        });

        showCard(0);
    });
{/block}
</script>
