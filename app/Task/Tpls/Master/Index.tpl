{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"首页","href":"#"},{"label":"任务模块"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="任务模块" hoverable>

    </pe-card>
{/block}
<script type="module">
    {block name="masterScript"}

    Pe.dom.ready(async function() {
        layOutInit('home');
    });

    {/block}
</script>
