{extends file="LayOut"}

{block name="appTitle"}信息修改{/block}

{block name="appContent"}
    <div class="user-page">
        <pe-card title="信息修改">
            <pe-tabs active-key="verify">
                <pe-tab-pane key="verify" label="实名信息">
                    <div class="modify-panel">
                        <div class="verify-tip" id="verifyTip">正在加载…</div>

                        <div id="verifyEdit" hidden>
                            <div class="photo-row">
                                <span class="field-label">照片</span>
                                <pe-thumb id="userPhoto" accept="image/*" style="--pe-thumb-size:120px"></pe-thumb>
                                <p class="field-help">请上传本人免冠证件照，提交后不可修改。</p>
                            </div>
                            <pe-input id="trueName" name="usertruename" label="姓名" required></pe-input>
                            <pe-input id="passport" name="userpassport" label="通行证 ID" disabled></pe-input>
                            <div class="form-actions">
                                <pe-button type="primary" id="verifySubmit">提交审核</pe-button>
                                <pe-button id="verifyReset">重置</pe-button>
                            </div>
                        </div>

                        <div id="verifyReadonly" hidden>
                            <div class="photo-row">
                                <span class="field-label">照片</span>
                                <div class="id-photo-box">
                                    <pe-icon name="user" size="34" color="#9ca3af"></pe-icon>
                                    <img id="photoPreview" class="id-photo-img" alt="证件照" />
                                </div>
                            </div>
                            <pe-input id="trueNameReadonly" label="姓名" disabled></pe-input>
                            <pe-input id="passportReadonly" label="通行证 ID" disabled></pe-input>
                            <div class="form-actions">
                                <pe-button type="danger" id="cancelVerify">撤回申请</pe-button>
                            </div>
                        </div>
                    </div>
                </pe-tab-pane>

                <pe-tab-pane key="profile" label="用户资料">
                    <div class="modify-panel">
                        <pe-radio-group id="genderGroup" label="性别" name="usergender">
                            <pe-radio value="男" label="男"></pe-radio>
                            <pe-radio value="女" label="女"></pe-radio>
                        </pe-radio-group>
                        <div class="form-actions">
                            <pe-button type="primary" id="profileSubmit">保存资料</pe-button>
                            <pe-button id="profileReset">重置</pe-button>
                        </div>
                    </div>
                </pe-tab-pane>

                <pe-tab-pane key="password" label="修改密码">
                    <div class="modify-panel">
                        <pe-input id="oldPassword" type="password" label="原密码" required></pe-input>
                        <pe-input id="newPassword" type="password" label="新密码" required></pe-input>
                        <pe-input id="newPassword2" type="password" label="确认新密码" required></pe-input>
                        <div class="form-actions">
                            <pe-button type="primary" id="passwordSubmit">修改密码</pe-button>
                            <pe-button id="passwordReset">重置</pe-button>
                        </div>
                        <p class="field-help">密码长度不少于 6 位，修改成功后需要重新登录。</p>
                    </div>
                </pe-tab-pane>
            </pe-tabs>
        </pe-card>
    </div>
{/block}

