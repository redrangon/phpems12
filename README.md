# PHPEMS 在线考试系统（compe12）

PHPEMS 是一套基于自研 MVC 框架的在线考试 / 教育管理系统，包含前台学习与考试、后台管理、手机端页面，以及题库、课程、证书、订单、附件等模块。

- 项目包名：`phpems/phpems`
- 当前版本：`12.0.0`
- 运行方式：PHP 单入口 + 前端控制器 + DI + Flow 中间件 + 自研模板引擎
- 前端：原生 ES Module + Web Components（Lit），通过 importmap 直接加载，**没有 npm 打包步骤**

## 技术栈

- PHP `>= 8.2`（当前开发环境使用 PHP 8.5.x）
- MySQL 8.0+，字符集 `utf8mb4`
- Redis（默认用于 Session，也可用于缓存 / 队列）
- Apache 2.4 + `mod_rewrite`，或 Nginx 1.18+
- Composer 2.x

### PHP 扩展

```text
pdo, pdo_mysql, redis, json, mbstring, fileinfo, gd,
openssl, zip, curl, simplexml, dom, libxml, ctype
```

## 目录结构

```text
app/                 业务模块（Master=后台，App=前台，Phone=手机端）
boot/                启动文件：boot.php（Web）、cli.php（CLI）、helpers.php
cli/                 命令行生成器与脚本
doc/                 框架与业务文档
lib/                 框架内核：Router、DI、Flow、DB、Session、Tpl 等
resources/           前端组件、样式、字体、图片（无构建步骤）
secret/              支付证书、WASM 密钥等敏感文件
storage/             运行时目录：日志、模板编译缓存、附件、人脸照片、临时文件
task/                定时任务与队列 worker
vendor/              Composer 依赖（不要手工修改）
db.sql               数据库结构 + 演示数据
index.php            Web 单入口
.htaccess            Apache 重写与访问控制
nginx.md             Nginx 部署配置说明
```

## 安装

### 1. 准备代码

将项目放到 Web 根目录下。当前仓库默认按子目录方式部署：

```text
D:\wwwroot\default\compe12     # Windows 示例
/var/www/html/compe12          # Linux 示例
```

对应的访问地址为：

```text
http://<host>/compe12/
```

如果部署在独立域名根目录，需要同时修改：

- `.htaccess` 的 `RewriteBase`
- `lib/Config/Site/Site.php` 的 `basePath`
- Nginx 配置中的 `/compe12/` 前缀

### 2. 安装 Composer 依赖

在项目根目录执行：

```bash
composer install
```

生产环境可以只安装运行时依赖：

```bash
composer install --no-dev --optimize-autoloader
```

项目已经包含 `composer.lock`，不要随意升级依赖版本。

### 3. 初始化数据库

先创建数据库：

```sql
CREATE DATABASE `com12`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_520_ci;
```

再导入结构：

```bash
mysql -u root -p com12 < db.sql
```

注意：

- `db.sql` 包含 `DROP TABLE` 语句，**不要直接导入已有生产数据的库**。
- `db.sql` 里带有演示用户和演示业务数据，正式环境应删除或改密。
- 如果数据库名不是 `com12`，需要同步修改 `lib/Config/DataBase/MySql.php` 中的 `database`。

### 4. 修改配置

配置文件位于 `lib/Config/`，都是 PHP 数组配置。

#### 数据库

编辑 `lib/Config/DataBase/MySql.php`：

```php
'host' => '127.0.0.1',
'port' => '3306',
'user' => '数据库用户名',
'password' => '数据库密码',
'database' => 'com12',
'charset' => 'utf8mb4',
'tablePrefix' => 'x2_',
```

#### Redis 与 Session

编辑 `lib/Config/DataBase/Redis.php`：

```php
'host' => '127.0.0.1',
'port' => 6379,
'password' => '',
'database' => 0,
```

默认 Session 驱动是 Redis，配置在 `lib/Config/Site/Session.php`：

```php
'driver' => 'redis',
'lifetime' => 7200,
'cookie' => [
    'path' => '/',
    'httponly' => true,
    'samesite' => 'Lax',
],
```

如果只是单机临时使用、没有 Redis，可以改为 `native`，但多台 Web 节点必须使用共享 Session（Redis），否则会出现登录态丢失、CSRF 随机失败。

#### 站点地址

编辑 `lib/Config/Site/Site.php`：

