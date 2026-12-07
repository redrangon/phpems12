# CSRF 防护方案（compe12）

> 状态：**P0 已实施（当前 `enforce=false` 灰度日志模式）**。范围以附件上传为起点，覆盖全站写操作。
> 编写时间：2026-12-06

---

## 一、为什么现在要处理

上传接口的鉴权是「PHPSESSID + token Cookie」，两者都由浏览器自动携带；服务端没有任何请求来源校验。也就是说，只要能让受害者浏览器发出一个请求，就能以他的身份写入数据。

当前实际存在的三层"伪防护"：

| 现状 | 实际情况 |
| --- | --- |
| `X-Requested-With: JSONHttpRequest` | 只用于选择 `Request/Json` 还是 `Request` 解析器；**没有该头会回退到 `$_REQUEST`**，请求照常执行（`lib/Core/Request/RequestProvider.php:17`） |
| `pe-request.js` 会带 `X-Requested-With` | 只覆盖走 `Pe.request` 的请求；`pe-thumb.js:483` 的上传是裸 `fetch`，既无该头也无 token |
| 浏览器 SameSite 默认 Lax | `php.ini` 的 `session.cookie_samesite` 未设置，Session Cookie 不带 SameSite 属性，靠浏览器默认值兜底；Lax 只挡跨站 POST，**顶层 GET 导航仍会带 Cookie** |

再加上：

- 全项目检索 `csrf` 关键字为 0，没有任何 token 基础设施。
- `Cookie` 类里 `samesite=Lax` 只作用于 `Cookie::queue()` 写出的 Cookie（如 `token`），不作用于 `session_start()` 产生的 PHPSESSID。
- CORS 是 `Access-Control-Allow-Origin` 取 `$config->domain`（当前为空串）+ `Allow-Credentials: true`。跨站**读**响应会被浏览器拦，但**写**请求不受 CORS 限制。

结论：上传 CSRF 目前主要靠"浏览器默认 Lax"这一层，属于偶然而非设计。

---

## 二、威胁场景

**S1 上传 CSRF（本次 review 的直接对象）**

攻击者在第三方页面放一个自动提交的 `<form enctype="multipart/form-data" method="POST" action="https://站点/index.php/attach/app/upload">`，附带一个文件。受害者的 Cookie 被带上（若 SameSite 缺失且浏览器较老，或未来改成 `None`），服务端就会在受害者账号下创建附件：消耗配额、污染附件表、可伪造 `refType/refId` 绑定到任意业务 ID。攻击者读不到响应，但副作用已经发生。

**S2 GET 型写操作**

Lax 不拦顶层导航。任何"点链接即生效"的接口（收藏、删除、开始考试、提交答案等，需清点）都可以用 `window.location` 或 302 跳转触发。

**S3 登录 CSRF**

诱导受害者登录攻击者账号，之后的答题记录、上传文件都落在攻击者账号里。需要在登录表单本身加 token。

**S4 CORS 误配放大**

一旦 `$config->domain` 被配成 `*` 或攻击者可控域，配合 `Allow-Credentials: true`，跨站不仅能写还能读。浏览器会拒绝 `*` + credentials 的组合，但配置成具体攻击域时不会。

---

## 三、方案选型

采用 **A（Session 同步器令牌）为主 + D（SameSite / Origin / 方法约束）为纵深**，不采用纯 Double-Submit Cookie。

| 方案 | 结论 | 原因 |
| --- | --- | --- |
| A. Session 同步器令牌 | **主方案** | 服务端有 Redis Session，零额外存储；token 与 Session 绑定，子域无法伪造 |
| B. Double-Submit Cookie | 不采用 | 项目存在多子域可能，子域可写父域 Cookie，存在 Cookie tossing 风险 |
| C. 仅自定义头 | 不单独使用 | 能挡表单，但挡不住未来任何放宽；且 GET 写操作完全无解 |
| D. SameSite=Strict + Origin 校验 + 只允许 POST | **纵深** | 成本低，但会误伤外链跳转，不能作为唯一防线 |

### 3.1 Token 规则

- 生成：`bin2hex(random_bytes(32))`，64 字符。
- 存储：Session key `_csrf_token`；匿名会话也生成，供登录页使用。
- 比对：`hash_equals()`，禁止 `==`。
- 轮换：登录成功、退出、权限变更时重新生成；**不按请求轮换**（否则多标签页互相踢）。
- 生命周期：跟随 Session（Redis TTL 7200s），过期重新生成。

### 3.2 传输与校验

