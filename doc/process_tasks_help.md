# 任务处理脚本帮助文档

## 概述

`process_tasks.php` 是一个用于处理考试系统中待处理任务的 CLI 脚本。该脚本负责清理与任务相关的题目和知识点关联数据。

## 功能说明

脚本执行以下操作：

1. **读取待处理任务**：从 `tasks` 表中读取 `taskstatus = 1` 的所有任务
2. **解析任务数据**：解析 `taskdata` 字段的 JSON 数据，提取题目类型和题目内容
3. **查找题目记录**：在 `questions_{tasksubjectid}` 表中查找匹配的题目记录
4. **删除题目记录**：从 `questions_{tasksubjectid}` 表中删除找到的题目记录
5. **删除关联记录**：从 `quest2knows_{tasksubjectid}` 表中删除对应的知识点关联记录
6. **更新任务状态**：删除成功后将任务状态更新为 `taskstatus = 2`

## 使用方法

### Windows 系统

#### 方法一：双击运行
直接双击 `cli/run_process_tasks.bat` 文件即可运行脚本。

#### 方法二：命令行运行
```bash
cd D:\wwwroot\127.0.0.1\lzpdf\cli
run_process_tasks.bat
```

#### 方法三：直接执行 PHP
```bash
php D:\wwwroot\127.0.0.1\lzpdf\cli\process_tasks.php
```

### Linux/Mac 系统
```bash
cd /path/to/lzpdf/cli
php process_tasks.php
```

## 数据库表结构要求

### tasks 表
| 字段名 | 类型 | 说明 |
|--------|------|------|
| taskid | int | 任务ID（主键） |
| tasksubjectid | int | 科目ID（用于构建表名） |
| taskdata | text/json | 任务数据（二维数组格式） |
| taskstatus | int | 任务状态（1=待处理，2=已处理） |

### questions_{tasksubjectid} 表
| 字段名 | 类型 | 说明 |
|--------|------|------|
| questionid | int | 题目ID（主键） |
| question | text | 题目内容 |
| questiontype | int | 题目类型 |

### quest2knows_{tasksubjectid} 表
| 字段名 | 类型 | 说明 |
|--------|------|------|
| qkid | int | 关联ID（主键） |
| qktype | int | 关联类型（0=需要删除的记录） |
| qkquestionid | int | 题目ID（外键） |

## taskdata 数据格式

`taskdata` 字段存储的是 JSON 编码的二维数组，格式如下：

```json
[
  [1, "这是第一道题的题目内容"],
  [2, "这是第二道题的题目内容"],
  [3, "这是第三道题的题目内容"]
]
```

- 每个子数组的第一个元素：题目类型（A，对应 `questiontype`）
- 每个子数组的第二个元素：题目内容（B，对应 `question`）

## 处理逻辑

```
1. 查询 tasks 表
   WHERE taskstatus = 1

2. 对每个任务：
   a. 解析 taskdata JSON 数据
   b. 遍历每个子数组 [A, B]
   c. 在 questions_{tasksubjectid} 表中查询
      WHERE question = B AND questiontype = A
   d. 收集所有匹配的 questionid

3. 删除操作：
   a. DELETE FROM questions_{tasksubjectid}
      WHERE questionid IN (收集的ID列表)
   b. DELETE FROM quest2knows_{tasksubjectid}
      WHERE qktype = 0 AND qkquestionid IN (收集的ID列表)

4. 更新任务状态：
   UPDATE tasks SET taskstatus = 2 WHERE taskid = 当前任务ID
```

## 错误处理

脚本具有以下错误处理机制：

1. **数据库连接失败**：记录错误日志并退出脚本
2. **JSON 解析失败**：记录警告日志，跳过当前任务
3. **数据格式错误**：记录警告日志，跳过当前数据项
4. **未找到匹配题目**：记录警告日志，继续处理
5. **删除操作失败**：记录错误日志，停止脚本执行

## 日志记录

### 日志文件位置
- 日志文件：`storage/logs/task_process_YYYYMMDD.log`
- 按日期分割，便于查看历史记录

### 日志级别
- **INFO**：正常操作信息
- **WARNING**：警告信息（不影响整体流程）
- **ERROR**：错误信息（会导致脚本停止）

