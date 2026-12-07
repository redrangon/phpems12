{extends file="LayOut"}

{block name="appTitle"}我的证书{/block}

{block name="appContent"}
    <pe-card>
        <span slot="header" class="card-heading">我的证书<small id="certTotal"></small></span>
        <div id="certLoading" class="skeleton">正在加载证书…</div>
        <pe-dynamic id="certList" hidden></pe-dynamic>
        <div id="certEmpty" class="empty" hidden>还没有可展示的证书，完成课程或考试后证书会出现在这里。</div>
        <div id="certMoreWrap" class="more-wrap" hidden>
            <button class="btn-primary" id="certMore" type="button">加载更多</button>
        </div>
    </pe-card>
{/block}

<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();

        const loading = document.getElementById('certLoading');
        const list = document.getElementById('certList');
        const empty = document.getElementById('certEmpty');
        const moreWrap = document.getElementById('certMoreWrap');
        const moreButton = document.getElementById('certMore');
        const totalLabel = document.getElementById('certTotal');
        let page = 1;
        let total = 0;
        let rows = [];
        let busy = false;

        const renderCert = function (item) {
            const title = Phone.text(item.cetitle, '未命名证书');
            const serial = Phone.text(item.cemsn, '—');
            const expire = Phone.text(item.cemexpirytime, '—');
            return html`
                <div class="feature-card user-feature-card cert-feature-card">
                    <div class="feature-media">
                        <div class="phone-media-empty"><pe-icon name="star" size="48"></pe-icon></div>
                        ${item.cethumb
                            ? html`<img src="${item.cethumb}" alt="${title}" loading="lazy"
                                       @error=${(event) => event.currentTarget.remove()} />`
                            : nothing}
                    </div>
                    <div class="feature-body">
                        <h3>${title}</h3>
                        <div class="feature-meta">证书编号：${serial}</div>
                        <div class="feature-extra">
                            <span class="feature-expire"><pe-icon name="time" size="14"></pe-icon>有效期至 ${expire}</span>
                        </div>
                    </div>
                </div>
            `;
        };

        list.rend = function (items) {
            if (!items || !items.length) return nothing;
            return html`<div class="user-feature-list">${items.map(renderCert)}</div>`;
        };

        const load = async function () {
            if (busy) return;
            busy = true;
            moreButton.disabled = true;
            try {
                const result = await request.post('index.php/user/app/index/certdata', {page: page, limit: 9});
                const pageRows = result.data || [];
                total = Number(result.total || 0);
                rows = rows.concat(pageRows);
                list.data = rows.slice();
                loading.hidden = true;
                list.hidden = rows.length === 0;
                empty.hidden = rows.length !== 0;
                totalLabel.textContent = total > 0 ? '（' + total + '）' : '';
                if (rows.length < total) {
                    moreWrap.hidden = false;
                    page += 1;
                } else {
                    moreWrap.hidden = true;
                }
            } catch (error) {
                loading.hidden = true;
                if (rows.length === 0) {
                    empty.hidden = false;
                    empty.textContent = '证书加载失败，请刷新重试。';
                }
                Phone.fail(error);
            } finally {
                busy = false;
                moreButton.disabled = false;
            }
        };

        moreButton.addEventListener('click', load);
        load();
    });
{/block}
</script>
