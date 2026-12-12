import peRequest from '../../../../resources/components/core/pe-request.js';

/**
 * 课后练习讨论（PC）
 *
 * 答案区只保留入口，讨论列表、审核状态和发布表单放在右侧抽屉。
 * 服务端负责校验“已提交本题答案”，前端只做展示与提交。
 */
const SLOT_NAME = 'exercise.answer.after';
const DEFAULT_API = 'index.php/discuss/app/discuss';
const DEFAULT_VISIBLE = 3;

let drawer = null;
let drawerRefs = null;
let activeSlot = null;
let activeContext = null;
let previousFocus = null;

const notify = function (type, message) {
    if (window.Pe?.utils?.[type]) {
        window.Pe.utils[type](message);
    } else {
        console[type === 'error' ? 'error' : 'log'](message);
    }
};

const countChars = function (text) {
    return Array.from(String(text || '')).length;
};

const getSlot = function () {
    const slots = Array.from(document.querySelectorAll('[data-plugin-slot="' + SLOT_NAME + '"]'));
    return slots.find(function (slot) {
        const area = slot.closest('.question-area');
        return area && !area.classList.contains('hidden');
    }) || slots[0];
};

const getSlotByQuestion = function (questionId) {
    return Array.from(document.querySelectorAll('[data-plugin-slot="' + SLOT_NAME + '"]'))
        .find(function (slot) {
            return Number(slot.dataset.questionId) === Number(questionId);
        });
};

const readContext = function (slot) {
    return {
        basicId: Number(slot.dataset.basicId || 0),
        pointId: Number(slot.dataset.pointId || 0),
        questionId: Number(slot.dataset.questionId || 0),
        apiBase: slot.dataset.apiBase || DEFAULT_API,
        maxLength: Math.max(1, Number(slot.dataset.maxLength || 500)),
        mine: [],
    };
};

const syncAttempts = function (slot, attempts) {
    const value = Number(attempts) || 0;
    slot.dataset.attempts = String(value);
    const area = slot.closest('.answer-section');
    if (area) area.dataset.attempts = String(value);
};

const renderLocked = function (slot) {
    slot.innerHTML = ''
        + '<section class="discuss discuss-locked">'
        + '  <div class="discuss-locked-title">同学怎么说</div>'
        + '  <p>先提交本题答案，提交后即可查看同学讨论并参与留言。</p>'
        + '</section>';
    slot.dataset.discussMounted = 'locked';
};

const renderEntry = function (slot, context) {
    slot.innerHTML = ''
        + '<section class="discuss" data-discuss-root>'
        + '  <button type="button" class="discuss-entry" data-discuss-entry'
        + '    aria-expanded="false" aria-haspopup="dialog">'
        + '    <span class="discuss-entry-title">同学怎么说</span>'
        + '    <span class="discuss-entry-count" data-discuss-count>0</span>'
        + '    <span class="discuss-entry-arrow" aria-hidden="true"></span>'
        + '  </button>'
        + '</section>';

    slot.__discussRefs = {
        entry: slot.querySelector('[data-discuss-entry]'),
        count: slot.querySelector('[data-discuss-count]'),
    };
    slot.__discussState = {
        items: [],
        total: 0,
        page: 1,
        hasMore: false,
        expanded: false,
        replyTo: 0,
        replyToName: '',
        loading: false,
        loaded: false,
        error: '',
        maxLength: context.maxLength,
        draft: '',
    };

    slot.__discussRefs.entry.addEventListener('click', function () {
        openDrawer(slot, context);
    });
};

