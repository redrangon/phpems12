{extends file="LayOut"}

{block name="appTitle"}{$pageTitle|default:"考场详情"}{/block}
{block name="appMeta"}
    {if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}
{/block}
{block name="appContent"}
    {if $basic.basicid}
        <pe-card thin class="hero-card">
            <div class="hero-cover">
                {if $basic.basicthumb}
                    <img src="{$basic.basicthumb}" alt="{$basic.basic}" />
                {else}
                    <pe-icon name="edit" size="40"></pe-icon>
                {/if}
            </div>
            <div class="hero-body">
                <h1>{$basic.basic}</h1>
                <div class="tag-row">
                    <span class="tag{if $basic.model == 2} formal{/if}">{$basic.modelLabel}</span>
                    {if $subject}<span class="tag">{$subject}</span>{/if}
                    {if $basic.examnumber > 0}
                        <span class="tag">限考 {$basic.examnumber} 次</span>
                    {else}
                        <span class="tag">不限次数</span>
                    {/if}
                </div>
                {if $basic.basicdescribe && $basic.basicdescribe != $basic.basic}
                    <p class="hero-desc">{$basic.basicdescribe}</p>
                {/if}
                <div class="hero-meta">
                    {if $stats.number > 0}
                        <span><pe-icon name="edit" size="16"></pe-icon>{$stats.number} 题</span>
                    {/if}
                    {if $stats.joined > 0}
                        <span><pe-icon name="users" size="16"></pe-icon>{$stats.joined} 人参加</span>
                    {/if}
                    {if $stats.minutes > 0}
                        <span><pe-icon name="time" size="16"></pe-icon>{$stats.minutes} 分钟</span>
                    {/if}
                </div>
            </div>
        </pe-card>

        <pe-card thin>
            {if $my.opened}
                <h2 class="action-title">考试资格<span class="status-badge"><pe-icon name="check" size="14"></pe-icon>已开通</span></h2>
                <p class="opened-tip">有效期至 {$my.endtimeDate}，请选择要进行的考试功能。</p>
                <div class="entry-grid" id="entryGrid" data-basic-id="{$basic.basicid}">
                    {if $basic.model == 2}
                        <button class="entry-btn main" type="button" data-target="index.php/exam/phone/exam">
                            <pe-icon name="play" size="18"></pe-icon>
                            <span>正式考试</span>
                        </button>
                    {else}
                        <button class="entry-btn main" type="button" data-target="index.php/exam/phone/exercise/page">
                            <pe-icon name="edit" size="18"></pe-icon>
                            <span>练习中心</span>
                        </button>
                        <button class="entry-btn" type="button" data-target="index.php/exam/phone/mock">
                            <pe-icon name="play" size="18"></pe-icon>
                            <span>模拟考试</span>
                        </button>
                        <button class="entry-btn" type="button" data-target="index.php/exam/phone/wrong">
                            <pe-icon name="bookmark" size="18"></pe-icon>
                            <span>错题练习</span>
                        </button>
                        <button class="entry-btn" type="button" data-target="index.php/exam/phone/question">
                            <pe-icon name="grid" size="18"></pe-icon>
                            <span>全部试题</span>
                        </button>
                    {/if}
                    <button class="entry-btn" type="button" data-target="index.php/exam/phone/history">
                        <pe-icon name="time" size="18"></pe-icon>
                        <span>考试记录</span>
                    </button>
                </div>
            {elseif $user}
                <h2 class="action-title">开通考场</h2>
                {if $prices}
                    <pe-form class="plan-form">
                        <div class="plan-list" id="planList">
                        {foreach $prices as $price}
                            <label class="plan">
                                <input type="radio" name="priceId" value="{$price.epid}"
                                       data-amount="{$price.epamount|intval}" data-days="{$price.epdays|intval}" />
                                <span class="plan-main">
                                    <span class="plan-amount{if $price.epamount <= 0} free{/if}">
                                        {if $price.epamount > 0}{$price.epamount|intval} 积分{else}免费{/if}
                                    </span>
                                    <span class="plan-days">有效期 {$price.epdays|intval} 天</span>
                                </span>
                            </label>
                        {/foreach}
                        </div>
                        <button class="primary-btn" id="buyBtn" type="button" disabled>立即开通</button>
                    </pe-form>
                {else}
                    <p class="opened-tip">该考场暂未配置套餐，请联系管理员。</p>
                {/if}
            {else}
                <h2 class="action-title">开通考场</h2>
                <p class="opened-tip">登录后可以查看套餐并开通考场。</p>
                <a class="primary-btn" href="index.php/user/phone/login?redirect={$loginRedirect}">
                    <pe-icon name="user" size="18"></pe-icon>
                    <span>登录后报名</span>
                </a>
            {/if}
            <p class="action-tip">请确认考场开放时间，逾期不能参加考试。</p>
        </pe-card>

        <pe-card title="考场安排">
            <div class="info-grid">
                <div class="info-item">
                    <span class="info-label">开放时间</span>
                    <span class="info-value">{$basic.opentime}</span>
                </div>
                <div class="info-item">
                    <span class="info-label">关闭时间</span>
                    <span class="info-value">{$basic.closetime}</span>
                </div>
            </div>
        </pe-card>
        {if $basic.basictext}
            <pe-card title="考试说明">
                <div class="info-text">{$basic.basictext|nofilter}</div>
            </pe-card>
        {/if}

        {if $basic.model == 2}
            <pe-card title="考试须知">
                <p class="exam-note">1. 正式考试请在开放时间内进入考场，超时将无法参加。</p>
                <p class="exam-note">2. 开考后请留意页面顶部的剩余时间，合理安排答题进度。</p>
                <p class="exam-note">3. 提交试卷后可在“我的考场”查看成绩，考试期间不提供答案解析。</p>
            </pe-card>
        {/if}
    {else}
        <pe-card thin class="empty-card">
            <div class="empty-tip">考场不存在或已下架。</div>
        </pe-card>
        <a class="secondary-btn empty-back" href="index.php/exam/phone">返回考场列表</a>
    {/if}
{/block}
<script type="module">
{block name="appScript"}
    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();const entryGrid = document.getElementById('entryGrid');
        if (entryGrid) {
            const basicId = Number(entryGrid.dataset.basicId) || 0;
            entryGrid.querySelectorAll('[data-target]').forEach(function (button) {
                button.addEventListener('click', async function () {
                    const target = button.dataset.target;
                    if (!target) return;
                    button.disabled = true;
                    try {
                        await Phone.request('index.php/exam/app/basic/session', {basicId: basicId});
                        window.location.href = target;
                    } catch (error) {
                        Phone.fail(error);
                        button.disabled = false;
                    }
                });
            });
        }

        const planList = document.getElementById('planList');
        const buyBtn = document.getElementById('buyBtn');
        if (!planList || !buyBtn) return;

        const radios = Array.from(planList.querySelectorAll('input[name="priceId"]'));
        if (radios.length) {
            radios[0].checked = true;
            buyBtn.disabled = false;
        }

        const syncState = function () {
            buyBtn.disabled = !planList.querySelector('input[name="priceId"]:checked');
        };
        planList.addEventListener('change', syncState);

        buyBtn.addEventListener('click', async function () {
            const selected = planList.querySelector('input[name="priceId"]:checked');
            if (!selected) return;

            const amount = selected.dataset.amount || '0';
            const days = selected.dataset.days || '0';
            const text = Number(amount) > 0
                ? `将消耗 ${amount} 积分开通本考场（有效期 ${days} 天），确认继续？`
                : `确认免费开通本考场（有效期 ${days} 天）？`;
            const confirmed = await Phone.confirm(text, {
                title: '开通确认',
                confirmText: '立即开通',
                cancelText: '取消'
            });
            if (!confirmed) return;

            buyBtn.disabled = true;
            buyBtn.textContent = '正在开通…';
            try {
                await Phone.request('index.php/exam/app/basic/buy', {priceId: selected.value});
                Phone.toast('开通成功');
                setTimeout(function () { window.location.reload(); }, 900);
            } catch (error) {
                Phone.fail(error);
                buyBtn.disabled = false;
                buyBtn.textContent = '立即开通';
            }
        });
    });

{/block}
</script>
