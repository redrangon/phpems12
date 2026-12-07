{extends file="LayOut"}

{block name="appTitle"}我的课程{/block}

{block name="appContent"}
    <pe-card>
        <span slot="header" class="card-heading">已开通的课程<small id="courseTotal"></small></span>
        <div id="courseLoading" class="skeleton">正在加载课程…</div>
        <pe-dynamic id="courseList" hidden></pe-dynamic>
        <div id="courseEmpty" class="empty" hidden>暂无已开通课程，去课程中心看看吧。</div>
        <div id="courseMoreWrap" class="more-wrap" hidden>
            <button class="btn-primary" id="courseMore" type="button">加载更多</button>
        </div>
    </pe-card>
    <div class="page-actions">
        <a href="index.php/course/phone" class="btn-secondary">去课程中心</a>
    </div>
{/block}

<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();

        const loading = document.getElementById('courseLoading');
        const list = document.getElementById('courseList');
        const empty = document.getElementById('courseEmpty');
        const moreWrap = document.getElementById('courseMoreWrap');
        const moreButton = document.getElementById('courseMore');
        const totalLabel = document.getElementById('courseTotal');
        let page = 1;
        let total = 0;
        let rows = [];
        let busy = false;
        let entering = false;

        const enterCourse = async function (csId) {
            if (!csId || entering) return;
            entering = true;
            Phone.loading.show('正在进入课程...');
            try {
                await request.post('index.php/user/app/course/session', {csId: csId});
                window.location.href = 'index.php/course/phone/course';
            } catch (error) {
                Phone.fail(error);
            } finally {
                entering = false;
                Phone.loading.hide();
            }
        };

        const renderCourse = function (item) {
            const title = Phone.text(item.cstitle, '未命名课程');
            const hasDesc = item.csdescribe && item.csdescribe !== item.cstitle;
            return html`
                <div class="feature-card user-feature-card" role="button" tabindex="0"
                     aria-label="${'进入课程 ' + title}"
                     @click=${() => enterCourse(item.csid)}
                     @keydown=${(event) => {
                         if (event.key === 'Enter' || event.key === ' ') {
                             event.preventDefault();
                             enterCourse(item.csid);
                         }
                     }}>
                    <div class="feature-media">
                        <div class="phone-media-empty"><pe-icon name="video" size="48"></pe-icon></div>
                        ${item.csthumb
                            ? html`<img src="${item.csthumb}" alt="${title}" loading="lazy"
                                       @error=${(event) => event.currentTarget.remove()} />`
                            : nothing}
                    </div>
                    <div class="feature-body">
                        <h3>${title}</h3>
                        ${hasDesc ? html`<div class="feature-meta">${item.csdescribe}</div>` : nothing}
                        <div class="feature-extra">
                            <span class="feature-expire">
                                ${item.cmendtime
                                    ? html`<pe-icon name="time" size="14"></pe-icon>有效期至 ${item.cmendtime}`
                                    : nothing}
                            </span>
                            <span class="feature-action">继续学习<pe-icon name="arrow-right" size="14"></pe-icon></span>
                        </div>
                    </div>
                </div>
            `;
        };

        list.rend = function (items) {
            if (!items || !items.length) return nothing;
            return html`<div class="user-feature-list">${items.map(renderCourse)}</div>`;
        };

        const load = async function () {
            if (busy) return;
            busy = true;
            moreButton.disabled = true;
            try {
                const result = await request.post('index.php/user/app/course/data', {page: page, limit: 9});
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
                    empty.textContent = '课程加载失败，请刷新重试。';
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
