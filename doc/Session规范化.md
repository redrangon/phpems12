# Session 规范化

> 实施日期：2026-12-06
> 目标：适配 PHP 8.5，移除 `session_set_save_handler()` 多回调写法与 `@` 抑制，统一 Session 初始化、Cookie 属性与 Redis 存储。

## 一、背景

PHP 8.5 对 `session_set_save_handler()` 的 6/9 个回调参数写法给出弃用提示：

```
Deprecated: session_set_save_handler(): Providing individual callbacks
instead of an object implementing SessionHandlerInterface is deprecated
```

当前实现 `lib/Session/Drivers/RedisSessionDriver.php` 仍在用回调数组，并在 `Csrf`、`NativeSessionDriver` 里各写一套 `session_set_cookie_params`，存在三个问题：

1. PHP 9 将移除回调写法，升级会直接失败；
2. Cookie 属性依赖调用顺序，只有走过 `Csrf` 流程的请求才有 HttpOnly/SameSite；
3. PHP 回调的 `destroy(string $id)` 与应用层 `destroy()` 同名，只能靠 `destroyHandler()` 绕开。

## 二、结构

```
SessionProvider（初始化 + 应用层静态入口）
├── RedisSessionDriver（应用层 API：get/set/delete/clear/regenerateId/destroy）
│   └── RedisSessionHandler（PHP SessionHandlerInterface + SessionUpdateTimestampHandlerInterface）
└── NativeSessionDriver（应用层 API，文件存储）
```

- `SessionProvider::init()` 在 `boot/boot.php` 中调用，早于 `HookProvider::boot()` 和 `Router::dispatch()`；
- 初始化时只注册处理器，不启动 Session；第一次 `start()` 才 `session_start()`；
- Cookie 属性统一由 `SessionCookie::apply()` 设置；
- `Csrf::ensureSession()` 只调 `SessionProvider::start()`。

## 三、文件

### 新增

| 文件 | 说明 |
| --- | --- |
| `lib/Config/Site/Session.php` | 驱动、TTL、前缀、Cookie 参数 |
| `lib/Session/SessionCookie.php` | `PHPSESSID` 的 path/domain/secure/httponly/samesite |
| `lib/Session/Handlers/RedisSessionHandler.php` | Redis 会话处理器 |

### 修改

| 文件 | 说明 |
| --- | --- |
| `lib/Session/Drivers/RedisSessionDriver.php` | 删除回调注册与 `destroyHandler`，改对象注册 |
| `lib/Session/Drivers/NativeSessionDriver.php` | 去掉构造期启动，统一 Cookie 设置 |
| `lib/Session/SessionProvider.php` | 新增 `init()`，固定初始化时机 |
| `lib/Utils/Csrf.php` | 删除重复的 `session_set_cookie_params` |
| `boot/boot.php` | 显式初始化 SessionProvider |

## 四、配置

`lib/Config/Site/Session.php`：

```php
'driver' => 'redis',
'lifetime' => 7200,          // 服务端 TTL / gc_maxlifetime
'prefix' => 'sess:',
'cookie' => [
    'lifetime' => 0,         // 浏览器会话 Cookie
    'path' => '/',
    'domain' => '',
    'secure' => null,        // null = 按 HTTPS 自动判断
    'httponly' => true,
    'samesite' => 'Lax',
],
```

注意：`PHPSESSID` 的 `path` 必须保持 `/`，与 `Disclose` 中
`Cookie::queue(session_name(), session_id(), 60)` 的默认 path 一致，避免轮换时出现两个同名 Cookie。
`XSRF-TOKEN` 仍由 `Csrf` 管理，path 为 `/compe12`。

## 五、处理器行为

`RedisSessionHandler` 实现：

```php
interface SessionHandlerInterface {
    public function open(string $path, string $name): bool;
    public function close(): bool;
    public function read(string $id): string|false;
    public function write(string $id, string $data): bool;
    public function destroy(string $id): bool;
    public function gc(int $max_lifetime): int|false;
}
```

- `read`：`GET sess:<id>`，缺失返回 `''`；
- `write`：`SETEX sess:<id> <lifetime> <data>`；
- `destroy`：`DEL sess:<id>`；
- `gc`：返回 `0`，Redis 按 TTL 自动过期；
- `validateId`：`EXISTS sess:<id>`，为后续 strict mode 预留；
- `updateTimestamp`：`EXPIRE sess:<id> <lifetime>`，配合 `session.lazy_write=1` 续期。

`session_set_save_handler($handler, true)` 第二个参数为 `true`，保证请求结束时执行 `session_write_close()`。

## 六、验收记录

### 6.1 语法与弃用

PHP 8.5 CLI，`error_reporting=E_ALL`：

- 8 个改动文件 `php -l` 全部通过；
- 初始化、启动、读写、轮换过程中无 `Deprecated: session_set_save_handler`；
- 无 `Session save handler cannot be changed` 警告。

### 6.2 读写与轮换

CLI 冒烟（`session-smoke.php`）：

```json
{
  "old": "f51b9ce949dc156a0eb3edd47ff5146d",
  "new": "cb682b053ad0ded17d90b0b4f96953d3",
  "old_ttl": 60,
  "old_exists_after_regen": 0,
  "new_ttl": 60,
  "new_has_probe": true
}
```

结论：`session_regenerate_id(true)` 后旧 key 删除，新 key 保留数据，TTL 正常。

### 6.3 lazy_write 续期

```json
{"lazy_write":"1","ttl_before":3,"ttl_after_idle_close":3}
```

空闲 2 秒后关闭 Session，TTL 从 3 续回 3，说明 `updateTimestamp()` 生效。

### 6.4 Web 链路

| 场景 | 结果 |
| --- | --- |
| 新访客 GET `/compe12/` | 200；`Set-Cookie: PHPSESSID=...; path=/; HttpOnly; SameSite=Lax` |
| 匿名访问后台 `exam/master/basic/index` | 302 跳登录 |
| 管理员会话访问后台 | 200 |
| 管理员 POST `user/app/login/logout` 带 `X-CSRF-Token` | 200 `退出成功` |
| 登出后再访问后台 | 302 |
| 导出 `exam/master/history/export` | 200，5,014 字节，`PK` 魔数 |
| `storage/logs/error.log` | 无 Session/Redis 相关 Warning/Fatal |

## 七、兼容性说明

- `lib/Auth/*`、`system_session` 表、`token` Cookie、宽限期逻辑均未修改；
- `Auth::login()` 的 `session_regenerate_id(true)` 依赖被保留并通过验收；
- `SessionProvider::has('auth_user_id')`、`Auth::check()` 行为不变；
- CLI 脚本（`boot/cli.php`）不初始化 Session，保持原行为；
- Native 驱动旧配置键仍兼容，但新配置使用嵌套 `cookie`。

## 八、未做与后续

1. `session.use_strict_mode=1` 未开启；`validateId()` 已实现，后续单独灰度。
2. Redis 会话锁未实现；并发 AJAX 仍可能互相覆盖 Session，属于既有风险。
3. `secure` 自动判断只认 `$_SERVER['HTTPS']`，反向代理场景需补 `X-Forwarded-Proto`。
4. `SessionCookie` 在 `headers_sent()` 时只写日志、不强制启动，避免二次输出。

## 九、回滚

1. 还原上述 5 个修改文件；
2. 删除 3 个新增文件；
3. 或将 `lib/Config/Site/Session.php` 的 `driver` 改为 `native` 临时切换；
4. 重启 PHP/Apache 使代码与配置生效。

无数据库变更，无需数据回滚。