- AJAX / fetch：请求头 `X-CSRF-Token`。
- 普通表单 / multipart：隐藏字段 `_token`。
- 服务端读取顺序：Header → `$_POST['_token']` → `$_GET['_token']`（仅兼容，不推荐）。
- 校验范围：所有 `POST / PUT / PATCH / DELETE`；以及清点出来的"GET 但有副作用"的路由（见任务 P0-1）。
- 失败响应：`403`，JSON 请求返回 `{"code":403,"error":"CSRF token invalid"}`，页面请求走 `ErrorPage::render(403)`；同时写一条日志（session id 摘要 + 路由 + IP + UA）。

### 3.3 豁免清单（必须显式配置，默认不豁免）

| 路径 | 处理 |
| --- | --- |
| 支付宝 / 微信支付异步通知 | 豁免 token，改为**验签 + 金额/订单号校验**（本来就该做） |
| ACME `.well-known` | Web 层已放行，不进框架 |
| CLI / 定时任务 | 不走 HTTP，天然无 CSRF |
| 健康检查 / 探活 | 只读 GET，无需 |

**上传接口不豁免**，它就是本次要保护的对象。

### 3.4 纵深措施

1. Session Cookie 显式设置：`HttpOnly=On`、`SameSite=Lax`（后台可考虑 `Strict`）、HTTPS 下 `Secure=On`；不要依赖 php.ini 默认值。
2. `token` Cookie 保持 JS 可读（现有前端要用），但限制 `Path=/`、`SameSite=Lax`。
3. 写操作只允许 POST；GET 命中写路由直接 405。这一条能独立消掉 S2 的一大半。
4. 有 `Origin` 头时校验必须等于站点源；无 `Origin` 时校验 `Referer` 同源；两者都缺失时，仅对非浏览器 UA 放行（或直接拒绝，按灰度结果定）。
5. CORS 改为**白名单精确匹配** `$config->domain`，为空时不下发 `Access-Control-Allow-Origin`，不要下发空串头。

---

## 四、接入点

| 层 | 文件 | 改动 |
| --- | --- | --- |
| 工具 | `lib/Utils/Csrf.php`（新增） | `token()` 取/生成、`validate(?string)`、`rotate()`、`isExempt(string $route)` |
| 流程 | `lib/Core/Flow/Csrf.php`（新增） | 在 `handle()` 里做方法判断、豁免判断、token 校验；失败 `error([...403])` |
| 注册 | `boot/boot.php:38` | `Router::regFlow(['Init','Csrf'])`（Init 在外层，先设头再校验） |
| 注入 | 不需要改模板 | token 通过 `XSRF-TOKEN` Cookie 下发（Session 为真值），前端读取后放请求头；不写 HTML，避免 19 个 `LayOut.tpl` 逐一改与页面缓存串号 |
| 前端 | `resources/components/core/pe-request.js` | `_buildHeaders()` 读取 `XSRF-TOKEN` Cookie，自动加 `X-CSRF-Token` |
| 前端 | `resources/components/base/pe-thumb.js:483` | 上传改为走 `Pe.request`，或手动加 token 头 / `FormData.append('_token', ...)` |
| 前端 | `resources/components/base/pe-upload.js` | 同上，确认其上传实现是否也绕过了 `Pe.request` |
| 表单 | 所有 `<form method="post">` 模板 | 加隐藏字段 `_token`；可做一个 Tpl 函数 `csrf_field()` 统一输出 |
| 配置 | `lib/Config/Site/Cookie.php` + `lib/Config/Site/Site.php` | 显式 `samesite/httponly/secure`；CORS 白名单 |
| 文档 | `doc/CSRF-写操作清单.md`（新增） | 清点结果：路由、方法、是否豁免、负责人 |

### 关键设计点

- **匿名会话**：登录页也要 token，`Csrf` 流程里若无 Session 则 `SessionProvider::start()`。这会为匿名访客创建 Redis Session，需要评估量级（当前 Session TTL 2h，问题不大）。
- **页面缓存**：token 写进 HTML 后，页面不能被 CDN/代理缓存。当前无 CDN，但要在响应头加 `Cache-Control: no-store`（至少对含 token 的 HTML）。
- **多标签页**：token 稳定在 Session 内，不做一次性消费；只有登录/登出才轮换。
- **灰度**：第一周只记录不拦截（`CSRF_ENFORCE=false`），观察误杀；确认后切强制。避免一次性打断所有老表单。

---

## 五、任务清单

### P0（必须，约 2.5–3 人日）

