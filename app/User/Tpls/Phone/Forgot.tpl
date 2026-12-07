{extends file="LoginLayOut"}

{block name="appTitle"}找回密码{/block}

{block name="appContent"}
    <div class="auth-heading">
        <h1>找回密码</h1>
        <p>验证注册邮箱后重新设置登录密码</p>
    </div>

    <div class="auth-panel">
        <pe-form id="forgotForm">
            <div id="forgotStepOne" class="step-block">
                <div class="step-title"><span class="step-num">1</span>验证账号</div>
                <pe-input label="用户名" name="username" placeholder="请输入用户名" required
                          rules="required"
                ></pe-input>
                <pe-input label="注册邮箱" name="useremail" placeholder="请输入注册邮箱" required
                          rules="required|email"
                ></pe-input>
                <pe-captcha-input
                        label="验证码" name="captcha" placeholder="请输入验证码" required
                        captcha-url="index.php/core/utils/index/captcha"
                        id="forgotCaptcha"
                        size="4"
                        rules="required|min:4|max:4"
                ></pe-captcha-input>
                <button class="btn-primary" id="forgotCodeButton" type="button">获取邮箱验证码</button>
                <p class="hint">验证码会发送到您的注册邮箱，5 分钟内有效。</p>
            </div>

            <div id="forgotStepTwo" class="step-block" hidden>
                <div class="step-title"><span class="step-num">2</span>设置新密码</div>
                <p class="hint" id="forgotEmailHint" style="margin: -2px 0 12px;"></p>
                <pe-input label="邮箱验证码" name="randcode" id="forgotCodeInput" placeholder="请输入 6 位验证码"
                          required rules="required|min:6|max:6"
                ></pe-input>
                <pe-input label="新密码" name="userpassword" placeholder="请输入新密码"
                          required rules="required|min:6" type="password"
                ></pe-input>
                <pe-input label="确认新密码" name="passwordconfirm" placeholder="请再次输入新密码"
                          required rules="required|min:6" type="password"
                ></pe-input>
                <button class="btn-primary" id="forgotButton" type="button">确认修改</button>
                <p class="auth-link"><button class="resend-link" id="forgotBackButton" type="button">返回修改账号</button></p>
            </div>
        </pe-form>
    </div>

    <p class="auth-link">想起密码了？<a href="index.php/user/phone/login">返回登录</a></p>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();

        const stepOne = document.getElementById('forgotStepOne');
        const stepTwo = document.getElementById('forgotStepTwo');
        const forgotForm = document.getElementById('forgotForm');
        const forgotCaptcha = document.getElementById('forgotCaptcha');
        const codeInput = document.getElementById('forgotCodeInput');
        const codeButton = document.getElementById('forgotCodeButton');
        const forgotButton = document.getElementById('forgotButton');
        const emailHint = document.getElementById('forgotEmailHint');
        const backButton = document.getElementById('forgotBackButton');
        let accountName = '';
        let accountEmail = '';

        const showStep = function (step) {
            stepOne.hidden = step !== 1;
            stepTwo.hidden = step !== 2;
            if (step === 2) {
                emailHint.textContent = '验证码已发送至 ' + accountEmail;
                codeInput.focus();
            }
        };

        codeButton.addEventListener('click', async function () {
            const results = await Promise.all([
                forgotForm.validateField('username'),
                forgotForm.validateField('useremail'),
                forgotForm.validateField('captcha'),
            ]);
            if (results.some(function (result) { return !result.valid; })) return;

            const values = forgotForm.getValues();
            const captchaId = forgotCaptcha.captchaId;
            codeButton.disabled = true;
            Phone.loading.show('正在发送验证码...');
            try {
                forgotCaptcha.reloadCaptcha();
                await request.post('index.php/user/app/forgot/findcode', {
                    username: values.username,
                    useremail: values.useremail,
                    captchaId: captchaId,
                    captcha: values.captcha
                });
                accountName = values.username;
                accountEmail = values.useremail;
                Phone.toast.success('验证码已发送，请查收邮箱');
                showStep(2);
            } catch (error) {
                Phone.fail(error);
                forgotCaptcha.reloadCaptcha();
            } finally {
                Phone.loading.hide();
                codeButton.disabled = false;
            }
        });

        backButton.addEventListener('click', function () {
            showStep(1);
            forgotCaptcha.reloadCaptcha();
        });

        forgotButton.addEventListener('click', async function () {
            const results = await Promise.all([
                forgotForm.validateField('randcode'),
                forgotForm.validateField('userpassword'),
                forgotForm.validateField('passwordconfirm'),
            ]);
            if (results.some(function (result) { return !result.valid; })) return;

            const values = forgotForm.getValues();
            if (values.userpassword !== values.passwordconfirm) {
                Phone.toast.warning('两次输入的密码不一致');
                return;
            }

            forgotButton.disabled = true;
            Phone.loading.show('正在修改密码...');
            try {
                await request.post('index.php/user/app/forgot/findpassword', {
                    username: accountName,
                    useremail: accountEmail,
                    randcode: values.randcode,
                    userpassword: values.userpassword
                });
                Phone.toast.success('密码修改成功，请使用新密码登录');
                setTimeout(function () {
                    window.location.href = 'index.php/user/phone/login';
                }, 800);
            } catch (error) {
                Phone.fail(error);
            } finally {
                Phone.loading.hide();
                forgotButton.disabled = false;
            }
        });
    });
{/block}
</script>