{extends file="LoginLayOut"}

{block name="appTitle"}用户注册{/block}

{block name="appContent"}
    <div class="card">
        <h2>注册账号</h2>
        <p class="subtitle">创建您的账号，开始使用系统</p>

        <pe-form id="registerForm">
            <div id="stepIdentity" class="step-block">
                <div class="step-title"><span class="step-num">1</span>验证身份</div>
                <pe-input label="用户名" name="username" placeholder="请输入用户名" required
                          rules="required|min:3|max:30"
                ></pe-input>
                <pe-input label="邮箱" name="useremail" placeholder="请输入常用邮箱" required
                          rules="required|email"
                ></pe-input>
                <pe-captcha-input
                        label="图形验证码" name="captcha" placeholder="请输入图形验证码" required
                        captcha-url="index.php/core/utils/index/captcha"
                        id="regCaptcha"
                        size="4"
                        rules="required|min:4|max:4"
                ></pe-captcha-input>
                <div class="agreement-row">
                    <label>
                        <input type="checkbox" id="agreeCheckbox"/>
                        我已阅读并同意
                    </label>
                    <a href="javascript:void(0)" id="agreementLink">《用户服务协议》</a>
                    <span>和</span>
                    <a href="javascript:void(0)" id="privacyLink">《隐私政策》</a>
                </div>
            </div>

            <div id="stepPassword" class="step-block" hidden>
                <div class="step-title"><span class="step-num">2</span>设置账号</div>
                <pe-input label="邮箱验证码" name="randcode" placeholder="请输入 6 位邮箱验证码" required
                          rules="required|min:6|max:6"
                ></pe-input>
                <p class="resend-tip" id="resendTip">
                    没收到？<a href="javascript:void(0)" id="resendLink">重新发送</a>
                </p>
                <pe-input label="密码" name="userpassword" placeholder="请设置登录密码" required
                          rules="required|min:6" type="password"
                ></pe-input>
                <pe-input label="确认密码" name="passwordconfirm" placeholder="请再次输入密码" required
                          rules="required|min:6" type="password"
                ></pe-input>
            </div>

            <button type="submit" class="btn-primary" id="mainButton">发送邮箱验证码</button>
        </pe-form>

        <pe-modal id="agreementModal" title="用户服务协议" width="640px">
            <div class="agreement-body">
                <h3>一、协议的确认与接受</h3>
                <p>1.1 本协议是您与新乡市落笔千言网络技术有限公司（以下简称"本公司"）就注册、使用 PHPEMS 在线考试与教育培训服务所订立的协议。请您在注册前仔细阅读全部条款，尤其关注个人信息保护、免责及争议解决等与您权益密切相关的条款。</p>
                <p>1.2 当您勾选"我已阅读并同意"并完成注册，即视为您已充分阅读、理解并接受本协议的全部内容，本协议即对您和本公司产生法律约束力。若您不同意本协议的任何内容，请立即停止注册及使用。</p>
                <p>1.3 您声明：您为具备完全民事行为能力的自然人；如您未满十八周岁，应在监护人陪同下阅读本协议并在取得监护人同意后注册使用。</p>
                <h3>二、账号注册与安全</h3>
                <p>2.1 您应以真实、准确、完整的信息注册账号（包括用户名与电子邮箱），并视情况及时更新。本公司不审核您提供信息的真实性，但因信息虚假、错误引起的一切后果由您自行承担。</p>
                <p>2.2 一个邮箱仅可注册一个账号。账号所有权归本公司，您仅享有使用权，不得赠与、借用、租用、转让或售卖账号，不得冒用他人身份注册。</p>
                <p>2.3 您的密码与账号安全由您自行负责。凡使用您账号登录、操作的行为，均视为您本人的行为。如发现账号被盗用或密码泄露，请立即修改密码并通过客服渠道通知本公司。</p>
                <p>2.4 若长时间未使用或存在安全风险，本公司有权冻结或回收账号，并尽可能提前通知您。</p>
                <h3>三、用户行为规范</h3>
                <p>3.1 您承诺遵守法律法规，不得利用本系统制作、上传、复制、发送或传播含有下列内容的信息：反对宪法确定的基本原则的；危害国家安全、泄露国家秘密的；损害国家荣誉和利益的；煽动民族仇恨、民族歧视、破坏民族团结的；破坏国家宗教政策、宣扬邪教和封建迷信的；散布谣言、扰乱社会秩序、破坏社会稳定的；散布淫秽、色情、赌博、暴力、凶杀、恐怖或者教唆犯罪的；侮辱或诽谤他人、侵害他人合法权益的；含有法律、行政法规禁止的其他内容的。</p>
                <p>3.2 您不得实施下列行为：未经授权使用他人账号、密码；对系统及服务进行反向工程、反编译或以其他方法探究本系统源代码；干扰、破坏系统正常运行，恶意注册、刷课、批量爬虫抓取数据；在考试中利用系统或外挂作弊、窃取试题及答案解析。</p>
                <p>3.3 违反上述约定，本公司有权视情节采取警告、限制功能、暂停服务、终止账号等措施，并保留依法追究法律责任的权利。</p>
                <h3>四、服务内容与费用</h3>
                <p>4.1 本公司通过 PHPEMS 系统向您提供内容管理、在线课程、模拟考试、用户管理等在线培训服务。具体课程与考试以系统内展示为准。</p>
                <p>4.2 部分服务可能收取费用。收费服务将明确标示价格与支付方式，您可在购买前自主选择。一旦付费开通，除法律法规规定或本公司另行承诺外，虚拟服务一经使用不支持退款。</p>
                <p>4.3 本公司有权基于经营需要调整、变更、中止或终止部分或全部服务；造成您无法正常使用相关已购服务的，本公司将依法依约妥善处理。</p>
                <h3>五、知识产权</h3>
                <p>5.1 本系统内的课程、试题、题库、软件、界面设计、文字、图片、音视频等内容，其知识产权归本公司或相关权利人所有。未经书面许可，您不得复制、传播、出售、汇编或用于任何商业目的。</p>
                <p>5.2 您在系统中上传、提交的学习数据、答题记录等，本公司可在提供培训服务、统计分析等目的范围内使用。</p>
                <h3>六、个人信息保护</h3>
                <p>6.1 本公司重视对您个人信息的保护，将按照法律法规及隐私政策收集、存储、使用您的信息（包括用户名、邮箱、登录 IP 与时间、学习及答题记录等）。</p>
                <p>6.2 除法律法规规定、司法行政机关依法要求或为向您提供服务所必需外，本公司不会向第三方公开或提供您的个人信息。您可依法查询、更正您的资料或申请注销账号。</p>
                <h3>七、服务中断与免责</h3>
                <p>7.1 因系统维护、升级、网络故障、电力中断、黑客攻击、政府要求或不可抗力等原因导致服务中断或数据延迟的，本公司将尽力及时恢复，但依法不承担相应责任。</p>
                <p>7.2 本公司按"现状"提供本服务，对因您自身原因（包括但不限于忘记密码、泄露账号、操作不当）造成的损失不承担责任。</p>
                <h3>八、协议的变更与终止</h3>
                <p>8.1 本公司有权根据法律法规变化及业务调整修订本协议，修订后的协议将在系统内公布。若您不同意变更内容，应停止使用并可申请注销账号；继续使用视为接受变更后的协议。</p>
                <p>8.2 您可随时通过系统内功能或客服渠道申请注销账号；账号注销后，本公司将按法律法规要求删除或匿名化处理您的个人信息。</p>
                <h3>九、法律适用与争议解决</h3>
                <p>9.1 本协议的订立、生效、解释、履行及争议解决均适用中华人民共和国大陆地区法律。</p>
                <p>9.2 因本协议产生的争议，双方应友好协商解决；协商不成的，任何一方可向本公司所在地有管辖权的人民法院提起诉讼。</p>
                <p class="agreement-date">新乡市落笔千言网络技术有限公司　© 2026　生效日期：2026 年 1 月 1 日</p>
            </div>
            <button type="button" slot="footer" class="btn-primary" id="agreementAcceptBtn">我已阅读并同意</button>
        </pe-modal>

        <pe-modal id="privacyModal" title="隐私政策" width="640px">
            <div class="agreement-body">
                <h3>一、我们收集的信息</h3>
                <p>1.1 为向您提供账号注册、登录、选课、考试、学习记录等服务，我们会收集您主动提交的用户名、电子邮箱、登录密码等信息。</p>
                <p>1.2 在您使用服务的过程中，我们可能收集登录时间、登录 IP、设备类型、浏览器信息、学习记录、答题记录、收藏记录等必要信息。</p>
                <p>1.3 如您使用实名认证、证件上传等功能，我们会在取得您的授权后收集相应资料，并仅用于身份核验及法律法规要求的场景。</p>

                <h3>二、我们如何使用信息</h3>
                <p>2.1 用于创建和管理账号、验证身份、保障账号安全、提供课程与考试服务、记录学习进度及生成成绩单。</p>
                <p>2.2 用于改进产品功能、进行统计分析、排查系统故障及防范恶意注册、刷课、作弊等风险行为。</p>
                <p>2.3 如需将信息用于本政策未载明的其他目的，我们会再次征得您的同意。</p>

                <h3>三、信息的共享与披露</h3>
                <p>3.1 除法律法规规定、司法机关或行政机关依法要求，或为向您提供服务所必需外，我们不会向第三方公开或提供您的个人信息。</p>
                <p>3.2 如涉及委托处理、合作服务等情形，我们会要求合作方按照本政策及保密要求处理信息，并对其处理活动进行必要的监督。</p>

                <h3>四、信息的存储与保护</h3>
                <p>4.1 我们会在中华人民共和国境内存储您的个人信息，保存期限为实现服务目的所必需的最短时间，法律法规另有规定的除外。</p>
                <p>4.2 我们采取访问控制、传输加密、日志审计等合理安全措施保护您的信息，防止信息遭到未经授权的访问、披露、使用、修改或丢失。</p>
                <p>4.3 如发生个人信息安全事件，我们将按照法律法规要求及时采取补救措施，并以适当方式告知您。</p>

                <h3>五、您的权利</h3>
                <p>5.1 您有权查询、更正您的账号资料和个人信息，也有权撤回授权、注销账号或要求删除相关信息。</p>
                <p>5.2 您可通过系统内个人中心或客服渠道行使上述权利。我们将在核验身份后依法及时处理。</p>

                <h3>六、未成年人保护</h3>
                <p>6.1 若您为未满十八周岁的未成年人，应在监护人陪同下阅读本政策，并在取得监护人同意后使用本服务。</p>
                <p>6.2 我们不会在明知的情况下收集未成年人的敏感个人信息；如发现相关情形，将依法及时处理。</p>

                <h3>七、政策更新与联系我们</h3>
                <p>7.1 我们可能根据法律法规变化或业务调整更新本政策，更新后的政策将在系统内公布。重大变更时，我们会以显著方式提示您。</p>
                <p>7.2 如您对本政策有任何疑问、意见或投诉，可通过系统客服渠道联系我们，我们将在合理期限内答复。</p>
                <p class="agreement-date">新乡市落笔千言网络技术有限公司　© 2026　生效日期：2026 年 1 月 1 日</p>
            </div>
            <button type="button" slot="footer" class="btn-primary" id="privacyAcceptBtn">我已阅读并同意</button>
        </pe-modal>

        <p class="form-tip">
            已有账号？<a href="index.php/user/app/login">立即登录</a>
        </p>
    </div>
{/block}

