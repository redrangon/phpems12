{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb id="pageCrumb" items='[]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="演示插件" hoverable>
        <div style="display:flex;flex-direction:column;gap:12px;">
            <div style="padding:10px 12px;border-radius:8px;background:#e8f7ee;color:#18a058;font-size:14px;">
                {$demoBanner}
            </div>
            <div style="color:var(--pe-text-color-secondary,#606266);line-height:1.8;">
                这是一个默认停用的 Demo 插件，用来验证目录扫描、system_app 启停、路由 404 和 Hook 注册。
                它只在启用后加载 <code>DemoHooks::register()</code>，并通过 <code>template.data</code> 给本页塞入提示。
            </div>
            <div style="display:flex;gap:8px;align-items:center;">
                <pe-button id="statusBtn" type="primary">调用 Demo 路由</pe-button>
                <span id="statusText" style="color:var(--pe-text-color-secondary,#909399);font-size:13px;"></span>
            </div>
        </div>
    </pe-card>
{/block}
<script type="module">
{block name="masterScript"}
Pe.dom.ready(function(){
    layOutInit('home');
    const pageCrumb = document.getElementById('pageCrumb');
    pageCrumb.items = [
        {label: '插件', href: 'index.php/plugin/master'},
        {label: '演示插件'}
    ];

    const statusBtn = document.getElementById('statusBtn');
    const statusText = document.getElementById('statusText');
    statusBtn.addEventListener('click', async () => {
        Pe.utils.showLoading('正在调用……');
        try{
            const res = await Pe.request.post('index.php/demo/master/status', {});
            statusText.textContent = `${res.msg} · ${res.time}`;
            Pe.utils.success('Demo 路由正常');
        }catch(e){
            Pe.utils.error(e?.message || 'Demo 路由调用失败');
        }finally{
            Pe.utils.hideLoading();
        }
    });
})
{/block}
</script>