{block name="appScript"}
    Pe.dom.ready(async function () {
        layOutInit();
        const verifyTip = document.getElementById('verifyTip');
        const verifyEdit = document.getElementById('verifyEdit');
        const verifyReadonly = document.getElementById('verifyReadonly');
        const photoEl = document.getElementById('userPhoto');
        const trueNameEl = document.getElementById('trueName');
        const passportEl = document.getElementById('passport');
        const trueNameReadonly = document.getElementById('trueNameReadonly');
        const passportReadonly = document.getElementById('passportReadonly');
        const photoPreview = document.getElementById('photoPreview');
        const cancelVerifyBtn = document.getElementById('cancelVerify');
        const verifySubmit = document.getElementById('verifySubmit');
        const verifyReset = document.getElementById('verifyReset');
        const genderGroup = document.getElementById('genderGroup');
        const profileSubmit = document.getElementById('profileSubmit');
        const profileReset = document.getElementById('profileReset');
        const oldPassword = document.getElementById('oldPassword');
        const newPassword = document.getElementById('newPassword');
        const newPassword2 = document.getElementById('newPassword2');
        const passwordSubmit = document.getElementById('passwordSubmit');
        const passwordReset = document.getElementById('passwordReset');

        let currentUser = {};
        let uploadedPhoto = '';

        const statusMessages = {
            0: '请先完成实名信息后再开始学习。务必正确填写姓名和通行证 ID，此信息将用来填入报名信息和发放证书，提交后将无法更改。',
            1: '您的实名认证申请已提交，请等待审核。审核期间如需修改，可以先撤回申请。',
            2: '您的实名认证申请被拒绝，请核验认证信息后重新提交。',
            3: '您已完成实名认证，如需要修改实名信息，请联系管理员。'
        };

        const fillUser = (user) => {
            currentUser = user || {};
            const status = Number(currentUser.userstatus || 0);
            verifyTip.textContent = statusMessages[status] || '未知状态，请联系管理员。';
            verifyTip.className = 'verify-tip verify-tip-' + status;
            trueNameEl.value = currentUser.usertruename || '';
            passportEl.value = currentUser.userpassport || '';
            trueNameReadonly.value = currentUser.usertruename || '';
            passportReadonly.value = currentUser.userpassport || '';
            photoEl.value = currentUser.userphoto || '';
            uploadedPhoto = currentUser.userphoto || '';
            photoPreview.hidden = !currentUser.userphoto;
            photoPreview.src = currentUser.userphoto || '';
            genderGroup.value = currentUser.usergender || '';
            oldPassword.value = '';
            newPassword.value = '';
            newPassword2.value = '';

            if (status <= 0 || status === 2) {
                verifyEdit.hidden = false;
                verifyReadonly.hidden = true;
            } else {
                verifyEdit.hidden = true;
                verifyReadonly.hidden = false;
                cancelVerifyBtn.hidden = status !== 1;
            }
        };

        const loadData = async () => {
            const user = await request.post('index.php/user/app/index/data', {});
            fillUser(user);
        };

        try {
            await loadData();
        } catch (e) {
            verifyTip.textContent = '资料加载失败，请稍后重试。';
        }

        photoPreview.addEventListener('error', () => {
            photoPreview.hidden = true;
        });

        photoEl.addEventListener('pe-change', (event) => {
            const detail = event.detail || {};
            const value = String(detail.value || '');
            // pe-thumb 自身会上传到 index.php/attach/app/upload，成功后才把 value 换成服务器路径；
            // DataURL 阶段（data: 开头）只是本地预览，忽略即可。
            if (!value) {
                uploadedPhoto = '';
                return;
            }
            if (value.startsWith('data:')) return;
            uploadedPhoto = value;
        });

        photoEl.addEventListener('pe-error', (event) => {
            uploadedPhoto = '';
            Pe.utils.error((event.detail && event.detail.message) || '照片上传失败');
        });

        verifySubmit.addEventListener('pe-click', async () => {
            const usertruename = String(trueNameEl.value || '').trim();
            if (!uploadedPhoto) {
                Pe.utils.error('请先上传证件照');
                return;
            }
            if (!usertruename) {
                Pe.utils.error('请填写姓名');
                return;
            }
            try {
                await request.post('index.php/user/app/index/verify', {
                    userphoto: uploadedPhoto,
                    usertruename,
                    userpassport: currentUser.userpassport
                });
                Pe.utils.success('实名信息已提交，请等待审核');
                await loadData();
            } catch (e) {
            }
        });

        verifyReset.addEventListener('pe-click', async () => {
            try {
                await loadData();
            } catch (e) {
            }
        });

        cancelVerifyBtn.addEventListener('pe-click', async () => {
            const ok = await Pe.utils.confirm({
                title: '撤回实名申请',
                content: '确定要撤回已提交的实名认证申请吗？',
                okText: '撤回申请',
                okType: 'danger'
            });
            if (!ok) return;
            try {
                await request.post('index.php/user/app/index/cancelverify', {});
                Pe.utils.success('已撤回实名申请');
                await loadData();
            } catch (e) {
            }
        });

        profileSubmit.addEventListener('pe-click', async () => {
            try {
                await request.post('index.php/user/app/index/profile', {
                    usergender: genderGroup.value || ''
                });
                Pe.utils.success('资料已保存');
                await loadData();
            } catch (e) {
            }
        });

        profileReset.addEventListener('pe-click', async () => {
            genderGroup.value = currentUser.usergender || '';
        });

        passwordSubmit.addEventListener('pe-click', async () => {
            const oldValue = String(oldPassword.value || '');
            const newValue = String(newPassword.value || '');
            const newValue2 = String(newPassword2.value || '');
            if (!oldValue || !newValue || !newValue2) {
                Pe.utils.error('请完整填写密码');
                return;
            }
            if (newValue !== newValue2) {
                Pe.utils.error('两次输入的新密码不一致');
                return;
            }
            try {
                await request.post('index.php/user/app/index/password', {
                    oldpassword: oldValue,
                    newpassword: newValue,
                    newpassword2: newValue2
                });
                Pe.utils.success('密码修改成功，请重新登录');
                setTimeout(() => {
                    window.location.href = 'index.php/user/app/login';
                }, 800);
            } catch (e) {
            }
        });

        passwordReset.addEventListener('pe-click', () => {
            oldPassword.value = '';
            newPassword.value = '';
            newPassword2.value = '';
        });
    });
{/block}
