{extends file="LayOut"}

{block name="appTitle"}{$pageTitle|default:"课程详情"}{/block}
{block name="appMeta"}
    {if $metaDescription}<meta name="description" content="{$metaDescription}" />{/if}
{/block}

{block name="appContent"}
    {if $subject.csid}
        <pe-card thin>
            <div class="hero-cover">
                {if $subject.csthumb}
                    <img src="{$subject.csthumb}" alt="{$subject.cstitle}" />
                {else}
                    <pe-icon name="video" size="42"></pe-icon>
                {/if}
            </div>
            <div class="hero-body">
                <h1>{$subject.cstitle}</h1>
                {if $subject.csdescribe && $subject.csdescribe != $subject.cstitle}
                    <p class="hero-desc">{$subject.csdescribe}</p>
                {/if}
                <div class="hero-meta">
                    <span><pe-icon name="video" size="16"></pe-icon>{$lessonCount} 课时</span>
                    <span><pe-icon name="users" size="16"></pe-icon>{$subject.csnumber|default:0} 人在学</span>
                    {if $subject.cstime}
                        <span><pe-icon name="time" size="16"></pe-icon>{$subject.cstime}</span>
                    {/if}
                </div>
            </div>
        </pe-card>


        {if $my.opened}
            <pe-card title="学习状态">
                <p class="opened-tip">有效期至 {$my.endtimeDate}，可随时进入课程继续学习。</p>
                <button class="primary-btn" id="studyBtn" type="button" data-cs-id="{$subject.csid}">
                    进入课程学习
                </button>
            </pe-card>
        {elseif $user}
            <pe-card title="开通课程">
                {if $prices}
                    <pe-form class="plan-form" id="planForm">
                        <div class="plan-list" id="planList">
                            {foreach $prices as $price}
                                <label class="plan">
                                    <input type="radio" name="priceId" value="{$price.cpid}"
                                           data-amount="{$price.cpamount|intval}" data-days="{$price.cpdays|intval}" />
                                    <span class="plan-main">
                                        <span class="plan-amount{if $price.cpamount <= 0} free{/if}">
                                            {if $price.cpamount > 0}{$price.cpamount|intval} 积分{else}免费{/if}
                                        </span>
                                        <span class="plan-days">有效期 {$price.cpdays|intval} 天</span>
                                    </span>
                                </label>
                            {/foreach}
                        </div>
                        <button class="primary-btn" id="buyBtn" type="button" disabled>立即开通</button>
                    </pe-form>
                {else}
                    <p class="opened-tip">该课程暂未配置套餐，请联系管理员。</p>
                {/if}
            </pe-card>
        {else}
            <pe-card title="开通课程">
                <p class="opened-tip">登录后可以查看套餐并开通课程。</p>
                <a class="primary-btn" href="index.php/user/phone/login?redirect={$loginRedirect}">
                    <pe-icon name="user" size="18"></pe-icon>
                    <span>登录后报名</span>
                </a>
                <p class="action-tip">课程为虚拟商品，开通后不支持退款，请确认后购买。</p>
            </pe-card>
        {/if}

        {if $outline}
            <pe-card thin>
                <h2 class="section-title">课程大纲<span class="section-count">共 {$lessonCount} 课时</span></h2>
                <div class="outline-tree">
                    <pe-phone-course-tree id="outlineTree"></pe-phone-course-tree>
                </div>
                <script type="application/json" id="outlineData">{$outlineJson|nofilter}</script>
            </pe-card>
        {/if}

        {if $subject.csdescribe}
            <pe-card title="课程介绍">
                <p class="info-text">{$subject.csdescribe}</p>
            </pe-card>
        {/if}
    {else}
        <pe-card thin class="empty-card">
            <div class="empty-tip">课程不存在或已下架。</div>
        </pe-card>
        <a class="secondary-btn empty-back" href="index.php/course/phone">返回课程列表</a>
    {/if}
{/block}
<script type="module">
{block name="appScript"}

    import Phone from './resources/components/phone/pe-phone-utils.js';

    Pe.dom.ready(function () {
        layOutInit();const outlineDataEl = document.getElementById('outlineData');
        const outlineTree = document.getElementById('outlineTree');
        if (outlineDataEl && outlineTree) {
            try {
                outlineTree.data = JSON.parse(outlineDataEl.textContent || '[]');
                outlineTree.nodeKey = 'id';
                outlineTree.props = {label: 'label', children: 'children', progress: 'progress'};
                outlineTree.defaultExpandAll = true;
                outlineTree.showPractice = false;
            } catch (error) {
                outlineTree.data = [];
            }
        }

        const studyBtn = document.getElementById('studyBtn');
        if (studyBtn) {
            studyBtn.addEventListener('click', async function () {
                const csId = Number(studyBtn.dataset.csId) || 0;
                if (!csId) return;
                studyBtn.disabled = true;
                try {
                    await Phone.request('index.php/course/app/subject/session', {csId: csId});
                    window.location.href = 'index.php/course/phone/course';
                } catch (error) {
                    Phone.fail(error);
                    studyBtn.disabled = false;
                }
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
                ? `将消耗 ${amount} 积分开通本课程（有效期 ${days} 天），确认继续？`
                : `确认免费开通本课程（有效期 ${days} 天）？`;
            const confirmed = await Phone.confirm(text, {
                title: '开通确认',
                confirmText: '立即开通',
                cancelText: '取消'
            });
            if (!confirmed) return;

            buyBtn.disabled = true;
            buyBtn.textContent = '正在开通…';
            try {
                await Phone.request('index.php/course/app/subject/buy', {priceId: selected.value});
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

