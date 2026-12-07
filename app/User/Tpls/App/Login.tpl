{extends file="LoginLayOut"}

{block name="appTitle"}个人中心{/block}

{block name="appContent"}
    <div class="card">
        <h2>欢迎登录</h2>
        <p class="subtitle">请输入您的账号和密码继续访问系统</p>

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
            <div class="form-options">
                <a href="index.php/user/app/forgot">忘记密码？</a>
            </div>
            <button type="submit" class="btn-primary" id="loginButton">登 录</button>
        </pe-form>

        <p class="form-tip">
            还没有账号？<a href="index.php/user/app/register">立即注册</a>
        </p>
    </div>
{/block}
<script type="module">
    {block name="appScript"}
    Pe.dom.ready(function(){
        // 顶部导航统一由 pe-site-menu.js 提供，登录页归属「个人」
        layOutInit();

        const pickRedirect = () => {
            const baseUrl = new URL(document.querySelector('base')?.href || (window.location.origin + '/'));
            const normalize = (value) => {
                if (!value) return '';
                let url;
                try { url = new URL(value, window.location.origin); } catch (err) { return ''; }
                if (url.origin !== window.location.origin) return '';
                if (!url.pathname.startsWith(baseUrl.pathname)) return '';
                if (/\/user\/app\/(login|logout|register|forgot)(\/|$)/i.test(url.pathname)) return '';
                if (url.pathname === window.location.pathname) return '';
                return url.pathname + url.search + url.hash;
            };
            const fromQuery = normalize(new URLSearchParams(window.location.search).get('redirect') || '');
            if (fromQuery) return fromQuery;
            return normalize(document.referrer || '');
        };
        const redirectTo = pickRedirect();
        const defaultRedirect = 'index.php';
        const loginForm = document.getElementById('loginForm');
        const loginButton = document.getElementById('loginButton');
        const loginCaptcha = document.getElementById('loginCaptcha');
        loginButton.addEventListener('click',async (e) => {
            const res = await loginForm.validate();
            if (!res.valid) return;
            loginButton.disabled = true;
            const formValues = loginForm.getValues();
            formValues.captchaId = loginCaptcha.captchaId;
            await Pe.utils.withMessage(async () => {
                loginCaptcha.reloadCaptcha();
                await request.post('index.php/user/app/login/login', formValues);
                window.location.href = redirectTo || defaultRedirect;
            }).finally(() => {
                loginButton.disabled = false;
            });
        });
    })
    {/block}
</script>