<script type="module">
{block name="appScript"}
    Pe.dom.ready(function () {
        // 顶部导航由公共布局统一初始化
        layOutInit();

        const registerForm = document.getElementById('registerForm');
        const mainButton = document.getElementById('mainButton');
        const regCaptcha = document.getElementById('regCaptcha');
        const stepIdentity = document.getElementById('stepIdentity');
        const stepPassword = document.getElementById('stepPassword');
        const resendLink = document.getElementById('resendLink');
        const agreeCheckbox = document.getElementById('agreeCheckbox');
        const agreementLink = document.getElementById('agreementLink');
        const agreementModal = document.getElementById('agreementModal');
        const agreementAcceptBtn = document.getElementById('agreementAcceptBtn');
        const privacyLink = document.getElementById('privacyLink');
        const privacyModal = document.getElementById('privacyModal');
        const privacyAcceptBtn = document.getElementById('privacyAcceptBtn');

        // 主按钮两态：send = 发送邮箱验证码，register = 提交注册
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

        // 切换到「注册」态：隐藏步骤1，展开步骤2
        function enterRegisterMode() {
            mode = 'register';
            mainButton.textContent = '注 册';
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

        // 校验步骤1字段并调用 regcode 发送邮箱验证码
        async function sendCode() {
            if (!agreeCheckbox.checked) {
                Pe.utils.error('请先阅读并同意《PHPEMS 用户注册协议》');
                return;
            }
            const results = await Promise.all([
                registerForm.validateField('username'),
                registerForm.validateField('useremail'),
                registerForm.validateField('captcha'),
            ]);
            if (results.some((r) => !r.valid)) return;

            const values = registerForm.getValues();
            const captchaId = regCaptcha.captchaId;
            await Pe.utils.withMessage(async () => {
                regCaptcha.reloadCaptcha();
                await request.post('index.php/user/app/register/regcode', {
                    username: values.username,
                    useremail: values.useremail,
                    captcha: values.captcha,
                    captchaId: captchaId,
                });
                Pe.utils.success('验证码已发送，请登录邮箱查收');
                enterRegisterMode();
                startCountdown(120);
            });
        }

        // 提交注册：只校验步骤2可见字段
        // 用户名/邮箱/图形验证码在发送前已校验过，且注册态下步骤1被隐藏、无法修改，值与发送时一致
        async function submitRegister() {
            const results = await Promise.all([
                registerForm.validateField('randcode'),
                registerForm.validateField('userpassword'),
                registerForm.validateField('passwordconfirm'),
            ]);
            if (results.some((r) => !r.valid)) return;
            const values = registerForm.getValues();
            if (values.userpassword !== values.passwordconfirm) {
                Pe.utils.error('两次输入的密码不一致');
                return;
            }
            mainButton.disabled = true;
            try {
                await request.post('index.php/user/app/register/register', {
                    username: values.username,
                    useremail: values.useremail,
                    userpassword: values.userpassword,
                    randcode: values.randcode,
                });
                Pe.utils.success('注册成功，正在跳转到登录页');
                setTimeout(() => {
                    window.location.href = 'index.php/user/app/login';
                }, 800);
            } catch (err) {
                Pe.utils.error(err.message || '注册失败，请稍后尝试');
            } finally {
                mainButton.disabled = false;
            }
        }

        mainButton.addEventListener('click', (e) => {
            e.preventDefault();
            if (mode === 'send') {
                sendCode();
            } else {
                submitRegister();
            }
        });

        // 没收到验证码或想改用户名/邮箱？回到步骤1重新填图形验证码后发送
        // （步骤2期间步骤1已隐藏，字段无法被修改，无需再做自动回退）
        resendLink.addEventListener('click', () => {
            if (resendLink.classList.contains('disabled')) return;
            backToSendMode();
        });

        // 注册协议：点链接用 pe-modal 查看全文（关闭用右上角 ×、ESC 或点遮罩）
        agreementLink.addEventListener('click', () => {
            privacyModal.close();
            agreementModal.openModal();
        });
        privacyLink.addEventListener('click', () => {
            agreementModal.close();
            privacyModal.openModal();
        });
        // 「我已阅读并同意」：勾选协议并关闭弹窗
        const acceptAgreement = () => {
            agreeCheckbox.checked = true;
            agreementModal.close();
            privacyModal.close();
        };
        agreementAcceptBtn.addEventListener('click', acceptAgreement);
        privacyAcceptBtn.addEventListener('click', acceptAgreement);
    });
{/block}
</script>
