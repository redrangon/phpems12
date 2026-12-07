{extends file="LayOut"}

{block name="appTitle"}我的课程{/block}

{block name="appContent"}
    <div class="user-page">
        <pe-card title="我的课程">
            <div id="courseLoading" class="user-skeleton">正在加载课程…</div>
            <pe-dynamic id="courseList" class="plan-grid"></pe-dynamic>
            <div class="user-pager">
                <pe-pagination id="coursePager" show-total></pe-pagination>
            </div>
        </pe-card>
    </div>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(async function () {
        layOutInit();
        const listEl = document.getElementById('courseList');
        const loadingEl = document.getElementById('courseLoading');
        const pager = document.getElementById('coursePager');
        let page = 1;
        let limit = 9;

        listEl.rend = (rows) => {
            if (!rows || !rows.length) {
                return html`<div class="user-empty">当前没有已开通的课程，去课程中心看看吧。</div>`;
            }
            return html`
                ${rows.map((item) => html`
                    <div class="plan-card" data-csid="${item.csid}">
                        <div class="plan-thumb">
                            <pe-icon name="grid" size="28" color="#9ca3af"></pe-icon>
                            ${item.csthumb
                                ? html`<img src="${item.csthumb}" alt="${item.cstitle}" loading="lazy" @error=${(event) => event.target.remove()} />`
                                : ''}
                        </div>
                        <div class="plan-content">
                            <h4 class="plan-title">${item.cstitle}</h4>
                            <div class="plan-status">
                                <pe-icon name="time" size="14" color="#0f766e"></pe-icon>
                                <span>有效期至 ${item.cmendtime}</span>
                            </div>
                        </div>
                    </div>
                `)}
            `;
        };

        const load = async (nextPage, nextLimit) => {
            page = nextPage || page;
            limit = nextLimit || limit;
            const res = await request.post('index.php/user/app/course/data', {page, limit});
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

        listEl.addEventListener('click', async (event) => {
            const card = event.target.closest('.plan-card');
            if (!card) return;
            const csId = Number(card.dataset.csid) || 0;
            if (!csId) return;
            try {
                await Pe.utils.withMessage(async () => {
                    await request.post('index.php/user/app/course/session', {csId});
                    window.location.href = 'index.php/course/app/course';
                });
            } catch (e) {
            }
        });
    });
{/block}
</script>