| # | 任务 | 产出 | 验收 |
| --- | --- | --- | --- |
| 1 | 清点全部写操作路由：扫控制器里的 `insert/update/delete/set/` 与 `$_GET` 写用法 | `doc/CSRF-写操作清单.md` | 每个写接口标注方法、是否已用 POST、是否需豁免 |
| 2 | 实现 `Csrf` 工具类与 `Csrf` 流程 | 代码 | 单测：生成/校验/轮换/过期 |
| 3 | `boot.php` 注册全局流程 + 豁免表 | 代码 | 未登录首页、登录页正常；支付回调不受影响 |
| 4 | `pe-request.js` 自动带头；上传/导出裸 `fetch` 补头 | 代码 | 任意 AJAX 写请求带上 `X-CSRF-Token` |
| 5 | `pe-thumb.js` / `pe-upload.js` 上传接入 token | 代码 | 上传成功；去掉 token 后 403 |
| 6 | 表单隐藏字段 `_token`（登录、会员增改、后台表单） | 模板 | 关掉 JS 也能提交 |
| 7 | 联调与回归 | 测试记录 | 见下方验收用例 |

### P1（紧接着，约 1 人日）

| # | 任务 | 说明 |
| --- | --- | --- |
| 8 | 写操作只允许 POST，GET 命中写路由 405 | 先按清单改前端链接为表单/JS |
| 9 | Session Cookie 显式 `HttpOnly + SameSite=Lax + Secure(HTTPS)` | 已完成：由 `SessionCookie` 统一设置，见 `doc/Session规范化.md` |
| 10 | `Origin / Referer` 同源校验（作为第二道） | 允许配置关闭，避免反向代理丢头误杀 |
| 11 | CORS 白名单精确匹配，空值不下发 | `Init.php:17` |
| 12 | CSRF 失败日志 + 告警阈值 | 便于发现扫描与误配 |

### P2（可选）

| # | 任务 |
| --- | --- |
| 13 | `__Host-` 前缀 Cookie（需全站 HTTPS） |
| 14 | 后台管理端 Token 与前台隔离（不同 Session key） |
| 15 | 自动化安全用例进 CI（cross-site form 模拟） |

---

## 六、验收用例

| 场景 | 期望 |
| --- | --- |
| 第三方页面自动提交 multipart 到 `/attach/app/upload`，不带 token | 403，库中无新记录 |
| 同源 fetch 上传，不带 token | 403 |
| 同源 fetch 上传，带正确 token | 200 |
| 表单 POST 带 `_token` | 200 |
| 登录后旧 token 再提交 | 403（已轮换） |
| 两个标签页同时提交 | 均 200 |
| 顶层 GET 访问写接口 | 405（P1 后） |
| 支付异步通知 | 正常处理（豁免 + 验签） |
| 匿名访问首页 / 登录页 | 200，下发 `XSRF-TOKEN` |
| 灰度期 | 无误杀或误杀可解释 |

---

## 七、边界（这份方案不解决什么）

1. **不防 XSS**。token 存在页面里，XSS 可以直接读走；XSS 是比 CSRF 更高一级的问题，需要模板转义 + CSP 单独治理。
2. **不防点击劫持**。已有 `X-Frame-Options: SAMEORIGIN`，不在本方案范围。
3. **不防重放**。token 不是一次性的，同一 Session 内可重复使用；需要防重放的接口（支付、提交试卷）应另加幂等键/业务状态机。
4. **不替代支付回调验签**。豁免 token 的前提是签名、金额、订单状态三重校验到位。
5. **不覆盖 GET 只读接口**。读接口不应有副作用；如果清点发现"读接口偷偷写库"，先改接口语义，不要靠 CSRF 兜。
6. **不解决老浏览器 / 非浏览器客户端**。SameSite 默认值、Origin 头缺失都依赖客户端行为；API 客户端应改用 Bearer Token，而不是 Cookie。
7. **不改变现有权限模型**。CSRF 只证明"请求来自本站页面"，不证明"这个用户有权限"；两者必须同时存在。
8. **不处理子域 Cookie 注入**。需要 `__Host-` 前缀或收紧 DNS，属于部署层。
9. **不解决 DoS / 配额 / 病毒扫描**。这些是上传面的另外三条线，见安全 review 的"局限性"部分。

---

## 八、风险与回滚

| 风险 | 应对 |
| --- | --- |
| 老表单没有 token，上线即 403 | 先灰度 log-only 一周；按路由统计缺失率，补完再强制 |
| 支付回调被误拦 | 豁免表 + 上线前沙箱回调验证；保留一键关闭开关 |
| 反向代理吞 `Origin/Referer` | 第二道校验可配置关闭，主校验仍是 token |
| 匿名 Session 增多 | 只对 GET 页面生成 token；Redis 容量评估，TTL 2h |
| 多标签页 token 失效 | 不按请求轮换；只在登录/登出轮换 |
| 页面被缓存导致 token 串号 | HTML 响应加 `no-store`；确认无反代缓存 |

