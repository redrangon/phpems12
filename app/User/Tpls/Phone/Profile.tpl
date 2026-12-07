{extends file="LayOut"}

{block name="appTitle"}信息修改{/block}

{block name="appContent"}
    <pe-phone-tabs id="profileTabs" class="profile-tabs" type="capsule" align="center" active-key="verify">
        <pe-phone-tab-pane key="verify" label="实名信息" class="profile-tab-pane">
            <pe-card title="实名信息">
                <p class="verify-tip" id="verifyTip">正在加载…</p>
                <div id="verifyEdit" hidden>
                    <pe-form id="verifyForm" class="user-form">
                        <div class="photo-field">
                            <div class="photo-preview" id="photoPreview"><span>证件照</span></div>
                            <div class="photo-actions">
                                <label class="file-button">上传证件照<input id="photoFile" type="file" accept="image/*" /></label>
                                <span class="photo-help">请上传本人免冠证件照，提交后不可修改。</span>
                            </div>
                        </div>
                        <pe-input id="trueName" name="usertruename" label="姓名" placeholder="请输入真实姓名"
                                  required rules="required"
                        ></pe-input>
                        <pe-input id="passport" name="userpassport" label="通行证 ID" disabled></pe-input>
                        <div class="form-actions">
                            <button class="btn-primary" id="verifySubmit" type="button">提交审核</button>
                            <button class="btn-secondary" id="verifyReset" type="button">重置</button>
                        </div>
                    </pe-form>
                </div>

                <div id="verifyReadonly" hidden>
                    <div class="photo-field">
                        <div class="photo-preview" id="photoReadonly"><span>证件照</span></div>
                        <div class="photo-actions">
                            <span class="photo-help" id="readonlyHelp">实名信息已提交，暂不可修改。</span>
                        </div>
                    </div>
                    <div class="readonly-row">
                        <div class="readonly-label">姓名</div>
                        <div class="readonly-value" id="trueNameReadonly">—</div>
                    </div>
                    <div class="readonly-row">
                        <div class="readonly-label">通行证 ID</div>
                        <div class="readonly-value" id="passportReadonly">—</div>
                    </div>
                    <button class="btn-secondary" id="cancelVerify" type="button" hidden>撤回申请</button>
                </div>
            </pe-card>
        </pe-phone-tab-pane>

        <pe-phone-tab-pane key="profile" label="用户资料" class="profile-tab-pane">
            <pe-card title="用户资料">
                <pe-form id="profileForm" class="user-form">
                    <pe-radio-group id="genderGroup" class="gender-group" label="性别" name="usergender"
                                    required rules="required"
                    >
                        <pe-radio class="gender-radio" value="男" label="男"></pe-radio>
                        <pe-radio class="gender-radio" value="女" label="女"></pe-radio>
                    </pe-radio-group>
                    <div class="form-actions">
                        <button class="btn-primary" id="profileSubmit" type="button">保存资料</button>
                        <button class="btn-secondary" id="profileReset" type="button">重置</button>
                    </div>
                </pe-form>
            </pe-card>
        </pe-phone-tab-pane>

        <pe-phone-tab-pane key="password" label="修改密码" class="profile-tab-pane">
            <pe-card title="修改密码">
                <pe-form id="passwordForm" class="user-form">
                    <pe-input id="oldPassword" name="oldpassword" label="原密码" type="password"
                              autocomplete="current-password" required rules="required"
                    ></pe-input>
                    <pe-input id="newPassword" name="newpassword" label="新密码" type="password"
                              autocomplete="new-password" required rules="required|min:6"
                    ></pe-input>
                    <pe-input id="newPassword2" name="newpassword2" label="确认新密码" type="password"
                              autocomplete="new-password" required rules="required|min:6"
                    ></pe-input>
                    <div class="form-actions">
                        <button class="btn-primary" id="passwordSubmit" type="button">修改密码</button>
                        <button class="btn-secondary" id="passwordReset" type="button">重置</button>
                    </div>
                </pe-form>
                <p class="hint">密码长度不少于 6 位，修改成功后需要重新登录。</p>
            </pe-card>
        </pe-phone-tab-pane>
    </pe-phone-tabs>
{/block}