const ensureDrawer = function () {
    if (drawer && document.body.contains(drawer)) return;

    drawer = document.createElement('pe-drawer');
    drawer.id = 'discussDrawer';
    drawer.className = 'discuss-drawer-host';
    drawer.title = '同学怎么说';
    drawer.placement = 'right';
    drawer.width = 'min(480px, calc(100vw - 32px))';
    drawer.maskClosable = true;
    drawer.open = false;
    drawer.innerHTML = ''
        + '<div class="discuss-drawer-body">'
        + '  <p class="discuss-drawer-subtitle" data-discuss-subtitle>本题讨论 · 留言审核通过后展示</p>'
        + '  <div class="discuss-list" data-discuss-list></div>'
        + '  <div class="discuss-empty" data-discuss-empty hidden>还没有同学留言，来当第一个分享思路的人。</div>'
        + '  <div class="discuss-more-wrap" data-discuss-more-wrap hidden>'
        + '    <pe-button size="sm" data-discuss-more>展开更多讨论</pe-button>'
        + '  </div>'
        + '  <div class="discuss-mine" data-discuss-mine hidden></div>'
        + '</div>'
        + '<form slot="footer" class="discuss-drawer-form" data-discuss-form>'
        + '  <div class="discuss-reply-chip" data-discuss-reply-chip hidden>'
        + '    <span data-discuss-reply-text></span>'
        + '    <button type="button" class="discuss-text-btn" data-discuss-cancel-reply>取消回复</button>'
        + '  </div>'
        + '  <pe-textarea data-discuss-text rows="4" maxlength="500"'
        + '    placeholder="说说你的思路，留言审核通过后展示"></pe-textarea>'
        + '  <div class="discuss-form-foot">'
        + '    <span class="discuss-hint" data-discuss-hint>留言提交后需审核通过才会对其他人展示</span>'
        + '    <pe-button type="primary" data-discuss-submit>发布</pe-button>'
        + '  </div>'
        + '</form>';
    document.body.appendChild(drawer);

    drawerRefs = {
        subtitle: drawer.querySelector('[data-discuss-subtitle]'),
        list: drawer.querySelector('[data-discuss-list]'),
        empty: drawer.querySelector('[data-discuss-empty]'),
        moreWrap: drawer.querySelector('[data-discuss-more-wrap]'),
        more: drawer.querySelector('[data-discuss-more]'),
        mine: drawer.querySelector('[data-discuss-mine]'),
        form: drawer.querySelector('[data-discuss-form]'),
        replyChip: drawer.querySelector('[data-discuss-reply-chip]'),
        replyText: drawer.querySelector('[data-discuss-reply-text]'),
        cancelReply: drawer.querySelector('[data-discuss-cancel-reply]'),
        text: drawer.querySelector('[data-discuss-text]'),
        hint: drawer.querySelector('[data-discuss-hint]'),
        submit: drawer.querySelector('[data-discuss-submit]'),
    };

    drawer.addEventListener('pe-close', finishClose);

    drawerRefs.form.addEventListener('submit', function (event) {
        event.preventDefault();
        if (activeSlot) submitPost(activeSlot, activeContext);
    });

    drawerRefs.submit.addEventListener('pe-click', function (event) {
        event.preventDefault();
        if (activeSlot) submitPost(activeSlot, activeContext);
    });

    drawerRefs.text.addEventListener('pe-input', function () {
        if (!activeSlot) return;
        drawerRefs.hint.textContent = stateHint(activeSlot, countChars(drawerRefs.text.value));
    });

    drawerRefs.more.addEventListener('pe-click', function () {
        if (!activeSlot) return;
        const state = activeSlot.__discussState;
        if (!state) return;
        if (!state.expanded && state.items.length > DEFAULT_VISIBLE) {
            state.expanded = true;
            renderList(activeSlot, activeContext);
            return;
        }
        if (state.hasMore) loadMore(activeSlot, activeContext);
    });

    drawerRefs.cancelReply.addEventListener('click', function () {
        if (!activeSlot) return;
        setReplyTarget(activeSlot, activeContext, 0, '', true);
    });

    drawer.addEventListener('keydown', function (event) {
        if (event.key !== 'Tab') return;
        const close = drawer.shadowRoot && drawer.shadowRoot.querySelector('.pe-drawer-close');
        const lightFocusable = Array.from(drawer.querySelectorAll(
            'pe-button:not([disabled]), pe-textarea:not([disabled]), button:not([disabled]), [href]'
        )).filter(function (element) {
            return element.offsetParent !== null;
        });
        if (!lightFocusable.length && !close) return;
        const first = close || lightFocusable[0];
        const last = lightFocusable[lightFocusable.length - 1] || close;
        const active = (drawer.shadowRoot && drawer.shadowRoot.activeElement) || document.activeElement;
        if (event.shiftKey && active === first) {
            event.preventDefault();
            last.focus();
        } else if (!event.shiftKey && active === last) {
            event.preventDefault();
            first.focus();
        } else if (!event.shiftKey && active === close && lightFocusable[0]) {
            event.preventDefault();
            lightFocusable[0].focus();
        } else if (event.shiftKey && active === lightFocusable[0] && close) {
            event.preventDefault();
            close.focus();
        }
    });

    document.addEventListener('keydown', function (event) {
        if (event.key === 'Escape' && drawer && drawer.open) {
            closeDrawer();
        }
    });
};

