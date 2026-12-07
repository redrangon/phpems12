{extends file="LayOut"}
{block name="masterContent"}
<pe-card thin>
    <pe-breadcrumb items='[{"label":"用户","href":"index.php/user/master"},{"label":"模块设置"}]'></pe-breadcrumb>
</pe-card>
<pe-card title="模块设置" hoverable>
    <div style="display:flex;align-items:center;gap:12px;margin-bottom:16px;">
        <span style="width:80px;text-align:right;color:var(--pe-text-color,#4b5563);">关闭注册</span>
        <pe-switch id="closeRegistSwitch"></pe-switch>
    </div>
    <pe-button id="saveSettingBtn" type="primary" style="margin-left: 20px;">提交</pe-button>
</pe-card>
{/block}
<script type="module">
{block name="masterScript"}
import request from './resources/components/core/pe-request.js';

Pe.dom.ready(async () => {
    layOutInit('setting');

    const closeRegistSwitch = document.getElementById('closeRegistSwitch');
    const saveSettingBtn = document.getElementById('saveSettingBtn');

    // setConfig 会用默认值补齐未提交的字段，因此保留完整配置后整体回传
    let config = {};

    const loadConfig = async () => {
        const data = await request.post('index.php/user/master/setting/getconfig') ?? {};
        if (!Array.isArray(data)) config = data;
        closeRegistSwitch.checked = Number(config.closeregist) === 1;
    };

    saveSettingBtn.addEventListener('click', async () => {
        let done = false;
        await Pe.utils.withMessage(async () => {
            await request.post('index.php/user/master/setting/setconfig', {
                ...config,
                closeregist: closeRegistSwitch.checked ? 1 : 0
            });
            done = true;
            Pe.utils.success('设置成功');
        });

        if (done) await loadConfig();
    });

    await loadConfig();
});
{/block}
</script>
