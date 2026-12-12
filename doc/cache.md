# system_cache 派生数据缓存

## 定位

`x2_system_cache` 只存放可安全重建的派生数据，不作为业务事实来源。

当前缓存两类数据：

- Hook 源码扫描结果：`plugin.hook.scan.v1`
- 模块发现元数据：`plugin.module.discovery.v3`

不使用缓存的数据：

- `system_app.appstatus` 和插件最终启停状态
- 权限、Session、CSRF、用户个性化数据
- Hook 监听器对象和闭包

## 表结构

表定义见 `sql/x2_system_cache.sql`，字段：

- `cachekey`：主键，ASCII、区分大小写，最长 191
- `cachegroup`：清理分组，当前为 `plugin`
- `cachevalue`：JSON 文本
- `cacheexpiretime`：绝对过期时间，0 表示永不过期
- `cachecreatetime` / `cacheupdatetime`：创建、更新时间

## 缓存键

| 键 | 分组 | TTL | 内容 |
|---|---|---:|---|
| `plugin.hook.scan.v1` | `plugin` | 600 秒 | `HookInspector::scan()` 的原始调用点，不包含 Catalog |
| `plugin.module.discovery.v3` | `plugin` | 600 秒 | 模块发现元数据，包含相对目录、管理入口路由和插件声明表，不包含最终启停状态 |

Hook 缓存外层包含源码指纹：`相对路径 + filemtime + filesize` 的 SHA1。源码变化后指纹不一致，自动重新扫描。

模块发现缓存只保存相对目录名和管理入口路由，不保存绝对路径；每次请求仍通过 `ModuleStatus` 合并 `system_app` 中的最新状态。

旧的 `plugin.module.discovery.v2` 不再读取，等待自然过期或由 `php cli/cache.php clear plugin` 清理。

## 失效规则

- 插件启用、停用、扫描、移入回收站成功后：清理 `plugin` 组。
- 插件迁移执行成功后：删除 `plugin.module.discovery.v3` 并重置注册表内存缓存。
- Hook 页面“重新巡检”和 `cli/plugin_check.php`：强制绕过缓存。
- 代码修改：Hook 缓存按源码指纹自动失效；模块缓存按 `ModuleConfig.php` 指纹失效。
- 缓存表不可用、SQL 异常或 JSON 损坏：自动回退到实时计算，不阻塞业务。

## CLI

```bash
php cli/cache.php status
php cli/cache.php warm plugin
php cli/cache.php clear plugin
php cli/cache.php gc
```

`php cli/plugin_check.php` 会先清理 `plugin` 组再巡检，用于确认缓存没有掩盖代码问题。

## 实现文件

- `lib/Cache/Cache.php`
- `lib/Cache/CacheStoreInterface.php`
- `lib/Cache/Store/DatabaseStore.php`
- `sql/x2_system_cache.sql`
- `cli/cache.php`