```php
'baseUri' => 'https://你的域名',
'basePath' => '/compe12/',
'debug' => false,
```

- `basePath` 必须和实际访问路径一致；如果部署在根目录，改为 `/`。
- 生产环境保持 `debug=false`，避免异常信息直接返回给用户。
- 反向代理终止 HTTPS 时，确认 PHP 能正确识别 HTTPS，否则 Session / CSRF Cookie 的 `secure` 判断可能不符合预期。

#### 邮件、支付、人脸、AI（按需）

以下配置默认带有开发示例值，**上线前必须替换为自己的密钥，不用的功能建议关闭**：

- `lib/Config/Site/Mail.php`：SMTP 邮件
- `lib/Config/Pay/Pay.php`：支付宝 / 微信支付
- `lib/Config/Site/Face.php`：人脸识别
- `lib/Config/Site/AI.php`：AI 接口

支付证书放在 `secret/pay/` 下，不要提交到公开仓库，也不要允许 Web 直接访问。

#### CSRF

`lib/Config/Site/Csrf.php` 当前默认开启强制校验：

```php
'enforce' => true,
```

非 `GET/HEAD/OPTIONS` 请求需要携带：

- 请求头：`X-CSRF-Token`
- 或表单字段：`_token`

前端 `resources/components/core/pe-request.js` 会自动处理；外部接口调用需要自行读取 `XSRF-TOKEN` Cookie 并带请求头。支付异步通知已在 `exempt` 中豁免，不能依赖 CSRF，必须靠支付平台验签。

### 5. 目录权限

以下目录必须可写：

```text
storage/
  attach/
  cert/
  face/
  logs/
  templates/
  tmp/
```

Linux 示例（按实际运行用户调整）：

```bash
chown -R www-data:www-data storage
find storage -type d -exec chmod 775 {} \;
find storage -type f -exec chmod 664 {} \;
```

Windows 下给 Apache / PHP 运行账户授予 `storage` 的修改权限即可。

`storage/templates` 是模板编译缓存，首次访问会自动生成；如果不可写，页面会报模板编译或写入失败。

### 6. Web 服务器配置

#### Apache

需要：

- 开启 `mod_rewrite`
- 允许 `.htaccess` 生效，例如 `AllowOverride All`
- `DocumentRoot` 指向 `compe12` 的父目录（当前 `.htaccess` 使用 `RewriteBase /compe12`）

当前 `.htaccess` 已经包含：

- 静态资源白名单
- 源码 / 配置 / 日志 / 证书 / 点文件拒绝
- `storage` 目录保护
- 单入口重写

如果部署到根目录，把 `.htaccess` 中的 `RewriteBase /compe12` 改为 `RewriteBase /`，并同步调整 `Site.basePath`。

#### Nginx

Nginx 不读取 `.htaccess`，请直接参考仓库根目录的 `nginx.md`。

关键点：

- `root` 指向 `compe12` 的父目录
- `try_files` 最后落到 `/compe12/index.php`
- 拒绝 `app/`、`lib/`、`boot/`、`vendor/`、`storage/`、`secret/` 等目录
- `client_max_body_size` 与上传上限保持一致
- `fastcgi_pass` 按实际 PHP-FPM 监听地址填写

### 7. PHP 配置建议

如果使用较大的附件上传，调整 `php.ini`：

```ini
upload_max_filesize = 512M
post_max_size = 512M
max_execution_time = 300
date.timezone = Asia/Shanghai
```

当前公开附件上限为 500MB，私有附件上限为 10MB；Nginx / Apache / PHP 的限制需要一起调整。

## 使用说明

### 访问入口

- 前台：`http://<host>/compe12/`
- 后台：`http://<host>/compe12/index.php/exam/master`
- 手机端：从前台手机入口进入，登录路由为 `index.php/user/phone/login`

首次登录后请立即修改演示账号密码，并按需要删除 `db.sql` 中的演示用户和演示业务数据。

### 接口调用

系统默认返回 JSON，路由格式为：

```text
/{module}/{type}/{controller}/{action}
```

例如：

```text
index.php/exam/app/question/data
index.php/exam/master/basic/item
```

写操作需要携带 CSRF Token。浏览器端使用 `pe-request.js` 即可；服务端到服务端调用时，先请求页面或接口获取 `XSRF-TOKEN` Cookie，再在后续请求中带 `X-CSRF-Token` 请求头。

### 定时任务与队列

