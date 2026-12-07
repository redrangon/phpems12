{extends file="LayOut"}

{block name="appTitle"}我的考场{/block}

{block name="appContent"}
    <div class="user-page">
        <pe-card title="我的考场">
            <div id="examLoading" class="user-skeleton">正在加载考场…</div>
            <pe-dynamic id="examList" class="plan-grid"></pe-dynamic>
            <div class="user-pager">
                <pe-pagination id="examPager" show-total></pe-pagination>
            </div>
        </pe-card>
    </div>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(async function () {
        layOutInit();
        const listEl = document.getElementById('examList');
        const loadingEl = document.getElementById('examLoading');
        const pager = document.getElementById('examPager');
        let page = 1;
        let limit = 9;

        listEl.rend = (rows) => {
            if (!rows || !rows.length) {
                return html`<div class="user-empty">当前没有已开通的考场，去模拟考场看看吧。</div>`;
            }
            return html`
                ${rows.map((item) => html`
                    <div class="plan-card" data-basicid="${item.basicid}">
                        <div class="plan-thumb">
                            <pe-icon name="edit" size="28" color="#9ca3af"></pe-icon>
                            ${item.basicthumb
                                ? html`<img src="${item.basicthumb}" alt="${item.basic}" loading="lazy" @error=${(event) => event.target.remove()} />`
                                : ''}
                        </div>
                        <div class="plan-content">
                            <h4 class="plan-title">${item.basic}</h4>
                            <div class="plan-status">
                                <pe-icon name="time" size="14" color="#0f766e"></pe-icon>
                                <span>有效期至 ${item.emendtime}</span>
                            </div>
                        </div>
                    </div>
                `)}
            `;
        };

        const load = async (nextPage, nextLimit) => {
            page = nextPage || page;
            limit = nextLimit || limit;
            const res = await request.post('index.php/user/app/exam/data', {page, limit});
            page = Number(res.page) || 1;
            limit = Number(res.limit) || limit;
            pager.current = page;
            pager.pageSize = limit;
            pager.total = Number(res.total) || 0;
            pager.hidden = pager.total <= limit;
            listEl.data = res.data || [];
            loadingEl.hidden = true;
        };

        try {
            await load(1, limit);
        } catch (e) {
            loadingEl.hidden = true;
            listEl.data = [];
        }

        pager.addEventListener('pe-change', async (event) => {
            try {
                await load(event.detail.current, event.detail.pageSize);
            } catch (e) {
            }
        });

        listEl.addEventListener('click', function (event) {
            const card = event.target.closest('.plan-card');
            if (!card) return;
            const basicId = Number(card.dataset.basicid) || 0;
            if (!basicId) return;
            // 考场详情页只读 basicId 渲染，进入练习/考试时再由详情页建立考试会话
            window.location.href = 'index.php/exam/app/basic?basicId=' + encodeURIComponent(basicId);
        });
    });
{/block}
</script>
