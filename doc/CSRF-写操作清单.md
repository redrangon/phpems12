# CSRF 写操作清单（compe12）

> 生成时间：2026-12-06
> 方法：扫描 `app/*/Controller/*/*.php` 的 public action，命中 `insert/update/delete/save/remove/set/add/modify/create` 视为写操作。
> 说明：启发式结果，含少量误报（如验证码生成、统计刷新）；这里用于圈定范围，最终以后续逐个调用点核对为准。

---

## 一、汇总

| 模块 | 写操作方法数 | 主要入口 |
| --- | ---: | --- |
| Exam / Master | 40 | 题库、试卷、考试计划、成绩、题型、章节、设置 |
| Course / Master | 18 | 课程、章节、价格、学员 |
| Exam / App | 15 | 收藏、答题、会话、交卷、重考、人脸 |
| User / App | 11 | 登录、注册、找回密码、资料、密码、充值 |
| User / Master | 11 | 用户、分组、设置、金币 |
| Cert / Master | 10 | 证书、发证名单、审核 |
| Content / Master | 6 | 栏目、内容 |
| Task / Master | 6 | 任务、排程 |
| Course / App | 5 | 学习进度、完成、购买、人脸 |
| Member / Master | 4 | 会员增删改、Excel 导入 |
| Trade / Master | 3 | 订单支付、取消、删除 |
| Trade / App | 1 | 订单取消 |
| Core / Utils | 1 | 验证码（误报） |
| **合计** | **131** | |

---

## 二、重点路由（必须覆盖）

| 路由 | 方法 | 现状 | 处理 |
| --- | --- | --- | --- |
| `attach/app/upload/index` | POST | 裸 `fetch`（`pe-thumb`、`pe-editor`） | 已补 `X-CSRF-Token` |
| `user/app/login/index` | POST | 走 `Pe.request` | token 自动携带；登录成功后轮换 |
| `user/app/register/register` | POST | 走 `Pe.request` | 自动携带 |
| `user/app/forgot/findpassword` | POST | 走 `Pe.request` | 自动携带 |
| `exam/app/favor/favor` / `unfavor` | POST | 走 `Pe.request` | 自动携带 |
| `exam/app/exercise/answer` / `progress` | POST | 走 `Pe.request` | 自动携带 |
| `exam/app/session/save` / `draw` / `delete` | POST | 走 `Pe.request` | 自动携带 |
| `exam/master/history/export` | POST | 走 `Pe.request`（`History.tpl`，blob） | 自动携带 |
| `exam/master/paper/export` | POST | 裸 `fetch`（`Paper1.tpl`，废文件） | 已补 token 头 |
| `member/master/member/add` / `modify` / `delete` / `import` | POST | `Pe.request` / `tablePager` | 自动携带 |
| `user/master/coin/save` | POST | `Pe.request`（`User.tpl`） | 自动携带；服务端已限制 POST |
| `trade/app/alipay/notify` | POST | 服务端回调 | **豁免**，靠验签 |
| `trade/app/wechat/notify` | POST | 服务端回调 | **豁免**，靠验签 |
| 其余 Master 增删改 | POST | `Pe.request` / `tablePager` | 自动携带 |

---

## 三、已确认走统一请求的前端入口

- `resources/components/core/pe-request.js`：所有 `Pe.request` 调用自动加头。
- `resources/components/model/tablepager.js`、`dynamicpager.js`：内部使用 `Pe.request`。
- `resources/components/base/pe-form.js`：表单序列化后走 `Pe.request`（提交类表单）。
- 两个裸上传：`pe-thumb.js`、`pe-editor.js` 已单独补头。
- 导出：`Exam/Master/History.tpl` 已改用 `request.post(url, body, {responseType:'blob'})`，自动带 token；`Exam/Master/Paper1.tpl` 为废文件，暂只补头。
- `User/Master/Coin/Save`：新增 `User.tpl` 积分充值入口，走 `Pe.request`；服务端已限制仅 POST。

---

## 四、需要人工复核的 GET 型写操作

Router 不限制 HTTP 方法，任何 action 都能被 GET 调用。以下类型需要逐个确认前端是否用链接/`window.location` 触发；是则 P1 改为 POST：

| 模块 | 待复核 action |
| --- | --- |
| Exam / App | `Session/Drop`、`Session/Recover`、`Session/ReTest`、`History/Delete`、`Favor/UnFavor` |
| Exam / Master | `History/Delete`、`Feed/Sign`、`Paper/Delete`、`Question/Delete`、`Member/Delete` |
| Course / App | `Course/Finish`、`Subject/Buy` |
| Course / Master | `Member/Delete`、`Price/Delete`、`Category/delete` |
| Cert / Master | `Cert/delete`、`Member/Delete`、`Member/Verify` |
| Content / Master | `Category/delete`、`Content/delete` |
| User / App | `Index/cancelVerify`、`History` 相关删除 |
| User / Master | `User/Modify`、`Group/Modify` |
| Task / Master | `Task/delete`、`Schedule/delete` |
| Trade / App | `Order/Cancel` |

处理原则：**有副作用的动作一律 POST**；GET 只做展示。若业务必须用链接，改成带 token 的表单或 JS POST。

---

## 五、豁免

| 路由 | 理由 | 补偿控制 |
| --- | --- | --- |
| `trade/app/alipay/notify` | 支付宝服务端回调，无浏览器 Cookie | 验签 + 订单号 + 金额 |
| `trade/app/wechat/notify` | 微信支付回调 | 同上 |
| `trade/app/wechat/index` | 兼容入口，若确认不是回调则从豁免表移除 | 待确认 |

---

## 六、后续

1. P0 灰度期（`enforce=false`）观察 `storage/logs/csrf.log`，按路由统计缺失 token 的调用点。
2. 补齐所有裸 `fetch` / `XMLHttpRequest`；当前剩 2 处上传（`pe-thumb`、`pe-editor`）与 1 处废文件导出（`Paper1.tpl`），`History.tpl` 已统一。
3. P1 将第四节路由改为 POST，并在 `Csrf` 流程里对 GET 写路由直接 405。
4. 每次新增控制器时，把写 action 追加到本清单。
