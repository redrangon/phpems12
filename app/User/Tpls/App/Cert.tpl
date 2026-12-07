{extends file="LayOut"}

{block name="appTitle"}我的证书{/block}

{block name="appContent"}
    <div class="user-page">
        <pe-card title="我的证书">
            <div id="certLoading" class="user-skeleton">正在加载证书…</div>
            <pe-dynamic id="certList" class="cert-grid"></pe-dynamic>
            <div class="user-pager">
                <pe-pagination id="certPager" show-total></pe-pagination>
            </div>
        </pe-card>
    </div>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(async function () {
        layOutInit();
        const listEl = document.getElementById('certList');
        const loadingEl = document.getElementById('certLoading');
        const pager = document.getElementById('certPager');
        let page = 1;
        let limit = 9;

        listEl.rend = (rows) => {
            if (!rows || !rows.length) {
                return html`<div class="user-empty">还没有可展示的证书，完成课程或考试后证书会出现在这里。</div>`;
            }
            return html`
                ${rows.map((item) => html`
                    <div class="cert-card">
                        <div class="cert-thumb">
                            <pe-icon name="star" size="34" color="#d97706"></pe-icon>
                            ${item.cethumb
                                ? html`<img src="${item.cethumb}" alt="${item.cetitle}" loading="lazy" @error=${(event) => event.target.remove()} />`
                                : ''}
                        </div>
                        <div class="cert-body">
                            <h4 class="cert-title">${item.cetitle}</h4>
                            <p class="cert-meta">证书编号：${item.cemsn || '—'}</p>
                            <p class="cert-meta">有效期至：${item.cemexpirytime || '—'}</p>
                        </div>
                    </div>
                `)}
            `;
        };

        const load = async (nextPage, nextLimit) => {
            page = nextPage || page;
            limit = nextLimit || limit;
            const res = await request.post('index.php/user/app/index/certdata', {page, limit});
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
    });
{/block}
</script>