const finishClose = function () {
    const slot = activeSlot;
    if (!slot && !previousFocus) return;

    if (slot && slot.__discussState && drawerRefs) {
        slot.__discussState.draft = drawerRefs.text.value;
        slot.__discussState.replyTo = 0;
        slot.__discussState.replyToName = '';
    }
    if (slot) {
        const entry = slot.querySelector('[data-discuss-entry]');
        if (entry) entry.setAttribute('aria-expanded', 'false');
    }

    const focusTarget = previousFocus;
    activeSlot = null;
    activeContext = null;
    previousFocus = null;

    if (focusTarget && focusTarget.isConnected) {
        window.setTimeout(function () {
            focusTarget.focus({preventScroll: true});
        }, 0);
    }
};

const openDrawer = function (slot, context) {
    ensureDrawer();

    if (activeSlot && activeSlot !== slot && activeSlot.__discussState) {
        activeSlot.__discussState.draft = drawerRefs.text.value;
    }

    activeSlot = slot;
    activeContext = context;
    previousFocus = slot.querySelector('[data-discuss-entry]');

    const entry = slot.querySelector('[data-discuss-entry]');
    if (entry) entry.setAttribute('aria-expanded', 'true');

    const state = slot.__discussState;
    const isSwitching = !state.lastOpenedSlot || state.lastOpenedSlot !== slot;
    state.lastOpenedSlot = slot;
    if (isSwitching) {
        state.replyTo = 0;
        state.replyToName = '';
    }

    drawer.open = true;

    drawerRefs.subtitle.textContent = '本题讨论 · 留言审核通过后展示';
    drawerRefs.text.maxlength = state.maxLength;
    drawerRefs.text.value = state.draft || '';
    setReplyTarget(slot, context, state.replyTo || 0, state.replyToName || '', false);

    renderList(slot, context);
    renderMine(slot, context);

    if (!state.loaded) {
        load(slot, context, {showLoading: true});
    }

    window.setTimeout(function () {
        drawerRefs.text.focus({preventScroll: true});
    }, 30);
};

const closeDrawer = function () {
    if (!drawer || !drawer.open) return;
    drawer.open = false;
    finishClose();
};

const stateHint = function (slot) {
    const state = slot.__discussState;
    if (!state) return '';
    if (state.replyTo > 0) {
        return '正在回复 @' + (state.replyToName || ('#' + state.replyTo)) + ' · 审核通过后展示';
    }
    return '留言提交后需审核通过才会对其他人展示';
};

const setReplyTarget = function (slot, context, parentId, parentName, focus) {
    const state = slot.__discussState;
    if (!state) return;
    state.replyTo = Number(parentId) || 0;
    state.replyToName = String(parentName || '');

    if (activeSlot !== slot || !drawerRefs) return;

    drawerRefs.replyChip.hidden = state.replyTo <= 0;
    drawerRefs.replyText.textContent = state.replyTo > 0
        ? '正在回复 @' + (state.replyToName || ('#' + state.replyTo))
        : '';
    drawerRefs.text.placeholder = state.replyTo > 0
        ? '回复 @' + (state.replyToName || ('#' + state.replyTo)) + '，说说你的看法'
        : '说说你的思路，留言审核通过后展示';
    drawerRefs.submit.textContent = state.replyTo > 0 ? '发布回复' : '发布';
    drawerRefs.hint.textContent = stateHint(slot, countChars(drawerRefs.text.value));
    if (focus) drawerRefs.text.focus({preventScroll: true});
};

const userInitial = function (name) {
    const text = String(name || '同学').trim();
    return text ? text.slice(0, 1).toUpperCase() : '同';
};

