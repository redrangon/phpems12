{extends file="LayOut"}

{block name="appTitle"}个人中心{/block}

{block name="appContent"}
    <pe-card title="个人信息" class="profile-card">
        <div id="profileLoading" class="skeleton">正在加载个人资料…</div>
        <div id="profileBox" hidden>
            <div class="profile-head">
                <div class="user-avatar">
                    <span id="avatarInitial">-</span>
                    <img id="avatarImage" alt="头像" hidden/>
                </div>
                <div class="profile-main">
                    <div class="profile-name">
                        <h2 id="profileName">-</h2>
                        <span class="status-pill" id="profileStatus">-</span>
                    </div>
                    <div class="profile-meta">
                        <div>通行证 ID：<span id="profilePassport">未填写</span></div>
                        <div>邮箱：<span id="profileEmail">未填写</span></div>
                        <div>手机：<span id="profilePhone">未填写</span></div>
                    </div>
                </div>
            </div>
        </div>
    </pe-card>

    <pe-card title="我的积分">
        <div class="points-row">
            <div>
                <span class="points-value" id="userCoin">0</span><span class="points-unit">积分</span>
                <span class="points-hint">1 元 = 10 积分</span>
            </div>
            <button class="btn-secondary" id="rechargeBtn" type="button">积分充值</button>
        </div>
    </pe-card>

    <pe-card title="快捷入口">
        <div class="quick-grid">
            <a class="quick-link" href="index.php/user/phone/course">
                <span class="quick-label"><pe-icon name="grid" size="18"></pe-icon>我的课程</span>
                <span class="quick-arrow"><pe-icon name="arrow-right" size="16"></pe-icon></span>
            </a>
            <a class="quick-link" href="index.php/user/phone/exam">
                <span class="quick-label"><pe-icon name="edit" size="18"></pe-icon>我的考场</span>
                <span class="quick-arrow"><pe-icon name="arrow-right" size="16"></pe-icon></span>
            </a>
            <a class="quick-link" href="index.php/user/phone/index/cert">
                <span class="quick-label"><pe-icon name="star" size="18"></pe-icon>我的证书</span>
                <span class="quick-arrow"><pe-icon name="arrow-right" size="16"></pe-icon></span>
            </a>
            <a class="quick-link" href="index.php/user/phone/index/modify">
                <span class="quick-label"><pe-icon name="settings" size="18"></pe-icon>信息修改</span>
                <span class="quick-arrow"><pe-icon name="arrow-right" size="16"></pe-icon></span>
            </a>
        </div>
    </pe-card>

    <pe-card title="上次学习">
        <div id="lastStudyLoading" class="skeleton">正在加载上次学习记录…</div>
        <div id="lastStudyList" class="plan-list" hidden></div>
    </pe-card>

    <pe-phone-sheet id="rechargeSheet" title="积分充值">
        <p class="hint recharge-hint">选择充值金额，1 元 = 10 积分</p>
        <div class="recharge-options" id="rechargeOptions">
            <button class="recharge-option active" type="button" data-amount="10"><strong>10</strong>积分</button>
            <button class="recharge-option" type="button" data-amount="50"><strong>50</strong>积分</button>
            <button class="recharge-option" type="button" data-amount="100"><strong>100</strong>积分</button>
            <button class="recharge-option" type="button" data-amount="200"><strong>200</strong>积分</button>
            <button class="recharge-option" type="button" data-amount="500"><strong>500</strong>积分</button>
            <button class="recharge-option" type="button" data-amount="1000"><strong>1000</strong>积分</button>
        </div>
        <p class="recharge-summary">已选 <strong id="selectedAmount">10</strong> 积分，应付 <strong id="selectedPrice">1.00</strong> 元</p>
        <button class="btn-primary" id="submitRecharge" type="button">去支付</button>
    </pe-phone-sheet>

    <pe-phone-sheet id="paySheet" title="选择支付方式">
        <p class="recharge-summary" id="paySummary"></p>
        <div class="pay-actions">
            <button class="alipay" id="payAlipay" type="button">支付宝支付</button>
            <button class="wechat" id="payWechat" type="button">微信支付</button>
        </div>
        <div class="wechat-result" id="wechatResult" hidden></div>
        <p class="hint">支付完成后请刷新本页查看最新积分。</p>
    </pe-phone-sheet>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();

        const profileLoading = document.getElementById('profileLoading');
        const profileBox = document.getElementById('profileBox');
        const avatarImage = document.getElementById('avatarImage');
        const avatarInitial = document.getElementById('avatarInitial');
        const profileName = document.getElementById('profileName');
        const profileStatus = document.getElementById('profileStatus');
        const profilePassport = document.getElementById('profilePassport');
        const profileEmail = document.getElementById('profileEmail');
        const profilePhone = document.getElementById('profilePhone');
        const coinEl = document.getElementById('userCoin');
        const lastStudyLoading = document.getElementById('lastStudyLoading');
        const lastStudyList = document.getElementById('lastStudyList');
        const rechargeOptions = document.getElementById('rechargeOptions');
        const selectedAmount = document.getElementById('selectedAmount');
        const selectedPrice = document.getElementById('selectedPrice');
        const submitRecharge = document.getElementById('submitRecharge');
        const paySummary = document.getElementById('paySummary');
        const wechatResult = document.getElementById('wechatResult');
        let amount = 10;
        let order = null;

        const loadProfile = async function () {
            const user = await request.post('index.php/user/app/index/data');
            const name = Phone.text(user.usertruename, user.username) || '用户';
            profileName.textContent = name;
            profilePassport.textContent = Phone.text(user.userpassport, '未填写');
            profileEmail.textContent = Phone.text(user.useremail, '未填写');
            profilePhone.textContent = Phone.text(user.userphone, '未填写');
            coinEl.textContent = String(Number(user.usercoin || 0));

            const status = Number(user.userstatus);
            profileStatus.textContent = Phone.userStatusText(status);
            profileStatus.className = 'status-pill status-' + status;

            avatarInitial.textContent = name.slice(0, 1);
            if (user.userphoto) {
                avatarImage.src = user.userphoto;
                avatarImage.hidden = false;
                avatarImage.onerror = function () {
                    avatarImage.hidden = true;
                };
                avatarImage.onload = function () {
                    avatarInitial.hidden = true;
                };
            }

            profileLoading.hidden = true;
            profileBox.hidden = false;
        };

        const makePlan = function (type, id, title, thumb, hint) {
            const item = document.createElement('div');
            item.className = 'plan-item';
            item.dataset.type = type;
            item.dataset.id = String(id || 0);

            const media = document.createElement('div');
            media.className = 'plan-thumb';
            const placeholder = function () {
                media.innerHTML = '';
                const icon = document.createElement('pe-icon');
                icon.setAttribute('name', 'file');
                icon.setAttribute('size', '26');
                media.appendChild(icon);
            };
            placeholder();
            if (thumb) {
                const img = document.createElement('img');
                img.src = thumb;
                img.alt = title;
                img.loading = 'lazy';
                img.onerror = function () {
                    img.remove();
                    placeholder();
                };
                media.textContent = '';
                media.appendChild(img);
            }

            const info = document.createElement('div');
            info.className = 'plan-info';
            const heading = document.createElement('h4');
            heading.textContent = title;
            const sub = document.createElement('span');
            sub.textContent = hint;
            info.appendChild(heading);
            info.appendChild(sub);

            item.appendChild(media);
            item.appendChild(info);
            return item;
        };

        const loadLastStudy = async function () {
            const data = await request.post('index.php/user/app/index/laststudy');
            lastStudyList.innerHTML = '';
            if (data && data.course) {
                lastStudyList.appendChild(makePlan(
                    'course',
                    data.course.csid,
                    Phone.text(data.course.cstitle, '课程'),
                    data.course.csthumb,
                    '继续学习'
                ));
            }
            if (data && data.exam) {
                lastStudyList.appendChild(makePlan(
                    'exam',
                    data.exam.basicid,
                    Phone.text(data.exam.basic, '考场'),
                    data.exam.basicthumb,
                    '继续练习'
                ));
            }
            if (!lastStudyList.children.length) {
                const empty = document.createElement('div');
                empty.className = 'empty';
                empty.textContent = '暂无上次学习记录，去课程或考场开始学习吧。';
                lastStudyList.appendChild(empty);
            }
            lastStudyLoading.hidden = true;
            lastStudyList.hidden = false;
        };

        Promise.all([loadProfile(), loadLastStudy()]).catch(function (error) {
            profileLoading.textContent = '个人资料加载失败，请刷新重试。';
            lastStudyLoading.textContent = '学习记录加载失败，请刷新重试。';
            Phone.fail(error);
        });

        lastStudyList.addEventListener('click', async function (event) {
            const item = event.target.closest('.plan-item');
            if (!item) return;
            const id = Number(item.dataset.id) || 0;
            if (!id) return;
            // 考场详情页只读 basicId 渲染，进入练习/考试时再由详情页建立考试会话
            if (item.dataset.type !== 'course') {
                window.location.href = 'index.php/exam/phone/basic?basicId=' + encodeURIComponent(id);
                return;
            }
            try {
                await request.post('index.php/user/app/course/session', {csId: id});
                window.location.href = 'index.php/course/phone/course';
            } catch (error) {
                Phone.fail(error);
            }
        });

        document.getElementById('rechargeBtn').addEventListener('click', function () {
            Phone.openSheet('rechargeSheet');
        });

        rechargeOptions.addEventListener('click', function (event) {
            const option = event.target.closest('.recharge-option');
            if (!option) return;
            rechargeOptions.querySelectorAll('.recharge-option').forEach(function (item) {
                item.classList.remove('active');
            });
            option.classList.add('active');
            amount = Number(option.dataset.amount) || 10;
            selectedAmount.textContent = String(amount);
            selectedPrice.textContent = (amount / 10).toFixed(2);
        });

        submitRecharge.addEventListener('click', async function () {
            submitRecharge.disabled = true;
            Phone.loading.show('正在创建订单...');
            try {
                order = await request.post('index.php/user/app/index/recharge', {amount: amount});
                Phone.closeSheet('rechargeSheet');
                paySummary.textContent = '订单号 ' + order.ordersn + '，应付 ' + order.orderprice + ' 元，充值 ' + amount + ' 积分。';
                wechatResult.hidden = true;
                wechatResult.innerHTML = '';
                Phone.openSheet('paySheet');
            } catch (error) {
                Phone.fail(error);
            } finally {
                Phone.loading.hide();
                submitRecharge.disabled = false;
            }
        });

        const payResultValue = function (result) {
            if (typeof result === 'string') return result;
            if (result && typeof result.data === 'string') return result.data;
            return '';
        };

        document.getElementById('payAlipay').addEventListener('click', async function () {
            if (!order) return;
            Phone.loading.show('正在发起支付...');
            try {
                const result = await request.post('index.php/trade/app/order/pay', {
                    orderSn: order.ordersn,
                    type: 'alipay'
                });
                const html = payResultValue(result);
                if (!html) throw new Error('支付参数获取失败');
                document.open();
                document.write(html);
                document.close();
            } catch (error) {
                Phone.fail(error);
                Phone.loading.hide();
            }
        });

        document.getElementById('payWechat').addEventListener('click', async function () {
            if (!order) return;
            Phone.loading.show('正在发起支付...');
            try {
                const result = await request.post('index.php/trade/app/order/pay', {
                    orderSn: order.ordersn,
                    type: 'wechatpay'
                });
                const codeUrl = payResultValue(result);
                if (!codeUrl) throw new Error('支付参数获取失败');
                wechatResult.innerHTML = '';
                const tip = document.createElement('p');
                tip.textContent = '请使用微信扫码支付，或复制以下支付链接：';
                const link = document.createElement('a');
                link.href = codeUrl;
                link.target = '_blank';
                link.rel = 'noopener';
                link.textContent = codeUrl;
                wechatResult.appendChild(tip);
                wechatResult.appendChild(link);
                wechatResult.hidden = false;
            } catch (error) {
                Phone.fail(error);
            } finally {
                Phone.loading.hide();
            }
        });
    });
{/block}
</script>