---

## 九、P0 实施记录（2026-12-06）

### 9.1 落地文件

| 文件 | 类型 | 说明 |
| --- | --- | --- |
| `lib/Config/Site/Csrf.php` | 新增 | `enforce` 开关、Cookie/Header 名、Cookie 属性、豁免路由、日志路径 |
| `lib/Utils/Csrf.php` | 新增 | `token/rotate/validate/ensureCookie/isExempt/logFailure`；启动 Session 前设置 Cookie 属性 |
| `lib/Core/Flow/Csrf.php` | 新增 | 全局流程：GET 只下发 Cookie；非安全方法校验 Header/`_token`；豁免直放 |
| `boot/boot.php` | 改 | `regFlow(['Init','Csrf'])` |
| `lib/Auth/Auth.php` | 改 | 登录、登出后 `Csrf::rotate()` |
| `resources/components/core/pe-request.js` | 改 | 统一读取 Cookie 并加 `X-CSRF-Token` |
| `resources/components/core/pe-utils.js` | 改 | 新增 `Pe.utils.getCsrfToken()` 供内联脚本使用 |
| `resources/components/base/pe-thumb.js` | 改 | 上传补 `X-CSRF-Token` |
| `resources/components/base/pe-editor.js` | 改 | 上传补 `X-CSRF-Token` |
| `app/Exam/Tpls/Master/History.tpl` | 改 | 导出改用 `request.post(...{responseType:'blob'})`，自动带头 |
| `app/Exam/Tpls/Master/Paper1.tpl` | 改 | 废文件，仅补 `X-CSRF-Token` |
| `doc/CSRF-写操作清单.md` | 新增 | 131 个写 action 的模块汇总与重点路由 |

**没有改**：19 个 `LayOut.tpl`、数据库结构、php.ini。Session 驱动在 CSRF P0 时未改，2026-12-06 已单独规范化，见 `doc/Session规范化.md`。

### 9.2 行为

- 每次请求下发 `XSRF-TOKEN`（`Path=/compe12`、`SameSite=Lax`、非 HttpOnly、HTTPS 下 Secure）。
- PHPSESSID 显式设置 `HttpOnly`、`SameSite=Lax`、`Path=/`（与 `Cookie::queue(session_name())` 保持一致，避免轮换时出现同名双 Cookie）。
- POST/PUT/PATCH/DELETE：Header `X-CSRF-Token` 或 `_token` 必须与 Session 值一致，否则 403「页面已过期，请刷新后重试」。
- 登录成功、登出后 token 轮换。
- 豁免：`trade/app/alipay/notify`、`trade/app/wechat/notify`、`trade/app/wechat/index`。

### 9.3 开关

```php
// lib/Config/Site/Csrf.php
'enforce' => false, // 灰度：只写 storage/logs/csrf.log，不拦截
'enforce' => true,  // 强制：校验失败返回 403
```

上线顺序：先 `false` 观察一周 `storage/logs/csrf.log`，按 `路由 + hasToken` 统计补齐裸请求，再切 `true`。

### 9.4 验证结果

| 用例 | 结果 |
| --- | --- |
| 新会话响应头 | `PHPSESSID=...; path=/; HttpOnly; SameSite=Lax`；`XSRF-TOKEN=...; path=/compe12; SameSite=Lax` |
| 日志模式：上传无 token | 200，写入 `csrf.log`（`hasToken=0`） |
| 日志模式：上传带 token | 200 |
| 强制模式：上传无 token | 403 |
| 强制模式：上传错误 token | 403 |
| 强制模式：上传正确 token | 200 |
| 登录 POST 无 token | 403 |
| 支付宝 `notify` 无 token | 200（豁免生效，未触发 CSRF 拦截） |
| 公开附件直链 | 200 |

测试产生的附件记录与文件已清理，`x2_attach` 恢复 9 条。

### 9.5 已知缺口

1. `enforce=false`，当前只记录不拦截。
2. GET 型写操作未迁移，Router 不限制方法；清单见 `doc/CSRF-写操作清单.md` 第四节，P1 改为 POST + 405。
3. 仅覆盖浏览器 Cookie 会话；未来若有 Bearer/API 客户端，应走独立鉴权，不适用本方案。
4. 页面若被缓存，Cookie 不受影响；但 `XSRF-TOKEN` 每次请求重发，属于正常开销。
