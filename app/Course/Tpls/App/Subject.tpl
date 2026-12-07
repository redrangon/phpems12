{extends file="LayOut"}

{block name="appTitle"}{$pageTitle}{/block}
{block name="appMeta"}
    {if $metaDescription}
    <meta name="description" content="{$metaDescription}" />
    {/if}
{/block}

{block name="appContent"}
    <div class="page-main">
        <pe-card thin>
            <pe-breadcrumb id="courseCrumb" data-catid="{$subject.cscatid}"></pe-breadcrumb>
        </pe-card>
        <div class="page-main">
            <div style="display: grid; grid-template-columns: 1fr 380px; gap: 24px;margin-top: 10px;">
                <div class="course-detail-main">
                    <h1 class="course-detail-title">{$subject.cstitle}</h1>
                    <p class="course-detail-desc">{$subject.csdescribe}</p>
                    <div class="stat-row">
                        <div class="stat-item">
                            <div class="stat-value">{$lessonCount|default:0}</div>
                            <div class="stat-label">课时数量</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$subject.csnumber}</div>
                            <div class="stat-label">学习人数</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value">{$subject.cstime}</div>
                            <div class="stat-label">开课时间</div>
                        </div>
                    </div>
                    <pe-tabs active-key="lesson">
                        <pe-tab-pane key="lesson" label="课程大纲">
                            <pe-course-tree id="lesson-items" data-subjectid="{$subject.csid}"></pe-course-tree>
                        </pe-tab-pane>
                        <pe-tab-pane key="describe" label="课程简介">
                            <div class="course-desc">{$subject.cstext|nofilter}</div>
                        </pe-tab-pane>
                    </pe-tabs>
                </div>
                <div class="course-detail-sidebar">
                    {if $user.userid??false}
                        {if $my.opened}
                            <div class="course-price-box">
                                <pe-alert type="success">到期时间：{$my.endtime|date:Y-m-d}</pe-alert>
                            </div>
                            <div>
                                <button class="course-buy-btn" id="studyBtn" type="button">开始学习</button>
                            </div>
                        {else}
                            {if $prices}
                                <div class="course-price-box" id="priceBox">
                                    <p class="box-title">选择套餐</p>
                                    <pe-radio-group id="priceGroup" name="priceId" direction="vertical">
                                        {foreach $prices as $price}
                                            <pe-radio value="{$price.cpid}" data-days="{$price.cpdays}" data-amount="{$price.cpamount|intval}" no-circle>
                                                <div>
                                                    <div class="po-amount">{$price.cpamount|intval} 积分</div>
                                                    <div class="po-days">有效期 {$price.cpdays} 天</div>
                                                </div>
                                            </pe-radio>
                                        {/foreach}
                                    </pe-radio-group>
                                </div>
                            {else}
                                <div class="course-price-box" id="priceBox">
                                    <p class="box-title">选择套餐</p>
                                    <div class="po-empty">该课程暂未配置套餐</div>
                                </div>
                            {/if}
                            <div id="actionBox">
                                <pe-button id="buyBtn" type="primary" size="lg" block disabled>立即开通</pe-button>
                            </div>
                        {/if}
                    {else}
                    <div id="actionBox">
                        <a href="index.php/user/app/login"><button class="course-buy-btn" id="buyBtn" type="button">登录后报名</button></a>
                    </div>
                    {/if}
                    <div style="margin-top:20px; padding:16px; background:#fef3c7; border-radius:8px;">
                        <p style="font-size:13px;color:#92400e;margin:0;">
                            <strong>温馨提示</strong>
                        </p>
                        <p style="font-size:13px;color:#92400e;margin:8px 0 0;">
                            课程为虚拟商品，开通后不支持退款，请确认后购买。
                        </p>
                    </div>
                </div>
            </div>
        </div>
    </div>
{/block}
<script type="module">
    {block name="appScript"}

    import peRequest from './resources/components/core/pe-request.js';
    import CourseRender from "./resources/components/module/course/course.js";
    // pe-radio-group / pe-radio 未由 LayOut 全局引入，需在此按需加载（pe-button/pe-alert 已全局引入）

    Pe.dom.ready(async function () {
        layOutInit();
        const courseCrumb = document.getElementById("courseCrumb");
        const lessonItems = document.getElementById("lesson-items");
        const csId = lessonItems.dataset.subjectid;

        // 秒级时间戳 → Y-m-d
        const fmtDate = (ts) => {
            if (!ts) return '';
            const d = new Date(Number(ts) * 1000);
            const p = (n) => String(n).padStart(2, '0');
            return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
        };

        // 开始学习：建立课程会话后进入学习页（已开通态与购买成功后共用）
        const startStudy = async () => {
            await Pe.utils.withMessage(async () => {
                await peRequest.post('index.php/course/app/subject/session', {csId});
                window.location = 'index.php/course/app/course';
            });
        };

        // 已开通态：原有 studyBtn（服务端渲染）
        const studyBtn = document.getElementById('studyBtn');
        if (studyBtn) studyBtn.addEventListener('click', startStudy);   // 修复：未开通时为 null，原代码会抛错中断脚本

        // ===== 套餐选择与购买 =====
        const priceGroup = document.getElementById('priceGroup');
        const buyBtn = document.getElementById('buyBtn');
        const priceBox = document.getElementById('priceBox');
        const actionBox = document.getElementById('actionBox');

        // 购买成功后原地切换为「到期提示 + 开始学习」，不刷新页面
        const renderOpened = (endtime) => {
            if (!priceBox || !actionBox) return;
            const alert = document.createElement('pe-alert');
            alert.type = 'success';
            alert.textContent = `到期时间：${fmtDate(endtime)}`;
            priceBox.replaceChildren(alert);

            const study = document.createElement('pe-button');
            study.type = 'primary';
            study.size = 'lg';
            study.setAttribute('block', '');
            study.textContent = '开始学习';
            study.addEventListener('pe-click', startStudy);
            actionBox.replaceChildren(study);
        };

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
                    content: `将消耗 ${amount} 积分开通本课程（有效期 ${days} 天），确认继续？`,
                    okText: '确认开通',
                    okType: 'danger',
                });
                if (!ok) return;

                buyBtn.loading = true;
                try {
                    const res = await peRequest.post('index.php/course/app/subject/buy', {priceId});
                    Pe.utils.success(res?.msg || '开通成功');
                    // 拉取准确到期时间后原地切换
                    const my = await peRequest.post('index.php/course/app/subject/my', {csId});
                    renderOpened(my?.cmendtime ?? 0);
                } catch (e) {
                    Pe.utils.error(e.message || '开通失败');
                } finally {
                    buyBtn.loading = false;
                }
            });
        }

        // ===== 面包屑与课程树 =====
        await Pe.utils.withMessage(async () => {
            const catId = Number(courseCrumb.dataset.catid) || 0;
            const breadCrumb = await peRequest.post('index.php/course/app/category/bread', {catId});
            courseCrumb.items = [
                {label: "首页", href: "index.php"},
                {label: "课程", href: "index.php/course/app"},
                ...(breadCrumb ?? []).map(item => ({
                    label: item.title,
                    href: 'index.php/course/app?catId=' + item.id
                }))
            ];
            const courseItems = await peRequest.post('index.php/course/app/subject/detail', {csId});
            const courseRender = new CourseRender(courseItems ?? []);
            lessonItems.data = courseRender.getCourseTree() ?? [];
        });
    });
    {/block}
</script>
