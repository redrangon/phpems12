{extends file="LayOut"}
{block name="masterContent"}
    <pe-card thin>
        <pe-breadcrumb items='[{"label":"首页","href":"index.php"},{"label":"后台首页"}]'></pe-breadcrumb>
    </pe-card>
    <pe-card title="系统首页" hoverable>
        PHPEMS模拟考试系统V12
    </pe-card>
{/block}
<script type="module">
    {block name="masterScript"}

    Pe.dom.ready(async function() {
        layOutInit('home');
    });

    {/block}
</script>
