import {html} from 'lit';
import peRequest from '../../../../resources/components/core/pe-request.js';

/**
 * 课后练习讨论后台审核页。
 *
 * 资源位于插件目录内，数据接口与审核规则仍由插件控制器负责。
 */
export default function initAdmin() {
    const statusFilter = document.getElementById('statusFilter');
    const keywordInput = document.getElementById('keywordInput');
    const searchBtn = document.getElementById('searchBtn');
    const refreshBtn = document.getElementById('refreshBtn');
    const pendingCount = document.getElementById('pendingCount');
    const table = document.getElementById('discussTable');
    const pager = document.getElementById('discussPager');
    const rejectModal = document.getElementById('rejectModal');
    const rejectNote = document.getElementById('rejectNote');
    const rejectCancel = document.getElementById('rejectCancel');
    const rejectConfirm = document.getElementById('rejectConfirm');
    const selectedCount = document.getElementById('selectedCount');
    const batchApproveBtn = document.getElementById('batchApproveBtn');
    const batchRevokeBtn = document.getElementById('batchRevokeBtn');

    if (!table || !pager) return;

    let page = 1;
    let limit = 30;
    let rejectTarget = 0;
    let selectedRows = [];
    let bulkBusy = false;

    statusFilter.options = [
        {label: '全部状态', value: ''},
        {label: '审核中', value: '0'},
        {label: '已通过', value: '1'},
        {label: '未通过', value: '2'},
    ];
    statusFilter.value = '';

    const statusMeta = function (row) {
        const status = Number(row.status);
        const typeMap = {0: 'warning', 1: 'success', 2: 'danger', 3: ''};
        const textMap = {0: '审核中', 1: '已通过', 2: '未通过', 3: '已删除'};
        return {
            type: typeMap[status] ?? 'warning',
            text: row.statusText || textMap[status] || '审核中',
        };
    };

    const updateBulkBar = function () {
        const selectedPending = selectedRows.filter((row) => Number(row.status) === 0).length;
        const selectedRevocable = selectedRows.filter((row) => {
            const status = Number(row.status);
            return status === 1 || status === 2;
        }).length;

        selectedCount.textContent = String(selectedRows.length);
        batchApproveBtn.disabled = bulkBusy || selectedPending === 0;
        batchRevokeBtn.disabled = bulkBusy || selectedRevocable === 0;
    };

    const clearSelection = function () {
        selectedRows = [];
        if (typeof table.clearSelection === 'function') {
            table.clearSelection();
        }
        updateBulkBar();
    };

    const load = async function () {
        clearSelection();
        table.loading = true;
        try {
            const data = await peRequest.post('index.php/discuss/master/index/data', {
                status: statusFilter.value || '',
                keyword: String(keywordInput.value || '').trim(),
                page: page,
                limit: limit,
            });
            table.data = Array.isArray(data.items) ? data.items : [];
            table.loading = false;
            pendingCount.textContent = String(data.pending || 0);
            pager.current = Number(data.page || 1);
            pager.pageSize = Number(data.limit || limit);
            pager.total = Number(data.total || 0);
            updateBulkBar();
        } catch (e) {
            table.loading = false;
            Pe.utils.error(e.message || '加载失败');
        }
    };

    const audit = async function (postId, action, note) {
        try {
            const data = await peRequest.post('index.php/discuss/master/index/audit', {
                postId: postId,
                action: action,
                note: note || '',
            });
            Pe.utils.success(data?.message || (action === 1 ? '已通过审核' : action === 2 ? '已拒绝' : '已撤销审核'));
            await load();
        } catch (e) {
            Pe.utils.error(e.message || '审核失败');
        }
    };

    const confirmApprove = async function (postId) {
        const ok = await Pe.utils.confirm({
            title: '通过留言',
            content: '通过后这条留言会立即在前台展示，确定通过吗？',
            okText: '确认通过',
            okType: 'primary',
        });
        if (!ok) return;
        await audit(postId, 1, '');
    };

    const confirmRevoke = async function (postId) {
        const ok = await Pe.utils.confirm({
            title: '撤销审核',
            content: '撤销后这条留言会回到审核中，并立即从前台隐藏。',
            okText: '确认撤销',
            okType: 'danger',
        });
        if (!ok) return;
        await audit(postId, 3, '');
    };

    const openReject = function (postId) {
        rejectTarget = postId;
        rejectNote.value = '';
        rejectModal.open = true;
        window.setTimeout(function () {
            rejectNote.focus();
        }, 80);
    };

    const closeReject = function () {
        rejectModal.open = false;
        rejectTarget = 0;
        rejectNote.value = '';
    };

    const confirmReject = function () {
        if (!rejectTarget) return;
        const postId = rejectTarget;
        const note = String(rejectNote.value || '').trim();
        closeReject();
        audit(postId, 2, note);
    };

    const runBatch = async function (action, triggerButton) {
        const eligibleCount = selectedRows.filter((row) => {
            const status = Number(row.status);
            return action === 1 ? status === 0 : (status === 1 || status === 2);
        }).length;
        if (!eligibleCount) {
            Pe.utils.error(action === 1 ? '选中的留言中没有待审核记录' : '选中的留言中没有可撤销记录');
            return;
        }

        const ok = await Pe.utils.confirm({
            title: action === 1 ? '批量通过留言' : '批量撤销审核',
            content: action === 1
                ? `已选 ${selectedRows.length} 条，其中 ${eligibleCount} 条可批量通过。通过后会立即在前台展示，状态不符的记录将自动跳过。`
                : `已选 ${selectedRows.length} 条，其中 ${eligibleCount} 条可撤销。撤销后会回到审核中并立即从前台隐藏，状态不符的记录将自动跳过。`,
            okText: action === 1 ? '确认批量通过' : '确认批量撤销',
            okType: action === 1 ? 'primary' : 'danger',
        });
        if (!ok) return;

        bulkBusy = true;
        triggerButton.loading = true;
        updateBulkBar();

        try {
            const data = await peRequest.post('index.php/discuss/master/index/batchaudit', {
                postIds: selectedRows.map((row) => Number(row.id)),
                action: action,
            });
            Pe.utils.success(data?.message || (action === 1 ? '批量通过完成' : '批量撤销完成'));
            await load();
        } catch (e) {
            Pe.utils.error(e.message || '批量审核失败');
        } finally {
            triggerButton.loading = false;
            bulkBusy = false;
            updateBulkBar();
        }
    };

    const columns = [
        {
            key: 'status',
            title: '状态',
            width: '110px',
            render: (value, row) => {
                const meta = statusMeta(row);
                return html`
                    <pe-tag type=${meta.type}>${meta.text}</pe-tag>
                    ${Number(row.parentId) > 0
                        ? html`<div style="margin-top:4px;color:#9ca3af;font-size:12px;">回复 #${row.parentId}</div>`
                        : ''}
                `;
            },
        },
        {
            key: 'question',
            title: '题目',
            width: '300px',
            render: (value, row) => html`
                <div style="max-width:260px;color:#6b7280;line-height:1.5;">${row.question || ('题目 #' + row.questionId)}</div>
            `,
        },
        {
            key: 'username',
            title: '用户',
            width: '90px',
            render: (value, row) => row.username || '同学',
        },
        {
            key: 'content',
            title: '留言内容',
            render: (value, row) => html`<div style="max-width:360px;color:#374151;line-height:1.6;white-space:pre-wrap;word-break:break-word;">${row.content || ''}</div>`,
        },
        {
            key: 'time',
            title: '时间',
            width: '160px',
            render: (value, row) => html`
                <div>${row.time || ''}</div>
                ${row.auditNote
                    ? html`<div style="margin-top:4px;color:#9ca3af;font-size:12px;">审核备注：${row.auditNote}</div>`
                    : ''}
            `,
        },
        {
            title: '操作',
            width: '100px',
            render: (value, row) => {
                const status = Number(row.status);
                if (status === 0) {
                    return html`
                        <div style="display:flex;align-items:center;gap:6px;flex-wrap:wrap;">
                            <pe-button type="primary" size="sm" @click=${() => confirmApprove(row.id)}>通过</pe-button>
                            <pe-button type="danger" size="sm" @click=${() => openReject(row.id)}>拒绝</pe-button>
                        </div>
                    `;
                }
                if (status === 1 || status === 2) {
                    return html`
                        <pe-button size="sm" @click=${() => confirmRevoke(row.id)}>撤销</pe-button>
                    `;
                }
                return '—';
            },
        },
    ];

    table.columns = columns;

    table.addEventListener('pe-select', function (event) {
        selectedRows = Array.isArray(event.detail?.selectedRows) ? event.detail.selectedRows : [];
        updateBulkBar();
    });

    searchBtn.addEventListener('click', function () {
        page = 1;
        load();
    });

    refreshBtn.addEventListener('click', load);

    statusFilter.addEventListener('pe-change', function () {
        page = 1;
        load();
    });

    keywordInput.addEventListener('keydown', function (event) {
        if (event.key === 'Enter') {
            page = 1;
            load();
        }
    });

    pager.addEventListener('pe-change', function (event) {
        page = Number(event.detail?.current || 1);
        limit = Number(event.detail?.pageSize || limit);
        load();
    });

    batchApproveBtn.addEventListener('pe-click', function () {
        if (bulkBusy) return;
        runBatch(1, batchApproveBtn);
    });

    batchRevokeBtn.addEventListener('pe-click', function () {
        if (bulkBusy) return;
        runBatch(3, batchRevokeBtn);
    });

    rejectCancel.addEventListener('click', closeReject);
    rejectConfirm.addEventListener('click', confirmReject);
    rejectModal.addEventListener('pe-close', function () {
        rejectTarget = 0;
        rejectNote.value = '';
    });

    updateBulkBar();
    load();
}