const makeAvatar = function (item) {
    const avatar = document.createElement('span');
    avatar.className = 'discuss-avatar';
    if (item.userphoto) {
        const img = document.createElement('img');
        img.src = item.userphoto;
        img.alt = '';
        img.loading = 'lazy';
        img.addEventListener('error', function () {
            img.remove();
            avatar.textContent = userInitial(item.username);
        });
        avatar.appendChild(img);
    } else {
        avatar.textContent = userInitial(item.username);
    }
    return avatar;
};

const makeReply = function (reply) {
    const row = document.createElement('div');
    row.className = 'discuss-reply';
    row.appendChild(makeAvatar(reply));
    const main = document.createElement('div');
    main.className = 'discuss-reply-main';
    const meta = document.createElement('div');
    meta.className = 'discuss-meta';
    const name = document.createElement('span');
    name.className = 'discuss-author';
    name.textContent = reply.username || '同学';
    const time = document.createElement('span');
    time.className = 'discuss-time';
    time.textContent = reply.time || '';
    meta.appendChild(name);
    meta.appendChild(time);
    const content = document.createElement('div');
    content.className = 'discuss-content';
    content.textContent = reply.content || '';
    main.appendChild(meta);
    main.appendChild(content);
    row.appendChild(main);
    return row;
};

const makePost = function (slot, context, item) {
    const article = document.createElement('article');
    article.className = 'discuss-post';

    const head = document.createElement('div');
    head.className = 'discuss-head';
    head.appendChild(makeAvatar(item));
    const headMain = document.createElement('div');
    headMain.className = 'discuss-head-main';
    const meta = document.createElement('div');
    meta.className = 'discuss-meta';
    const name = document.createElement('span');
    name.className = 'discuss-author';
    name.textContent = item.username || '同学';
    const time = document.createElement('span');
    time.className = 'discuss-time';
    time.textContent = item.time || '';
    meta.appendChild(name);
    meta.appendChild(time);
    const content = document.createElement('div');
    content.className = 'discuss-content';
    content.textContent = item.content || '';
    headMain.appendChild(meta);
    headMain.appendChild(content);
    head.appendChild(headMain);

    const foot = document.createElement('div');
    foot.className = 'discuss-post-foot';
    const replyBtn = document.createElement('button');
    replyBtn.type = 'button';
    replyBtn.className = 'discuss-reply-btn';
    replyBtn.textContent = '回复';
    replyBtn.addEventListener('click', function () {
        setReplyTarget(slot, context, item.id, item.username, true);
    });
    foot.appendChild(replyBtn);

    const replies = Array.isArray(item.replies) ? item.replies : [];
    if (replies.length > 0) {
        const wrap = document.createElement('div');
        wrap.className = 'discuss-replies';
        replies.forEach(function (reply) {
            wrap.appendChild(makeReply(reply));
        });
        article.appendChild(head);
        article.appendChild(wrap);
    } else {
        article.appendChild(head);
    }
    article.appendChild(foot);
    return article;
};

const renderMine = function (slot, context) {
    if (!drawerRefs || activeSlot !== slot) return;
    const mine = Array.isArray(context.mine) ? context.mine : [];
    drawerRefs.mine.innerHTML = '';
    drawerRefs.mine.hidden = mine.length === 0;
    if (!mine.length) return;

    const title = document.createElement('div');
    title.className = 'discuss-mine-title';
    title.textContent = '我的留言（仅自己可见审核状态）';
    drawerRefs.mine.appendChild(title);

    mine.forEach(function (item) {
        const row = document.createElement('div');
        row.className = 'discuss-mine-item';
        const top = document.createElement('div');
        top.className = 'discuss-mine-top';
        const tag = document.createElement('span');
        tag.className = 'discuss-status discuss-status-' + Number(item.status);
        tag.textContent = item.statusText || (Number(item.status) === 2 ? '未通过' : '审核中');
        const time = document.createElement('span');
        time.className = 'discuss-time';
        time.textContent = item.time || '';
        top.appendChild(tag);
        top.appendChild(time);
        const content = document.createElement('div');
        content.className = 'discuss-content';
        content.textContent = item.content || '';
        const note = document.createElement('div');
        note.className = 'discuss-audit-note';
        note.textContent = item.auditNote ? '审核备注：' + item.auditNote : '';
        note.hidden = !item.auditNote;
        const actions = document.createElement('div');
        actions.className = 'discuss-mine-actions';
        const del = document.createElement('button');
        del.type = 'button';
        del.className = 'discuss-text-btn';
        del.textContent = '删除';
        del.addEventListener('click', function () {
            deletePost(slot, context, item.id);
        });
        actions.appendChild(del);
        row.appendChild(top);
        row.appendChild(content);
        row.appendChild(note);
        row.appendChild(actions);
        drawerRefs.mine.appendChild(row);
    });
};