### 日志示例
```
[2026-03-25 10:30:00] [INFO] ========== 任务处理脚本启动 ==========
[2026-03-25 10:30:00] [INFO] 数据库连接成功
[2026-03-25 10:30:00] [INFO] 查询待处理任务: SELECT taskid, tasksubjectid, taskdata FROM x2_tasks WHERE taskstatus = 1
[2026-03-25 10:30:00] [INFO] 找到 3 个待处理任务
[2026-03-25 10:30:00] [INFO] 开始处理任务 ID: 1, 科目 ID: 100
[2026-03-25 10:30:00] [INFO] 任务 ID 1 的 taskdata 解析成功，包含 5 条数据
[2026-03-25 10:30:00] [INFO] 查找题目: 类型=1, 内容=题目内容1
[2026-03-25 10:30:00] [INFO] 找到题目 ID: 123
[2026-03-25 10:30:00] [INFO] 开始删除操作...
[2026-03-25 10:30:00] [INFO] 从 x2_questions_100 表删除了 5 条记录
[2026-03-25 10:30:00] [INFO] 从 x2_quest2knows_100 表删除了 8 条关联记录
[2026-03-25 10:30:00] [INFO] 任务 ID 1 状态已更新为 2
[2026-03-25 10:30:00] [INFO] ========== 任务处理完成 ==========
```

## 配置说明

### 数据库配置
脚本使用项目现有的数据库配置文件：`lib/Config/DataBase/MySql.php`

默认使用 `default` 配置：
- 表前缀：`x2_`
- 字符集：`utf8`

## 执行结果

### 成功执行
- 脚本退出代码：`0`
- 控制台输出：`脚本执行成功！`
- 日志记录完整的处理过程

### 失败执行
- 脚本退出代码：`1`
- 控制台输出：`脚本执行失败，错误代码: 1`
- 日志记录错误详情

## 注意事项

1. **表名动态构建**：脚本会根据 `tasksubjectid` 动态构建表名，请确保相关表存在
2. **数据不可恢复**：删除操作不可逆，建议在执行前备份数据库
3. **错误即停止**：任何错误都会导致脚本停止执行，不会继续处理后续任务
4. **表前缀**：确保表前缀配置正确（默认为 `x2_`）
5. **日志权限**：确保 `storage/logs/` 目录具有写入权限
6. **PHP 版本**：需要 PHP >= 8.0

## 常见问题

### Q1: 脚本执行失败，提示"数据库连接失败"
**A:** 检查 `lib/Config/DataBase/MySql.php` 中的数据库配置是否正确。

### Q2: 脚本提示"任务 ID X 的 taskdata 解析失败"
**A:** 检查 `tasks` 表中该任务的 `taskdata` 字段是否为有效的 JSON 格式。

### Q3: 脚本提示"未找到匹配的题目"
**A:** 这表示在 `questions_{tasksubjectid}` 表中没有找到匹配的题目，可能是题目内容或类型不匹配。

### Q4: 如何查看历史执行记录？
**A:** 查看 `storage/logs/` 目录下对应的日志文件，文件名格式为 `task_process_YYYYMMDD.log`。

### Q5: 可以手动指定处理某个任务吗？
**A:** 当前版本不支持，脚本会自动处理所有 `taskstatus = 1` 的任务。如需此功能，请联系开发人员。

## 定时任务设置

### Windows 计划任务
1. 打开"任务计划程序"
2. 创建基本任务
3. 设置触发器（如每天凌晨执行）
4. 操作设置为"启动程序"
5. 程序：`php.exe`
6. 参数：`D:\wwwroot\127.0.0.1\lzpdf\cli\process_tasks.php`

### Linux Cron 任务
```bash
# 编辑 crontab
crontab -e

# 添加定时任务（每天凌晨2点执行）
0 2 * * * /usr/bin/php /path/to/lzpdf/cli/process_tasks.php >> /path/to/lzpdf/storage/logs/cron.log 2>&1
```

## 版本历史

- **v1.0** (2026-03-25)
  - 初始版本
  - 支持基本的任务处理功能
  - 支持日志记录
  - 支持错误处理

## 技术支持

如有问题或建议，请联系开发团队。

---

**文档版本**: 1.0  
**最后更新**: 2026-03-25  
**维护者**: 开发团队