<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();

        const verifyTip = document.getElementById('verifyTip');
        const verifyEdit = document.getElementById('verifyEdit');
        const verifyReadonly = document.getElementById('verifyReadonly');
        const verifyForm = document.getElementById('verifyForm');
        const photoPreview = document.getElementById('photoPreview');
        const photoReadonly = document.getElementById('photoReadonly');
        const readonlyHelp = document.getElementById('readonlyHelp');
        const photoFile = document.getElementById('photoFile');
        const trueName = document.getElementById('trueName');
        const passport = document.getElementById('passport');
        const trueNameReadonly = document.getElementById('trueNameReadonly');
        const passportReadonly = document.getElementById('passportReadonly');
        const cancelVerify = document.getElementById('cancelVerify');
        const verifySubmit = document.getElementById('verifySubmit');
        const verifyReset = document.getElementById('verifyReset');
        const profileForm = document.getElementById('profileForm');
        const genderGroup = document.getElementById('genderGroup');
        const profileSubmit = document.getElementById('profileSubmit');
        const profileReset = document.getElementById('profileReset');
        const passwordForm = document.getElementById('passwordForm');
        const passwordSubmit = document.getElementById('passwordSubmit');
        const passwordReset = document.getElementById('passwordReset');
        const statusMessages = {
            0: '请先完成实名信息后再开始学习。务必正确填写姓名和通行证 ID，此信息将用于报名和发放证书，提交后将无法更改。',
            1: '您的实名认证申请已提交，请等待审核。审核期间如需修改，可以先撤回申请。',
            2: '您的实名认证申请被拒绝，请核验认证信息后重新提交。',
            3: '您已完成实名认证，如需修改实名信息，请联系管理员。'
        };
        let currentUser = {};
        let uploadedPhoto = '';
        let localPreview = '';

        const setPhoto = function (box, url, alt) {
            box.innerHTML = '';
            if (!url) {
                box.textContent = '证件照';
                return;
            }
            const img = document.createElement('img');
            img.src = url;
            img.alt = alt;
            img.onerror = function () {
                img.remove();
                box.textContent = '证件照';
            };
            box.appendChild(img);
        };

        const fillUser = function (user) {
            currentUser = user || {};
            const status = Number(currentUser.userstatus || 0);
            verifyTip.textContent = statusMessages[status] || '未知状态，请联系管理员。';
            verifyTip.className = 'verify-tip verify-tip-' + status;
            trueName.value = Phone.text(currentUser.usertruename, '');
            passport.value = Phone.text(currentUser.userpassport, '');
            trueNameReadonly.textContent = Phone.text(currentUser.usertruename, '—');
            passportReadonly.textContent = Phone.text(currentUser.userpassport, '—');
            uploadedPhoto = Phone.text(currentUser.userphoto, '');
            if (localPreview) {
                URL.revokeObjectURL(localPreview);
                localPreview = '';
            }
            setPhoto(photoPreview, currentUser.userphoto, '证件照');
            setPhoto(photoReadonly, currentUser.userphoto, '证件照');
            const gender = currentUser.usergender === '女' ? '女' : (currentUser.usergender === '男' ? '男' : '');
            genderGroup.value = gender;
            verifyForm.clearValidate();
            profileForm.clearValidate();
            passwordForm.reset();

            if (status === 0 || status === 2) {
                verifyEdit.hidden = false;
                verifyReadonly.hidden = true;
            } else {
                verifyEdit.hidden = true;
                verifyReadonly.hidden = false;
                cancelVerify.hidden = status !== 1;
                readonlyHelp.textContent = status === 3 ? '实名信息已认证，如需修改请联系管理员。' : '实名信息正在审核中，暂不可修改。';
            }
        };

        const loadData = async function () {
            const user = await request.post('index.php/user/app/index/data');
            fillUser(user);
        };

        loadData().catch(function (error) {
            verifyTip.textContent = '资料加载失败，请稍后重试。';
            Phone.fail(error);
        });

        [verifyForm, passwordForm].forEach(function (form) {
            form.addEventListener('pe-input', function (event) {
                const field = event.target;
                if (field && 'error' in field) field.error = '';
            });
        });

        genderGroup.addEventListener('pe-change', function () {
            genderGroup.error = '';
        });

        photoFile.addEventListener('change', async function () {
            const file = photoFile.files && photoFile.files[0];
            if (!file) return;
            if (localPreview) URL.revokeObjectURL(localPreview);
            localPreview = URL.createObjectURL(file);
            setPhoto(photoPreview, localPreview, '证件照预览');
            Phone.loading.show('正在上传证件照...');
            try {
                const data = await Phone.upload('index.php/attach/app/upload', file);
                uploadedPhoto = Phone.text(data && data.path, '');
                if (!uploadedPhoto) throw new Error('证件照上传失败');
                Phone.toast.success('证件照上传成功');
            } catch (error) {
                uploadedPhoto = '';
                Phone.fail(error);
            } finally {
                Phone.loading.hide();
            }
        });

        verifySubmit.addEventListener('click', async function () {
            if (!uploadedPhoto) {
                Phone.toast.warning('请先上传证件照');
                return;
            }
            const result = await verifyForm.validate();
            if (!result.valid) return;
            const name = String(verifyForm.getValues().usertruename || '').trim();
            verifySubmit.disabled = true;
            Phone.loading.show('正在提交审核...');
            try {
                await request.post('index.php/user/app/index/verify', {
                    userphoto: uploadedPhoto,
                    usertruename: name,
                    userpassport: currentUser.userpassport
                });
                Phone.toast.success('实名信息已提交，请等待审核');
                await loadData();
            } catch (error) {
                Phone.fail(error);
            } finally {
                Phone.loading.hide();
                verifySubmit.disabled = false;
            }
        });

        verifyReset.addEventListener('click', function () {
            verifyForm.clearValidate();
            loadData().catch(function (error) {
                Phone.fail(error);
            });
        });

        cancelVerify.addEventListener('click', async function () {
            const confirmed = await Phone.confirm('确定要撤回已提交的实名认证申请吗？撤回后可以重新提交。', {
                title: '撤回申请',
                confirmText: '确定撤回',
                cancelText: '取消'
            });
            if (!confirmed) return;
            Phone.loading.show('正在撤回申请...');
            try {
                await request.post('index.php/user/app/index/cancelverify');
                Phone.toast.success('已撤回实名申请');
                await loadData();
            } catch (error) {
                Phone.fail(error);
            } finally {
                Phone.loading.hide();
            }
        });

        profileSubmit.addEventListener('click', async function () {
            const result = await profileForm.validate();
            if (!result.valid) return;
            const gender = profileForm.getValues().usergender;
            profileSubmit.disabled = true;
            Phone.loading.show('正在保存资料...');
            try {
                await request.post('index.php/user/app/index/profile', {usergender: gender});
                Phone.toast.success('资料已保存');
                await loadData();
            } catch (error) {
                Phone.fail(error);
            } finally {
                Phone.loading.hide();
                profileSubmit.disabled = false;
            }
        });

        profileReset.addEventListener('click', function () {
            profileForm.clearValidate();
            loadData().catch(function (error) {
                Phone.fail(error);
            });
        });

        passwordSubmit.addEventListener('click', async function () {
            const result = await passwordForm.validate();
            if (!result.valid) return;
            const values = passwordForm.getValues();
            const oldValue = String(values.oldpassword || '');
            const newValue = String(values.newpassword || '');
            const confirmValue = String(values.newpassword2 || '');
            if (newValue !== confirmValue) {
                const confirmField = passwordForm.getField('newpassword2');
                if (confirmField) {
                    confirmField.error = '两次密码输入不一致';
                    confirmField.scrollIntoView({behavior: 'smooth', block: 'center'});
                }
                return;
            }
            passwordSubmit.disabled = true;
            Phone.loading.show('正在修改密码...');
            try {
                await request.post('index.php/user/app/index/password', {
                    oldpassword: oldValue,
                    newpassword: newValue,
                    newpassword2: confirmValue
                });
                Phone.toast.success('密码修改成功，请重新登录');
                setTimeout(function () {
                    window.location.href = 'index.php/user/phone/login';
                }, 900);
            } catch (error) {
                Phone.fail(error);
            } finally {
                Phone.loading.hide();
                passwordSubmit.disabled = false;
            }
        });

        passwordReset.addEventListener('click', function () {
            passwordForm.reset();
        });
    });
{/block}
</script>
