{extends file="LoginLayOut"}

{block name="appTitle"}找回密码{/block}

{block name="appContent"}
    <div class="card">
        <h2>找回密码</h2>
        <p class="subtitle">验证您的身份，重新设置登录密码</p>

        <pe-form id="forgotForm">
            <div id="stepIdentity" class="step-block">
                <div class="step-title"><span class="step-num">1</span>验证身份</div>
                <pe-input label="用户名" name="username" placeholder="请输入注册时的用户名" required
                          rules="required"
                ></pe-input>
                <pe-input label="邮箱" name="useremail" placeholder="请输入账号绑定的邮箱" required
                          rules="required|email"
                ></pe-input>
                <pe-captcha-input
                        label="图形验证码" name="captcha" placeholder="请输入图形验证码" required
                        captcha-url="index.php/core/utils/index/captcha"
                        id="forgotCaptcha"
                        size="4"
                        rules="required|min:4|max:4"
                ></pe-captcha-input>
            </div>

            <div id="stepPassword" class="step-block" hidden>
                <div class="step-title"><span class="step-num">2</span>设置新密码</div>
                <pe-input label="邮箱验证码" name="randcode" placeholder="请输入 6 位邮箱验证码" required
                          rules="required|min:6|max:6"
                ></pe-input>
                <p class="resend-tip" id="resendTip">
                    没收到？<a href="javascript:void(0)" id="resendLink">重新发送</a>
                </p>
                <pe-input label="新密码" name="userpassword" placeholder="请设置新的登录密码" required
                          rules="required|min:6" type="password"
                ></pe-input>
                <pe-input label="确认密码" name="passwordconfirm" placeholder="请再次输入新密码" required
                          rules="required|min:6" type="password"
                ></pe-input>
            </div>

            <button type="submit" class="btn-primary" id="mainButton">发送邮箱验证码</button>
        </pe-form>

        <p class="form-tip">
            想起密码了？<a href="index.php/user/app/login">返回登录</a>
        </p>
    </div>
{/block}

<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        // 顶部导航由公共布局统一初始化
        layOutInit();

        const forgotForm = document.getElementById('forgotForm');
        const mainButton = document.getElementById('mainButton');
        const forgotCaptcha = document.getElementById('forgotCaptcha');
        const stepIdentity = document.getElementById('stepIdentity');
        const stepPassword = document.getElementById('stepPassword');
        const resendLink = document.getElementById('resendLink');

        // 主按钮两态：send = 发送邮箱验证码，reset = 提交重置密码
        let mode = 'send';
        let countdownTimer = null;

        // 「重新发送」链接的 120 秒倒计时（与后端频控一致）
        function startCountdown(seconds) {
            let remain = seconds;
            const tick = () => {
                if (remain <= 0) {
                    clearInterval(countdownTimer);
                    countdownTimer = null;
                    resendLink.classList.remove('disabled');
                    resendLink.textContent = '重新发送';
                    return;
                }
                resendLink.textContent = remain + ' 秒后可重新发送';
                remain--;
            };
            resendLink.classList.add('disabled');
            tick();
            countdownTimer = setInterval(tick, 1000);
        }

        function stopCountdown() {
            if (countdownTimer) {
                clearInterval(countdownTimer);
                countdownTimer = null;
            }
            resendLink.classList.remove('disabled');
            resendLink.textContent = '重新发送';
        }

        // 切换到「重置密码」态：隐藏步骤1，展开步骤2
        function enterResetMode() {
            mode = 'reset';
            mainButton.textContent = '重 置 密 码';
            stepIdentity.hidden = true;
            stepPassword.hidden = false;
        }

        // 回退到「发送」态：显示步骤1、收起步骤2、停掉倒计时
        function backToSendMode() {
            mode = 'send';
            mainButton.textContent = '发送邮箱验证码';
            stepIdentity.hidden = false;
            stepPassword.hidden = true;
            stopCountdown();
        }

        // 校验步骤1字段并调用 findcode 发送邮箱验证码
        async function sendCode() {
            const results = await Promise.all([
                forgotForm.validateField('username'),
                forgotForm.validateField('useremail'),
                forgotForm.validateField('captcha'),
            ]);
            if (results.some((r) => !r.valid)) return;

            const values = forgotForm.getValues();
            const captchaId = forgotCaptcha.captchaId;
            await Pe.utils.withMessage(async () => {
                forgotCaptcha.reloadCaptcha();
                await request.post('index.php/user/app/forgot/findcode', {
                    username: values.username,
                    useremail: values.useremail,
                    captcha: values.captcha,
                    captchaId: captchaId,
                });
                Pe.utils.success('验证码已发送，请登录邮箱查收');
                enterResetMode();
                startCountdown(120);
            });
        }

        // 提交重置：只校验步骤2可见字段
        // 用户名/邮箱在发送前已由后端校验存在且匹配，重置态下步骤1被隐藏、无法修改
        async function submitReset() {
            const results = await Promise.all([
                forgotForm.validateField('randcode'),
                forgotForm.validateField('userpassword'),
                forgotForm.validateField('passwordconfirm'),
            ]);
            if (results.some((r) => !r.valid)) return;
            const values = forgotForm.getValues();
            if (values.userpassword !== values.passwordconfirm) {
                Pe.utils.error('两次输入的密码不一致');
                return;
            }
            mainButton.disabled = true;
            try {
                await request.post('index.php/user/app/forgot/findpassword', {
                    username: values.username,
                    useremail: values.useremail,
                    userpassword: values.userpassword,
                    randcode: values.randcode,
                });
                Pe.utils.success('密码重置成功，正在跳转到登录页');
                setTimeout(() => {
                    window.location.href = 'index.php/user/app/login';
                }, 800);
            } catch (err) {
                Pe.utils.error(err.message || '密码重置失败，请稍后尝试');
            } finally {
                mainButton.disabled = false;
            }
        }

        mainButton.addEventListener('click', (e) => {
            e.preventDefault();
            if (mode === 'send') {
                sendCode();
            } else {
                submitReset();
            }
        });

        // 没收到验证码或想改用户名/邮箱？回到步骤1重新填图形验证码后发送
        resendLink.addEventListener('click', () => {
            if (resendLink.classList.contains('disabled')) return;
            backToSendMode();
        });
    });
{/block}
</script>
