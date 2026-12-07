{extends file="LoginLayOut"}

{block name="appTitle"}用户登录{/block}

{block name="appContent"}
    <div class="auth-heading">
        <h1 style="font-weight: bolder">PHPEMS12</h1>
        <p>开启您的终身学习之旅</p>
    </div>

    <div class="auth-panel">
        <pe-form id="loginForm">
            <pe-input label="用户名" name="username" placeholder="请输入用户名 / 邮箱" required
                      rules="required"
            ></pe-input>
            <pe-input label="密码" name="password" placeholder="请输入密码" required
                      rules="required|min:6" type="password"
            ></pe-input>
            <pe-captcha-input
                    label="验证码" name="captcha" placeholder="请输入验证码" required
                    captcha-url="index.php/core/utils/index/captcha"
                    id="loginCaptcha"
                    size="4"
                    rules="required|min:4|max:4"
            ></pe-captcha-input>
            <p class="auth-link" style="text-align: right;">
                <a href="index.php/user/phone/forgot">忘记密码？</a>
            </p>
            <button type="submit" class="btn-primary" id="loginButton">登 录</button>
            <p class="auth-link">还没有账号？<a href="index.php/user/phone/register">立即注册</a></p>
        </pe-form>
    </div>
{/block}
<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        layOutInit();

        const loginForm = document.getElementById('loginForm');
        const loginButton = document.getElementById('loginButton');
        const loginCaptcha = document.getElementById('loginCaptcha');

        const pickRedirect = function () {
            const baseUrl = new URL(document.querySelector('base')?.href || (window.location.origin + '/'));
            const normalize = function (value) {
                if (!value) return '';
                let url;
                try {
                    url = new URL(value, window.location.origin);
                } catch (error) {
                    return '';
                }
                if (url.origin !== window.location.origin) return '';
                if (!url.pathname.startsWith(baseUrl.pathname)) return '';
                if (/\/user\/phone\/(login|register|forgot)(\/|$)/i.test(url.pathname)) return '';
                if (url.pathname === window.location.pathname) return '';
                return url.pathname + url.search + url.hash;
            };
            return normalize(new URLSearchParams(window.location.search).get('redirect') || '')
                || 'index.php/user/phone';
        };

        loginButton.addEventListener('click', async function (event) {
            event.preventDefault();
            const result = await loginForm.validate();
            if (!result.valid) return;

            const formValues = loginForm.getValues();
            formValues.captchaId = loginCaptcha.captchaId;
            loginButton.disabled = true;
            Phone.loading.show('正在登录...');
            try {
                await request.post('index.php/user/app/login/login', formValues);
                window.location.href = pickRedirect();
            } catch (error) {
                Phone.fail(error);
                loginCaptcha.reloadCaptcha();
            } finally {
                Phone.loading.hide();
                loginButton.disabled = false;
            }
        });
    });
{/block}
</script>