const renderList = function (slot, context) {
    if (!drawerRefs || activeSlot !== slot) return;
    const state = slot.__discussState;
    const items = state.items || [];
    drawerRefs.list.innerHTML = '';

    if (state.loading && !items.length) {
        drawerRefs.list.innerHTML = '<div class="discuss-loading">正在加载讨论…</div>';
        drawerRefs.empty.hidden = true;
        drawerRefs.moreWrap.hidden = true;
        return;
    }

    const visible = state.expanded ? items : items.slice(0, DEFAULT_VISIBLE);
    visible.forEach(function (item) {
        drawerRefs.list.appendChild(makePost(slot, context, item));
    });

    const emptyText = state.error || '还没有同学留言，来当第一个分享思路的人。';
    drawerRefs.empty.textContent = emptyText;
    drawerRefs.empty.hidden = visible.length > 0;
    const canExpand = !state.expanded && items.length > DEFAULT_VISIBLE;
    const canLoadMore = state.expanded && state.hasMore;
    drawerRefs.moreWrap.hidden = !(canExpand || canLoadMore);
    drawerRefs.more.textContent = canExpand ? '展开更多讨论' : '加载更多';
    drawerRefs.more.disabled = state.loading;
};

const load = async function (slot, context, options) {
    const state = slot.__discussState;
    if (!state || state.loading) return;
    state.loading = true;
    state.error = '';
    const opts = options || {};
    const isActive = activeSlot === slot;

    if (isActive && drawerRefs && opts.showLoading && !state.items.length) {
        drawerRefs.list.innerHTML = '<div class="discuss-loading">正在加载讨论…</div>';
        drawerRefs.empty.hidden = true;
        drawerRefs.moreWrap.hidden = true;
    }

    try {
        const data = await peRequest.post(context.apiBase + '/list', {
            basicId: context.basicId,
            pointId: context.pointId,
            questionId: context.questionId,
            page: 1,
            limit: 30,
        });
        state.items = Array.isArray(data.items) ? data.items : [];
        state.total = Number(data.total || 0);
        state.page = Number(data.page || 1);
        state.hasMore = Boolean(data.hasMore);
        state.expanded = false;
        state.loaded = true;
        context.mine = Array.isArray(data.mine) ? data.mine : [];
        const count = slot.querySelector('[data-discuss-count]');
        if (count) count.textContent = String(state.total);
    } catch (e) {
        state.loaded = false;
        state.error = e.message || '讨论加载失败，请稍后再试';
        if (!opts.silent) notify('error', state.error);
    } finally {
        state.loading = false;
        if (activeSlot === slot) {
            renderList(slot, context);
            renderMine(slot, context);
        }
    }
};

const loadMore = async function (slot, context) {
    const state = slot.__discussState;
    if (!state || state.loading || !state.hasMore) return;
    state.loading = true;
    try {
        const data = await peRequest.post(context.apiBase + '/list', {
            basicId: context.basicId,
            pointId: context.pointId,
            questionId: context.questionId,
            page: state.page + 1,
            limit: 30,
        });
        state.items = state.items.concat(Array.isArray(data.items) ? data.items : []);
        state.total = Number(data.total || state.total);
        state.page = Number(data.page || state.page);
        state.hasMore = Boolean(data.hasMore);
        state.expanded = true;
        context.mine = Array.isArray(data.mine) ? data.mine : context.mine;
    } catch (e) {
        notify('error', e.message || '加载更多失败');
    } finally {
        state.loading = false;
        if (activeSlot === slot) {
            renderList(slot, context);
            renderMine(slot, context);
        }
    }
};

