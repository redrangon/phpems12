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
    <pe-modal id="certModal" title="证书预览" width="860px">
        <div class="cert-view">
            <div id="certViewLoading" class="cert-view-loading">正在生成证书…</div>
            <img id="certViewImg" alt="证书图片" hidden />
        </div>
        <pe-alert id="certViewMeta" class="cert-view-meta"></pe-alert>
        <div slot="footer" style="display:flex;gap:8px;justify-content:flex-end;">
            <pe-button id="certDownloadBtn" type="primary">下载证书</pe-button>
            <pe-button id="certViewCloseBtn">关闭</pe-button>
        </div>
    </pe-modal>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(async function () {
        layOutInit();
        const listEl = document.getElementById('certList');
        const loadingEl = document.getElementById('certLoading');
        const pager = document.getElementById('certPager');
        const certModal = document.getElementById('certModal');
        const certViewImg = document.getElementById('certViewImg');
        const certViewLoading = document.getElementById('certViewLoading');
        const certViewMeta = document.getElementById('certViewMeta');
        const certDownloadBtn = document.getElementById('certDownloadBtn');
        const certViewCloseBtn = document.getElementById('certViewCloseBtn');
        let currentCert = null;
        let page = 1;
        let limit = 9;

        const certImageUrl = (cemId, download = false) =>
            `index.php/cert/app/cert/image?cemId=${encodeURIComponent(cemId)}${download ? '&download=1' : ''}`;

        const openCertView = (item) => {
            if (!item?.cemid) {
                Pe.utils.error('该证书暂不支持查看');
                return;
            }
            currentCert = item;
            certViewMeta.textContent = [
                item.cetitle || '证书',
                '编号：' + (item.cemsn || '—'),
                '有效期至：' + (item.cemexpirytime || '—'),
            ].join(' · ');
            certViewImg.hidden = true;
            certViewLoading.hidden = false;
            certViewLoading.textContent = '正在生成证书…';
            certViewImg.onload = () => {
                certViewLoading.hidden = true;
                certViewImg.hidden = false;
            };
            certViewImg.onerror = () => {
                certViewImg.hidden = true;
                certViewLoading.hidden = false;
                certViewLoading.textContent = '证书图片生成失败，请稍后重试';
            };
            certViewImg.src = certImageUrl(item.cemid);
            certModal.open = true;
        };

        const closeCertView = () => {
            certModal.close();
            certViewImg.removeAttribute('src');
            currentCert = null;
        };

        listEl.rend = (rows) => {
            if (!rows || !rows.length) {
                return html`<div class="user-empty">还没有可展示的证书，完成课程或考试后证书会出现在这里。</div>`;
            }
            return html`
                ${rows.map((item) => html`
                    <div class="cert-card${item.cemid ? ' cert-card-clickable' : ''}"
                         @click=${() => item.cemid && openCertView(item)}>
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
                            ${item.cemid ? html`<p class="cert-meta cert-view-hint">点击查看证书</p>` : ''}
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

        certViewCloseBtn.addEventListener('click', closeCertView);
        certModal.addEventListener('pe-close', () => {
            certViewImg.removeAttribute('src');
            currentCert = null;
        });
        certDownloadBtn.addEventListener('click', () => {
            if (!currentCert?.cemid) return;
            const link = document.createElement('a');
            link.href = certImageUrl(currentCert.cemid, true);
            link.rel = 'noopener';
            document.body.appendChild(link);
            link.click();
            link.remove();
        });
    });
{/block}
</script>