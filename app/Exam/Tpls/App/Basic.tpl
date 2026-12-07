{extends file="LayOut"}

{block name="appTitle"}{$pageTitle}{/block}
{block name="appMeta"}{if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}{/block}

{block name="appContent"}
    <div class="page-main">
        <pe-card thin style="margin-bottom: 10px;">
            <pe-breadcrumb id="basicCrumb" data-catid="{$catId}" data-basicid="{$basicId}" data-model="{$basic.model|default:0}" data-title="{$basic.basic}"></pe-breadcrumb>
        </pe-card>

        {if $basic.basicid}
        <div class="exam-detail-layout">
            <div class="exam-detail-main">
                <h1 class="exam-detail-title">{$basic.basic}</h1>
                {if $basic.basicdescribe}<p class="exam-detail-desc">{$basic.basicdescribe}</p>{/if}

                <div class="stat-row stat-row-4">
                    <div class="stat-item">
                        <div class="stat-value">{$stats.number|default:0}</div>
                        <div class="stat-label">题目数量</div>
                    </div>
                    <div class="stat-item">
                        <div class="stat-value">{$stats.joined|default:0}</div>
                        <div class="stat-label">参与人数</div>
                    </div>
                    <div class="stat-item">
                        <div class="stat-value">{$basic.opentime}</div>
                        <div class="stat-label">开放时间</div>
                    </div>
                    <div class="stat-item">
                        <div class="stat-value">{$basic.closetime}</div>
                        <div class="stat-label">关闭时间</div>
                    </div>
                </div>

                <div class="exam-tags">
                    <span class="exam-tag">{if $basic.model == 2}正式考试{else}自由练习{/if}</span>
                    {if $subject}<span class="exam-tag">{$subject}</span>{/if}
                    {if $basic.examnumber > 0}<span class="exam-tag">限考 {$basic.examnumber} 次</span>{else}<span class="exam-tag">不限次数</span>{/if}
                </div>

                <pe-tabs active-key="intro">
                    <pe-tab-pane key="intro" label="考场说明">
                        {if $basic.basictext}
                            <div class="exam-desc-rich">{$basic.basictext|nofilter}</div>
                        {else}
                            <div class="po-empty">该考场暂未填写说明</div>
                        {/if}
                    </pe-tab-pane>
                    <pe-tab-pane key="paper" label="试卷信息">
                        {if $papers}
                            <table class="exam-paper-table">
                                <thead>
                                    <tr>
                                        <th>试卷</th>
                                        <th>总分</th>
                                        <th>考试时长</th>
                                        <th>及格分</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {foreach $papers as $p}
                                        <tr>
                                            <td>{$p.exam}</td>
                                            <td>{$p.examtotalscore}</td>
                                            <td>{$p.examtotaltime} 分钟</td>
                                            <td>{$p.exampassmark|floatval}</td>
                                        </tr>
                                    {/foreach}
                                </tbody>
                            </table>
                        {else}
                            <div class="po-empty">该考场暂未配置试卷</div>
                        {/if}
                    </pe-tab-pane>
                </pe-tabs>
            </div>

            <div class="exam-detail-sidebar">
                {if $user.userid??false}
                    {if $my.opened}
                        <div class="exam-price-box" id="priceBox">
                            <pe-alert type="success">到期时间：{$my.endtime|date:Y-m-d}</pe-alert>
                        </div>
                        <div id="actionBox">
                            <pe-button id="enterBtn" type="primary" size="lg" block>进入考场</pe-button>
                        </div>
                    {else}
                        {if $prices}
                            <div class="exam-price-box" id="priceBox">
                                <p class="box-title">选择套餐</p>
                                <pe-radio-group id="priceGroup" name="priceId" direction="vertical">
                                    {foreach $prices as $price}
                                        <pe-radio value="{$price.epid}" data-days="{$price.epdays}" data-amount="{$price.epamount|intval}" no-circle>
                                            <div>
                                                <div class="po-amount">{if $price.epamount > 0}{$price.epamount|intval} 积分{else}免费{/if}</div>
                                                <div class="po-days">有效期 {$price.epdays} 天</div>
                                            </div>
                                        </pe-radio>
                                    {/foreach}
                                </pe-radio-group>
                            </div>
                        {else}
                            <div class="exam-price-box" id="priceBox">
                                <p class="box-title">开通考试</p>
                                <div class="po-empty">该考场暂未配置套餐，请联系管理员</div>
                            </div>
                        {/if}
                        <div id="actionBox">
                            <pe-button id="buyBtn" type="primary" size="lg" block disabled>立即开通</pe-button>
                        </div>
                    {/if}
                {else}
                    <div id="actionBox">
                        <a href="index.php/user/app/login" class="exam-sidebar-link">
                            <button class="exam-buy-btn" type="button">登录后参加</button>
                        </a>
                    </div>
                {/if}
                <div class="exam-tip-box" style="margin-top: 15px;">
                    <p><strong>温馨提示</strong></p>
                    <p>考场为虚拟商品，开通后不支持退款，请确认后购买。</p>
                </div>
            </div>
        </div>
        {else}
        <div class="state-tip">考场不存在或已下架</div>
        {/if}
    </div>
{/block}
<script type="module">
    {block name="appScript"}
    import peRequest from './resources/components/core/pe-request.js';
    // pe-radio-group / pe-radio 未由 LayOut 全局引入，需在此按需加载（pe-button/pe-alert/pe-tabs 已全局引入）

    Pe.dom.ready(async function () {
        layOutInit();

        const basicCrumb = document.getElementById('basicCrumb');
        const basicId = Number(basicCrumb.dataset.basicid) || 0;
        const catId = Number(basicCrumb.dataset.catid) || 0;
        const model = Number(basicCrumb.dataset.model) || 0;
        const basicTitle = basicCrumb.dataset.title || '';

        // 秒级时间戳 → Y-m-d
        const fmtDate = (ts) => {
            if (!ts) return '';
            const d = new Date(Number(ts) * 1000);
            const p = (n) => String(n).padStart(2, '0');
            return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
        };

        // 进入考场：正式考试（model=2）先进入正式考试页，其余进入练习中心；进入前先建立考试会话
        const startExam = async () => {
            await Pe.utils.withMessage(async () => {
                await peRequest.post('index.php/exam/app/basic/session', {basicId});
                window.location = model === 2 ? 'index.php/exam/app/exam' : 'index.php/exam/app/exercise';
            });
        };

        const enterBtn = document.getElementById('enterBtn');
        if (enterBtn) enterBtn.addEventListener('pe-click', startExam);

        // 开通成功后原地切换为「到期提示 + 进入考场」，不刷新页面
        const priceBox = document.getElementById('priceBox');
        const actionBox = document.getElementById('actionBox');
        const renderOpened = (endtime) => {
            if (!priceBox || !actionBox) return;
            const alert = document.createElement('pe-alert');
            alert.type = 'success';
            alert.textContent = `到期时间：${fmtDate(endtime)}`;
            priceBox.replaceChildren(alert);

            const enter = document.createElement('pe-button');
            enter.type = 'primary';
            enter.size = 'lg';
            enter.setAttribute('block', '');
            enter.textContent = '进入考场';
            enter.addEventListener('pe-click', startExam);
            actionBox.replaceChildren(enter);
        };

        const priceGroup = document.getElementById('priceGroup');
        const buyBtn = document.getElementById('buyBtn');
        if (priceGroup && buyBtn) {
            // 默认选中第一个套餐
            const radios = priceGroup.querySelectorAll('pe-radio');
            if (radios.length) priceGroup.value = radios[0].value;

            const syncBuy = () => { buyBtn.disabled = !priceGroup.value; };
            syncBuy();
            priceGroup.addEventListener('pe-change', syncBuy);

            buyBtn.addEventListener('pe-click', async () => {
                const priceId = priceGroup.value;
                if (!priceId) return;
                const sel = priceGroup.querySelector(`pe-radio[value="${priceId}"]`);
                const amount = sel?.dataset.amount ?? '';
                const days = sel?.dataset.days ?? '';
                const ok = await Pe.utils.confirm({
                    title: '确认开通',
                    content: `将消耗 ${amount} 积分开通本考场（有效期 ${days} 天），确认继续？`,
                    okText: '确认开通',
                    okType: 'danger',
                });
                if (!ok) return;

                buyBtn.loading = true;
                try {
                    const res = await peRequest.post('index.php/exam/app/basic/buy', {priceId});
                    Pe.utils.success(res?.msg || '开通成功');
                    const info = await peRequest.post('index.php/exam/app/basic/info', {basicId});
                    renderOpened(info?.my?.endtime ?? 0);
                } catch (e) {
                    Pe.utils.error(e.message || '开通失败');
                } finally {
                    buyBtn.loading = false;
                }
            });
        }

        // ===== 面包屑：考场所属分类的祖先链 + 考场名 =====
        await Pe.utils.withMessage(async () => {
            const breadCrumb = catId ? await peRequest.post('index.php/exam/app/category/bread', {catId}) : [];
            basicCrumb.items = [
                {label: '首页', href: 'index.php'},
                {label: '考试', href: 'index.php/exam/app'},
                ...(breadCrumb ?? []).map(item => ({
                    label: item.title,
                    href: 'index.php/exam/app?catId=' + item.id
                })),
                {label: basicTitle}
            ];
        });
    });
    {/block}
</script>