const submitPost = async function (slot, context) {
    if (!drawerRefs || activeSlot !== slot) return;
    const state = slot.__discussState;
    const content = drawerRefs.text.value.trim();
    const length = countChars(content);
    if (!content) {
        notify('error', '请先写点内容');
        drawerRefs.text.focus();
        return;
    }
    if (length > state.maxLength) {
        notify('error', '留言不能超过 ' + state.maxLength + ' 字');
        return;
    }
    drawerRefs.submit.disabled = true;
    try {
        await peRequest.post(context.apiBase + '/create', {
            basicId: context.basicId,
            pointId: context.pointId,
            questionId: context.questionId,
            content: content,
            parentId: state.replyTo,
        });
        drawerRefs.text.value = '';
        state.draft = '';
        setReplyTarget(slot, context, 0, '', false);
        drawerRefs.hint.textContent = stateHint(slot, 0);
        notify('success', '留言已提交，审核通过后展示');
        await load(slot, context, {showLoading: false});
    } catch (e) {
        notify('error', e.message || '留言提交失败');
    } finally {
        drawerRefs.submit.disabled = false;
    }
};

const deletePost = async function (slot, context, postId) {
    const ok = window.Pe?.utils?.confirm
        ? await window.Pe.utils.confirm({
            title: '删除留言',
            content: '确定删除这条留言吗？',
            okType: 'danger',
        })
        : window.confirm('确定删除这条留言吗？');
    if (!ok) return;
    try {
        await peRequest.post(context.apiBase + '/delete', {
            basicId: context.basicId,
            questionId: context.questionId,
            postId: postId,
        });
        notify('success', '留言已删除');
        await load(slot, context, {showLoading: false});
    } catch (e) {
        notify('error', e.message || '删除失败');
    }
};

const mount = function (force, targetSlot) {
    const slot = targetSlot || getSlot();
    if (!slot) return;
    const context = readContext(slot);
    if (!context.basicId || !context.pointId || !context.questionId) return;

    const area = slot.closest('.answer-section');
    const attempts = Number((area && area.dataset.attempts) || slot.dataset.attempts || 0);
    if (attempts <= 0) {
        if (force || slot.dataset.discussMounted !== 'locked') {
            renderLocked(slot);
        }
        return;
    }

    if (!force && slot.dataset.discussMounted === '1') return;
    if (activeSlot === slot) closeDrawer();
    slot.dataset.discussMounted = '1';
    renderEntry(slot, context);
    load(slot, context, {silent: true});
};

const watchAnswerSection = function () {
    const slots = Array.from(document.querySelectorAll('[data-plugin-slot="' + SLOT_NAME + '"]'));
    slots.forEach(function (slot) {
        const area = slot.closest('.answer-section');
        if (!area) return;
        const observer = new MutationObserver(function () {
            if (area.classList.contains('show')) {
                mount(false, slot);
            } else if (activeSlot === slot) {
                closeDrawer();
            }
        });
        observer.observe(area, {attributes: true, attributeFilter: ['class']});
    });
};

const watchQuestionSwitch = function () {
    const areas = Array.from(document.querySelectorAll('.question-area'));
    areas.forEach(function (area) {
        const observer = new MutationObserver(function () {
            if (area.classList.contains('hidden') && activeSlot && activeSlot.closest('.question-area') === area) {
                closeDrawer();
            }
        });
        observer.observe(area, {attributes: true, attributeFilter: ['class']});
    });
};

document.addEventListener('exercise:answer-submitted', function (event) {
    const detail = event.detail || {};
    const slot = getSlotByQuestion(detail.questionId) || getSlot();
    if (!slot) return;
    if (Number(detail.basicId) !== Number(slot.dataset.basicId)
        || Number(detail.pointId) !== Number(slot.dataset.pointId)
        || Number(detail.questionId) !== Number(slot.dataset.questionId)) {
        return;
    }
    syncAttempts(slot, detail.attempts);
    mount(true, slot);
});

const boot = function () {
    mount(false);
    watchAnswerSection();
    watchQuestionSwitch();
};

if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot, {once: true});
} else {
    boot();
}
