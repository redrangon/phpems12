{extends file="LayOut"}

{block name="appTitle"}个人中心{/block}

{block name="appContent"}
    <div class="user-page">
        <pe-card title="个人信息">
            <div id="profileLoading" class="user-skeleton">正在加载个人资料…</div>
            <pe-dynamic id="profileBox"></pe-dynamic>
        </pe-card>

        <pe-card title="我的积分">
            <div class="points-card">
                <div class="points-info">
                    <span class="points-value" id="userCoin">0</span>
                    <span class="points-unit">积分</span>
                    <span class="points-hint">1 元 = 10 积分</span>
                </div>
                <pe-button type="primary" size="lg" id="rechargeBtn">积分充值</pe-button>
            </div>
        </pe-card>

        <pe-card title="上次学习">
            <div id="lastStudyLoading" class="user-skeleton">正在加载上次学习记录…</div>
            <pe-dynamic id="lastStudy" class="plan-grid"></pe-dynamic>
        </pe-card>
    </div>

    <pe-modal id="rechargeModal" title="积分充值" width="720px">
        <div class="recharge-body">
            <p class="recharge-tip">选择充值金额，1 元 = 10 积分</p>
            <div class="recharge-grid" id="rechargeGrid">
                <button type="button" class="recharge-option active" data-amount="10">
                    <span class="recharge-number">10</span>
                    <span class="recharge-unit">积分</span>
                </button>
                <button type="button" class="recharge-option" data-amount="50">
                    <span class="recharge-number">50</span>
                    <span class="recharge-unit">积分</span>
                </button>
                <button type="button" class="recharge-option" data-amount="100">
                    <span class="recharge-number">100</span>
                    <span class="recharge-unit">积分</span>
                </button>
                <button type="button" class="recharge-option" data-amount="200">
                    <span class="recharge-number">200</span>
                    <span class="recharge-unit">积分</span>
                </button>
                <button type="button" class="recharge-option" data-amount="500">
                    <span class="recharge-number">500</span>
                    <span class="recharge-unit">积分</span>
                </button>
                <button type="button" class="recharge-option" data-amount="1000">
                    <span class="recharge-number">1000</span>
                    <span class="recharge-unit">积分</span>
                </button>
            </div>
            <p class="recharge-selected">已选 <strong id="selectedAmount">10</strong> 积分，应付 <strong id="selectedPrice">1.00</strong> 元</p>
        </div>
        <div slot="footer" class="modal-footer">
            <pe-button id="cancelRecharge">取消</pe-button>
            <pe-button type="primary" id="submitRecharge">去支付</pe-button>
        </div>
    </pe-modal>

    <pe-modal id="payModal" title="选择支付方式" width="560px">
        <div class="pay-body">
            <p class="pay-summary" id="paySummary"></p>
            <div class="pay-actions">
                <pe-button type="primary" id="payAlipay">支付宝支付</pe-button>
                <pe-button id="payWechat">微信支付</pe-button>
            </div>
            <div class="wechat-result" id="wechatResult" hidden></div>
            <p class="pay-tip">支付完成后请刷新本页查看最新积分。</p>
        </div>
        <div slot="footer" class="modal-footer">
            <pe-button id="closePay">关闭</pe-button>
        </div>
    </pe-modal>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(async function () {
        layOutInit();
        const profileBox = document.getElementById('profileBox');
        const profileLoading = document.getElementById('profileLoading');
        const lastStudy = document.getElementById('lastStudy');
        const lastStudyLoading = document.getElementById('lastStudyLoading');
        const coinEl = document.getElementById('userCoin');
        const rechargeBtn = document.getElementById('rechargeBtn');
        const rechargeModal = document.getElementById('rechargeModal');
        const rechargeGrid = document.getElementById('rechargeGrid');
        const selectedAmount = document.getElementById('selectedAmount');
        const selectedPrice = document.getElementById('selectedPrice');
        const submitRecharge = document.getElementById('submitRecharge');
        const cancelRecharge = document.getElementById('cancelRecharge');
        const payModal = document.getElementById('payModal');
        const paySummary = document.getElementById('paySummary');
        const payAlipay = document.getElementById('payAlipay');
        const payWechat = document.getElementById('payWechat');
        const wechatResult = document.getElementById('wechatResult');
        const closePay = document.getElementById('closePay');

        const statusText = {0: '未实名', 1: '审核中', 2: '审核未通过', 3: '已实名'};
        let amount = 10;
        let order = null;

        profileBox.rend = (u) => html`
            <div class="user-profile">
                <div class="user-avatar">
                    <pe-icon name="user" size="38" color="#0f766e"></pe-icon>
                    ${u.userphoto
                        ? html`<img src="${u.userphoto}" alt="${u.usertruename || u.username}" @error=${(event) => event.target.remove()} />`
                        : ''}
                </div>
                <div class="user-profile-main">
                    <div class="user-name-line">
                        <h2>${u.usertruename || u.username}</h2>
                        <span class="status-pill status-${u.userstatus}">${statusText[u.userstatus] ?? '未知状态'}</span>
                    </div>
                    <div class="user-profile-meta">
                        <span>通行证 ID：${u.userpassport || '未填写'}</span>
                        <span>邮箱：${u.useremail || '未填写'}</span>
                        <span>手机：${u.userphone || '未填写'}</span>
                    </div>
                </div>
            </div>
        `;

        lastStudy.rend = (data) => {
            const items = [];
            if (data && data.course) {
                const c = data.course;
                items.push(html`
                    <div class="plan-card" data-type="course" data-id="${c.csid}">
                        <div class="plan-thumb">
                            <pe-icon name="grid" size="28" color="#9ca3af"></pe-icon>
                            ${c.csthumb
                                ? html`<img src="${c.csthumb}" alt="${c.cstitle}" loading="lazy" @error=${(event) => event.target.remove()} />`
                                : ''}
                        </div>
                        <div class="plan-content">
                            <h4 class="plan-title">${c.cstitle}</h4>
                            <div class="plan-status">
                                <pe-icon name="play" size="14" color="#0f766e"></pe-icon>
                                <span>继续学习</span>
                            </div>
                        </div>
                    </div>
                `);
            }
            if (data && data.exam) {
                const e = data.exam;
                items.push(html`
                    <div class="plan-card" data-type="exam" data-id="${e.basicid}">
                        <div class="plan-thumb">
                            <pe-icon name="edit" size="28" color="#9ca3af"></pe-icon>
                            ${e.basicthumb
                                ? html`<img src="${e.basicthumb}" alt="${e.basic}" loading="lazy" @error=${(event) => event.target.remove()} />`
                                : ''}
                        </div>
                        <div class="plan-content">
                            <h4 class="plan-title">${e.basic}</h4>
                            <div class="plan-status">
                                <pe-icon name="edit" size="14" color="#0f766e"></pe-icon>
                                <span>继续练习</span>
                            </div>
                        </div>
                    </div>
                `);
            }
            if (!items.length) {
                return html`<div class="user-empty">暂无上次学习记录，去课程或考场开始学习吧。</div>`;
            }
            return html`${items}`;
        };

        const loadProfile = async () => {
            const user = await request.post('index.php/user/app/index/data', {});
            profileLoading.hidden = true;
            profileBox.data = user;
            coinEl.textContent = Number(user.usercoin || 0);
            return user;
        };

        const loadLastStudy = async () => {
            lastStudy.data = await request.post('index.php/user/app/index/laststudy', {});
            lastStudyLoading.hidden = true;
        };

        try {
            await Promise.all([loadProfile(), loadLastStudy()]);
        } catch (e) {
            profileLoading.hidden = true;
            lastStudyLoading.hidden = true;
            profileBox.data = {username: '加载失败', userstatus: 0};
            lastStudy.data = {};
        }

        lastStudy.addEventListener('click', async (event) => {
            const card = event.target.closest('.plan-card');
            if (!card) return;
            const type = card.dataset.type;
            const id = Number(card.dataset.id) || 0;
            if (!id) return;
            // 考场详情页只读 basicId 渲染，进入练习/考试时再由详情页建立考试会话
            if (type !== 'course') {
                window.location.href = 'index.php/exam/app/basic?basicId=' + encodeURIComponent(id);
                return;
            }
            try {
                await Pe.utils.withMessage(async () => {
                    await request.post('index.php/user/app/course/session', {csId: id});
                    window.location.href = 'index.php/course/app/course';
                });
            } catch (e) {
            }
        });

        rechargeBtn.addEventListener('pe-click', () => {
            rechargeModal.open = true;
        });

        cancelRecharge.addEventListener('pe-click', () => {
            rechargeModal.open = false;
        });

        closePay.addEventListener('pe-click', () => {
            payModal.open = false;
        });

        rechargeGrid.addEventListener('click', (event) => {
            const option = event.target.closest('.recharge-option');
            if (!option) return;
            rechargeGrid.querySelectorAll('.recharge-option').forEach((item) => item.classList.remove('active'));
            option.classList.add('active');
            amount = Number(option.dataset.amount) || 10;
            selectedAmount.textContent = String(amount);
            selectedPrice.textContent = (amount / 10).toFixed(2);
        });

        submitRecharge.addEventListener('pe-click', async () => {
            try {
                order = await request.post('index.php/user/app/index/recharge', {amount});
                rechargeModal.open = false;
                paySummary.textContent = `订单号 ${order.ordersn}，应付 ${order.orderprice} 元，充值 ${amount} 积分。`;
                wechatResult.hidden = true;
                wechatResult.innerHTML = '';
                payModal.open = true;
            } catch (e) {
            }
        });

        payAlipay.addEventListener('pe-click', async () => {
            if (!order) return;
            try {
                const result = await request.post('index.php/trade/app/order/pay', {
                    orderSn: order.ordersn,
                    type: 'alipay'
                });
                const formHtml = typeof result === 'string' ? result : (result && result.data ? result.data : '');
                if (!formHtml) throw new Error('支付参数获取失败');
                // 直接用支付表单替换当前页面，由表单自动提交到支付宝收银台
                document.open();
                document.write(formHtml);
                document.close();
            } catch (e) {
                Pe.utils.error(e.message || '支付发起失败');
            }
        });

        payWechat.addEventListener('pe-click', async () => {
            if (!order) return;
            try {
                const result = await request.post('index.php/trade/app/order/pay', {
                    orderSn: order.ordersn,
                    type: 'wechatpay'
                });
                const codeUrl = String(typeof result === 'string' ? result : (result && result.data ? result.data : ''));
                const qr = String(typeof result === 'object' && result && result.qr ? result.qr : '');
                if (!codeUrl) throw new Error('支付参数获取失败');
                wechatResult.hidden = false;
                wechatResult.innerHTML = '';
                const label = document.createElement('p');
                label.textContent = qr ? '请使用微信扫描二维码支付：' : '请使用微信扫码支付，或复制以下支付链接：';
                wechatResult.appendChild(label);
                if (qr) {
                    const img = document.createElement('img');
                    img.src = qr;
                    img.alt = '微信支付二维码';
                    img.style.width = '200px';
                    img.style.height = '200px';
                    wechatResult.appendChild(img);
                } else {
                    const link = document.createElement('a');
                    link.href = codeUrl;
                    link.target = '_blank';
                    link.rel = 'noopener';
                    link.textContent = codeUrl;
                    wechatResult.appendChild(link);
                }
            } catch (e) {
                Pe.utils.error(e.message || '支付发起失败');
            }
        });
    });
{/block}
</script>