# 数据库迁移（轻量 Laravel 式）

## 1. 定位

系统使用一套“够用就好”的前向迁移机制，不照搬 Laravel 全套：

- 迁移文件是 SQL，一个文件一条语句；
- 只向前执行，不提供 rollback / down；
- 执行只走 CLI，后台页面只读展示状态；
- 核心表不补历史迁移文件，先把现有结构标记为基线（baseline），之后的变更一律走迁移；
- 插件表纳入同一套机制，按 `plugin:<key>` 作用域执行。

目标：插件安装有明确的“建表步骤”，升级有可追溯的执行记录，避免再出现“把整份 SQL 手工导入”的不可控操作。

## 2. 目录与命名

```text
sql/
  x2_system_migration.sql        # 迁移记录表建表脚本（新环境手工导入用）
  migrations/                    # 核心迁移，scope=core
    2026_12_10_090000_add_xxx.sql
app/<PluginKey>/Database/Migrations/   # 插件迁移，scope=plugin:<key>
    2026_12_08_103000_create_demo_note.sql
```

文件名格式：

```text
YYYY_MM_DD_HHMMSS_<snake_case>.sql
```

正则：`^\d{4}_\d{2}_\d{2}_\d{6}_[a-z0-9_]+\.sql$`。按文件名升序执行，所以时间戳就是执行顺序。

## 3. 记录表

表名：`<表前缀>system_migration`，当前为 `x2_system_migration`，定义见 `sql/x2_system_migration.sql`。

| 字段 | 说明 |
| --- | --- |
| `migrationid` | 自增主键 |
| `migrationname` | 迁移文件名，含 `.sql` |
| `migrationscope` | `core` 或 `plugin:<key>` |
| `migrationbatch` | 批次号，同一次执行共用 |
| `migrationchecksum` | 原始文件内容 sha256，用于检测执行后被改写 |
| `migrationstatus` | 1 执行中 / 2 已完成 / 3 失败；没有记录 = 待执行 |
| `migrationerror` | 失败摘要 |
| `migrationlog` | 执行语句摘要、跳过原因、耗时 |
| `migrationstarttime` / `migrationendtime` | 开始、结束时间（Unix 秒） |

唯一键 `(migrationscope, migrationname)` 保证同一文件只登记一次。表会在 CLI 首次运行时自动 `CREATE TABLE IF NOT EXISTS`，也可手工导入 SQL。

## 4. 文件约束

1. **一个文件一条语句**，结尾分号可有可无，读取时会补全。
2. **表名必须用 `{{prefix}}` 占位符**，例如 `CREATE TABLE {{prefix}}demo_note (...)`；写死前缀会被拒绝。
3. **禁止破坏性语句**：`DROP`、`TRUNCATE`、`DELETE`、`UPDATE`、`REPLACE`、`RENAME`、`GRANT`、`REVOKE`、`PROCEDURE`、`TRIGGER`、`VIEW`、`FOREIGN KEY`、`PARTITION`。
4. **允许的语句首词**：`SET NAMES`、`CREATE TABLE`、`CREATE INDEX`、`CREATE UNIQUE INDEX`、`ALTER TABLE`、`INSERT INTO`、`INSERT IGNORE INTO`。
5. **插件迁移只能碰自己的表**：表名必须以 `<前缀><插件key>_` 开头，防止插件改系统表或其他插件的表。
6. **已执行的文件不要改**：checksum 基于原始内容，改注释也会触发漂移。确实只改了注释或格式时，用 `--force` 人工确认同步 checksum。

注释（`--`、`#`、`/* */`）在编译阶段剥离，checksum 仍按原文计算。

## 5. 命令

```bash
php cli/migrate.php status [--scope=core|plugin:demo]
php cli/migrate.php migrate [--scope=...] [--pretend] [--retry] [--force]
php cli/migrate.php baseline
php cli/migrate.php verify [--scope=...]
```

- `status`：对比文件与记录，输出 `SCOPE / MIGRATION / STATE / APPLIED / NOTE`；NOTE 会标注 `checksum drifted`、`record without file`、`failed, use --retry`。
- `migrate`：执行所有待执行文件；`--pretend` 只打印将要执行的语句，不写库；`--retry` 允许重跑失败或停留在执行中的记录；`--force` 允许在 checksum 漂移时同步 checksum。
- `baseline`：把现有表结构登记成基线，只做一次。已存在时直接返回。
- `verify`：检查漂移、孤儿记录、失败记录、长时间停留在执行中的记录，以及插件 `schemaTables` 声明但实际缺失的表。