```bash
# 单次执行调度任务（推荐配合系统计划任务）
php task/scheduler.php once

# 持续运行调度器（仅调试）
php task/scheduler.php

# 队列 worker
php task/worker.php default
php task/worker.php email 50 256

# 停止
php task/stoper.php
```

这些脚本只能通过 CLI 运行，`boot/cli.php` 会拒绝 Web 直接访问。

### 开发与测试

```bash
composer test
composer test:unit
composer test:integration
composer test:coverage
composer analyze
```

注意：当前仓库尚未包含 `tests/` 和 `phpunit.xml`，上述测试命令是预留入口，运行前需要先补齐测试骨架。

前端没有 npm 构建步骤。修改 `resources/` 下的组件、样式或 JS 后，直接刷新浏览器即可；生产环境注意静态资源缓存。

## 注意事项

1. **不要提交真实密钥**  
   `lib/Config/`、`secret/` 中可能包含数据库、邮件、支付、人脸或 AI 密钥。仓库中的示例值不能直接用于生产，上线前全部替换。

2. **不要部署敏感文件**  
   `db.sql`、`AGENTS.md`、`scan.md`、`nginx.md`、`MiniMind代码详解注释.md`、`.git/`、`.idea/` 等不应出现在公开 Web 目录中。当前 `.htaccess` / Nginx 规则会拦截，但发布包最好直接剔除。

3. **`storage/` 不能整体公开**  
   `storage/templates` 是编译后的 PHP 模板，`storage/logs` 有运行日志，`storage/face` 有生物特征照片。只允许访问 `storage/attach/public/` 等明确白名单目录。

4. **人脸照片目前是临时放行**  
   当前前端直接通过 URL 引用 `storage/face/` 图片，生产环境建议改为控制器鉴权输出，然后移除该目录的静态白名单。

5. **Session 与多节点**  
   默认 Redis Session 适合多节点；如果改成 `native` 文件 Session，只能保证单机一致，负载均衡下会出现登录态和 CSRF 随机失效。

6. **CSRF 日志**  
   `storage/logs/csrf.log` 记录 CSRF 校验失败。上线初期可以先观察日志，确认没有误杀后再保持 `enforce=true`。

7. **上传安全**  
   当前公开附件允许较大文件，并允许 zip / rar / Office 文档；如果业务不需要，建议收紧 `lib/Config/Site/Attach.php` 的 `maxSize` 和 `mimes`，并同步调整 Web 服务器上传限制。

8. **HTTPS**  
   生产环境建议全站 HTTPS，并确认 Session Cookie 的 `secure` 行为符合预期；反向代理场景要确保 PHP 能识别原始协议。

## 常见问题

### 首页 404 / 路由全部 404

- Apache 未开启 `mod_rewrite`
- `AllowOverride` 未允许 `.htaccess`
- `RewriteBase` 与实际子目录不一致
- Nginx 未配置 `try_files` 到 `index.php`

### 502 / 500

- PHP-FPM 未启动或 `fastcgi_pass` 地址错误
- PHP 版本低于 8.2
- 缺少 `redis`、`pdo_mysql`、`gd` 等扩展
- `storage/` 不可写
- 查看 `storage/logs/error.log` 和 Web 服务器错误日志

### 登录后马上掉线 / CSRF 随机失败

- Redis 未连接，Session 写入失败
- 多节点使用了本地 `native` Session
- `basePath`、Cookie `path` 与实际访问路径不一致
- 反向代理下 HTTPS 判断错误，Cookie 未正确发送

### 页面提示模板编译失败

- `storage/templates` 不可写
- 检查目录所有者和权限
- 删除该目录下的旧编译缓存后重试

### 上传 413 / 上传失败

- Nginx `client_max_body_size` 太小
- PHP `upload_max_filesize` / `post_max_size` 太小
- `lib/Config/Site/Attach.php` 中的 `maxSize` 或 `mimes` 限制
- `storage/attach/` 不可写

## 相关文档

- `AGENTS.md`：项目结构、框架机制、开发约定
- `nginx.md`：Nginx 部署与安全配置
- `doc/controller.md`：控制器与路由
- `doc/model.md`：模型与查询
- `doc/plugin.md`：插件机制
- `doc/Session规范化.md`：Session 驱动与 Cookie 约定
- `doc/CSRF防护方案.md`：CSRF 流程与接入方式
- `task/任务系统 CLI 脚本使用文档.md`：任务与队列
