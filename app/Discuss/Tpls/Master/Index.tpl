{extends file="LayOut"}

{block name="masterContent"}
    <pe-card title="课后练习讨论审核" style="margin: 10px auto;">
        <p class="ed-admin-desc">
            所有留言默认进入待审核；通过后才会在前台对其他人展示。当前还有
            <span class="ed-admin-pending" id="pendingCount">0</span> 条待审核。
        </p>

        <div class="ed-admin-tools">
            <pe-select id="statusFilter" placeholder="全部状态" clearable style="width: 130px;"></pe-select>
            <pe-input id="keywordInput" placeholder="搜索留言内容" clearable style="width: 200px;"></pe-input>
            <pe-button id="searchBtn" type="primary">查询</pe-button>
            <pe-button id="refreshBtn">刷新</pe-button>
        </div>

        <div class="ed-admin-bulk">
            <span class="ed-bulk-count">已选 <strong id="selectedCount">0</strong> 条</span>
            <pe-button id="batchApproveBtn" type="primary" size="sm" disabled>批量通过</pe-button>
            <pe-button id="batchRevokeBtn" size="sm" disabled>撤销审核</pe-button>
        </div>

        <pe-table id="discussTable" row-key="id" empty-text="暂无留言" selectable></pe-table>

        <div class="ed-admin-pager">
            <pe-pagination
                    id="discussPager"
                    current="1"
                    page-size="30"
                    total="0"
                    show-total
                    show-size-changer
                    show-quick-jumper
            ></pe-pagination>
        </div>
    </pe-card>

    <pe-modal id="rejectModal" title="拒绝留言" width="460px">
        <pe-textarea
                id="rejectNote"
                rows="3"
                maxlength="200"
                placeholder="可填写拒绝原因，留空也可以"
        ></pe-textarea>
        <div slot="footer" class="ed-modal-actions">
            <pe-button id="rejectCancel">取消</pe-button>
            <pe-button id="rejectConfirm" type="primary">确认拒绝</pe-button>
        </div>
    </pe-modal>
{/block}

{block name="masterScript"}
    {literal}
    import initAdmin from './app/Discuss/Styles/js/admin.js';
    Pe.dom.ready(function () {
        layOutInit('home');
        initAdmin();
    });
    {/literal}
{/block}