退出码：`migrate` 失败为 1，`verify` 有问题为 1，其余 0。

## 6. 执行流程

1. 确保记录表存在；
2. 非 `--pretend` 时获取 MySQL 命名锁 `compe12:migrate`（10 秒超时），防止并发执行；
3. 检查是否存在执行中或失败记录，未加 `--retry` 直接拒绝；
4. 检查已完成文件的 checksum，漂移且未 `--force` 直接拒绝；
5. 逐文件：编译校验 → 前置检查 → 写“执行中”记录 → 执行 → 写完成 / 失败；
6. 执行成功后清理 `plugin.module.discovery.v3` 缓存并重置模块注册表；
7. 释放锁。

失败即停，不回滚已执行的 DDL（MySQL DDL 隐式提交，无法回滚）。修复后加 `--retry` 从失败处继续。

## 7. 幂等与前置检查

MySQL 8 不支持 `ADD COLUMN IF NOT EXISTS`、`CREATE INDEX IF NOT EXISTS`，所以用 `information_schema` 做前置检查：

- `ALTER TABLE ... ADD [COLUMN] x`：列已存在则跳过，记录标记为“已完成（skipped）”；
- `ALTER TABLE ... ADD INDEX/KEY x`、`CREATE INDEX x ON ...`：索引已存在则跳过。

建表统一写 `CREATE TABLE IF NOT EXISTS`。这样中断后重跑不会因为“对象已存在”而失败。

## 8. 基线

核心 40 多张表没有历史迁移文件。第一次使用时执行：

```bash
php cli/migrate.php baseline
```

它会把 `SHOW TABLES` 的结果写进一条 `core/0000_00_00_000000_baseline` 记录，`migrationlog` 保存表名清单，checksum 是表清单的 sha256。之后的核心变更都排在基线之后。

## 9. 插件接入

1. 建表脚本放 `app/<PluginKey>/Database/Migrations/`；
2. 在 `ModuleConfig::$schemaTables` 声明表名（不带前缀）；
3. 服务器执行 `php cli/migrate.php migrate --scope=plugin:<key>`；
4. 后台 `index.php/plugin/master` 会显示 `待安装` / `安装中` / `安装失败` / `缺表`；
5. `PluginManager::enable()` 会拒绝未就绪的插件，并提示上面的命令；
6. 卸载插件只移入回收站，不删表。

Demo 插件保留了一条示例迁移 `2026_12_08_103000_create_demo_note.sql`，用于测试链路。

## 10. 边界

- 不做 rollback / down：回退靠新增一条迁移，或人工处理；
- 不做整库导入包：插件不再提供“安装时导入整份 SQL”的入口；
- 不允许插件迁移碰非本插件表：编译阶段硬拦截；
- 不做后台执行：页面只读，DDL 只在服务器命令行执行；
- 不删插件数据表：卸载不动数据，避免误删；
- 不缓存迁移状态：每次都查记录表，缓存只用于模块发现；
- `baseline` 只做一次，不覆盖已有基线记录。

## 11. 实现文件

- `lib/Migration/MigrationException.php`
- `lib/Migration/MigrationFile.php`
- `lib/Migration/MigrationRepository.php`
- `lib/Migration/Migrator.php`
- `cli/migrate.php`
- `sql/x2_system_migration.sql`
- `sql/migrations/`（核心迁移目录）
- `app/<PluginKey>/Database/Migrations/`（插件迁移目录）

日志追加写入 `storage/logs/migration.log`，每行一条 JSON：时间、动作、scope、文件、批次、耗时、操作系统用户名。

## 12. 典型变更示例

新增字段（可重跑）：

```sql
-- 2026_12_10_090000_add_exam_score_column.sql
ALTER TABLE {{prefix}}exam ADD COLUMN examscore int UNSIGNED NOT NULL DEFAULT 0 COMMENT '得分';
```

新增索引：

```sql
-- 2026_12_10_091500_add_exam_index.sql
ALTER TABLE {{prefix}}exam ADD INDEX idx_exam_score (examscore);
```

插件建表：

```sql
-- app/Demo/Database/Migrations/2026_12_08_103000_create_demo_note.sql
CREATE TABLE IF NOT EXISTS `{{prefix}}demo_note` (
  `noteid` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `notetitle` varchar(120) NOT NULL DEFAULT '',
  PRIMARY KEY (`noteid`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_520_ci;
```
