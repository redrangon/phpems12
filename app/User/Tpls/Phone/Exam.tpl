{extends file="LayOut"}

{block name="appTitle"}我的考场{/block}

{block name="appContent"}
    <pe-card>
        <span slot="header" class="card-heading">已开通的考场<small id="examTotal"></small></span>
        <div id="examLoading" class="skeleton">正在加载考场…</div>
        <pe-dynamic id="examList" hidden></pe-dynamic>
        <div id="examEmpty" class="empty" hidden>暂无已开通考场，去考试中心看看吧。</div>
        <div id="examMoreWrap" class="more-wrap" hidden>
            <button class="btn-primary" id="examMore" type="button">加载更多</button>
        </div>
    </pe-card>
    <div class="page-actions">
        <a href="index.php/exam/phone" class="btn-secondary">去考试中心</a>
    </div>
{/block}

<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();

        const loading = document.getElementById('examLoading');
        const list = document.getElementById('examList');
        const empty = document.getElementById('examEmpty');
        const moreWrap = document.getElementById('examMoreWrap');
        const moreButton = document.getElementById('examMore');
        const totalLabel = document.getElementById('examTotal');
        let page = 1;
        let total = 0;
        let rows = [];
        let busy = false;
        let entering = false;

        // 考场详情页只读 basicId 渲染，进入练习/考试时再由详情页统一建立考试会话
        const enterExam = function (basicId) {
            if (!basicId || entering) return;
            entering = true;
            window.location.href = 'index.php/exam/phone/basic?basicId=' + encodeURIComponent(basicId);
        };

        const renderExam = function (item) {
            const title = Phone.text(item.basic, '未命名考场');
            const hasDesc = item.basicdescribe && item.basicdescribe !== item.basic;
            return html`
                <div class="feature-card user-feature-card" role="button" tabindex="0"
                     aria-label="${'进入考场 ' + title}"
                     @click=${() => enterExam(item.basicid)}
                     @keydown=${(event) => {
                         if (event.key === 'Enter' || event.key === ' ') {
                             event.preventDefault();
                             enterExam(item.basicid);
                         }
                     }}>
                    <div class="feature-media">
                        <div class="phone-media-empty"><pe-icon name="edit" size="48"></pe-icon></div>
                        ${item.basicthumb
                            ? html`<img src="${item.basicthumb}" alt="${title}" loading="lazy"
                                       @error=${(event) => event.currentTarget.remove()} />`
                            : nothing}
                    </div>
                    <div class="feature-body">
                        <h3>${title}</h3>
                        ${hasDesc ? html`<div class="feature-meta">${item.basicdescribe}</div>` : nothing}
                        <div class="feature-extra">
                            <span class="feature-expire">
                                ${item.emendtime
                                    ? html`<pe-icon name="time" size="14"></pe-icon>有效期至 ${item.emendtime}`
                                    : nothing}
                            </span>
                            <span class="feature-action">进入考场<pe-icon name="arrow-right" size="14"></pe-icon></span>
                        </div>
                    </div>
                </div>
            `;
        };

        list.rend = function (items) {
            if (!items || !items.length) return nothing;
            return html`<div class="user-feature-list">${items.map(renderExam)}</div>`;
        };

        const load = async function () {
            if (busy) return;
            busy = true;
            moreButton.disabled = true;
            try {
                const result = await request.post('index.php/user/app/exam/data', {page: page, limit: 9});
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
                    empty.textContent = '考场加载失败，请刷新重试。';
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
