# Model 生成脚本帮助文档

## 概述

`generate_model.php` 是一个用于根据数据库表结构自动生成 Model 类文件的 CLI 脚本。该脚本会读取数据库表的字段信息，并按照框架规范生成对应的 Model 类文件。

## 功能说明

脚本执行以下操作：

1. **连接数据库**：使用项目配置的数据库连接信息
2. **读取表结构**：使用 `SHOW COLUMNS` 命令获取表的字段信息
3. **分析字段**：识别主键、字段类型、是否可空、默认值等
4. **生成 Model 类**：根据字段信息生成完整的 Model 类文件

## 使用方法

### Windows 系统

#### 命令行运行
```bash
cd D:\wwwroot\127.0.0.1\magnolia\cli
php generate_model.php --module=User --table=user
```

#### 直接执行 PHP
```bash
php D:\wwwroot\127.0.0.1\magnolia\cli\generate_model.php --module=User --table=user
```

### Linux/Mac 系统
```bash
cd /path/to/magnolia/cli
php generate_model.php --module=User --table=user
```

## 参数说明

| 参数 | 说明 | 必填 | 示例 |
|------|------|------|------|
| `--module` | 模块名称（首字母大写） | 是 | `User`, `Course`, `Exam` |
| `--table` | 数据表表名（不含表前缀，支持多表用逗号分隔） | 是 | `user`, `user,user_group` |

## 使用示例

### 示例 1：生成单个表的 Model
```bash
php generate_model.php --module=User --table=user
```

**生成文件**：`app/User/Service/Model/User.php`

### 示例 2：生成多个表的 Model（多表生成）
```bash
php generate_model.php --module=User --table=user,user_group,user_log
```

**生成文件**：
- `app/User/Service/Model/User.php`
- `app/User/Service/Model/UserGroup.php`
- `app/User/Service/Model/UserLog.php`

### 示例 3：生成课程模块的 Model
```bash
php generate_model.php --module=Course --table=course
```

**生成文件**：`app/Course/Service/Model/Course.php`

### 示例 4：生成考试模块的多个 Model
```bash
php generate_model.php --module=Exam --table=exam,questions,exam_results
```

**生成文件**：
- `app/Exam/Service/Model/Exam.php`
- `app/Exam/Service/Model/Questions.php`
- `app/Exam/Service/Model/ExamResults.php`

## 生成规则

### Model 类名

Model 类名根据表名自动转换：
- 将表名按 `_` 分割
- 每个部分首字母大写
- 合并为一个类名

**示例**：
- `user` → `User`
- `user_info` → `UserInfo`
- `exam_questions` → `ExamQuestions`

### 字段默认值

脚本会根据字段类型和是否可空来设置默认值：

| 字段类型 | 是否可空 | 默认值 |
|----------|----------|--------|
| 字符串 | 否 | `""` (空字符串) |
| 字符串 | 是 | `null` |
| 整数 | 否 | `0` |
| 整数 | 是 | `null` |
| 浮点数 | 否 | `0.0` |
| 浮点数 | 是 | `null` |
| 日期/时间 | 否 | `""` |
| 日期/时间 | 是 | `null` |
| JSON | 否 | `""` |
| JSON | 是 | `null` |

### 字段校验规则

脚本会根据字段信息生成校验规则：

| 条件 | 规则 | 说明 |
|------|------|------|
| NOT NULL 且无默认值 | `required` | 必填字段 |
| 整数类型 | `int` | 必须为整数 |
| 浮点数类型 | `float` | 必须为浮点数 |
| 字符串类型 | `string` | 字符串类型 |
| 日期/时间类型 | `date` | 日期格式 |

**规则格式**：多个规则使用 `|` 分隔，例如 `required|int`

### 校验规则错误消息

脚本会为每个 `required` 规则自动生成错误消息：

```php
'字段名' => '请填写字段名'
```

## 生成文件示例

### 完整示例

假设有一个 `x2_user` 表，结构如下：

```sql
CREATE TABLE `x2_user` (
  `userid` int(11) NOT NULL AUTO_INCREMENT,
  `username` varchar(50) NOT NULL COMMENT '用户名',
  `email` varchar(100) DEFAULT NULL COMMENT '邮箱',
  `age` int(11) NOT NULL DEFAULT '18' COMMENT '年龄',
  `status` tinyint(1) NOT NULL DEFAULT '1' COMMENT '状态',
  `created_at` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`userid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
```

运行命令：
```bash
php generate_model.php --module=User --table=user
```

**生成的文件**：`app/User/Service/Model/User.php`

```php
<?php

namespace PHPEMS\App\User\Service\Model;

use PHPEMS\Lib\Rules\Model;

class User extends Model
{
    protected static $dbTable = 'x2_user'; // 表名
    protected static $primaryKeys = ['userid']; // 主键名

    /**
     * 默认值（不含主键字段）
     * 字符串类型默认值为空字符串 ""
     * 整数类型默认值为 0
     * 可空字段默认值为 null
     */
    protected static $defaultValues = [
        'username' => "",
        'email' => null,
        'age' => 0,
        'status' => 0,
        'created_at' => null,
    ];

    /**
     * 字段校验规则（不含主键字段）
     * required: 必填（NOT NULL 且无默认值的字段）
     * int: 整数类型
     * float: 浮点数类型
     * string: 字符串类型
     * date: 日期类型
     */
    protected static $rules = [
        'username' => 'required|string',
        'email' => 'string',
        'age' => 'int',
        'status' => 'int',
        'created_at' => 'date',
    ];

    /**
     * 字段校验规则失败后的提示信息
     */
    protected static $ruleMessages = [
        'username' => '请填写username',
    ];
}
```

## 配置说明

### 数据库配置

脚本使用项目现有的数据库配置文件：`lib/Config/DataBase/MySql.php`

默认使用 `default` 配置：
- 表前缀：`x2_`
- 字符集：`utf8`

### 表名处理

脚本会自动添加表前缀：
- 输入表名：`user`
- 实际查询：`x2_user`
- Model 类中的 `$dbTable`：`x2_user`

## 执行结果

### 单表成功执行

**退出代码**：`0`

**控制台输出**：
```
数据库连接成功

开始生成 1 个 Model 类文件...
==================================================

(1/1) 处理表：user
正在分析表 x2_user...
成功生成 Model 类文件：D:\wwwroot\127.0.0.1\magnolia\app\User\Service\Model\User.php
  模块：User
  表名：x2_user
  类名：User
  主键：userid
  字段数：6
  非主键字段：5
  必填字段：1

--------------------------------------------------

==================================================
生成完成！
总计：1 个表
成功：1 个
失败：0 个
==================================================
```

### 多表成功执行

**退出代码**：`0`

**控制台输出**：
```
数据库连接成功

开始生成 3 个 Model 类文件...
==================================================

(1/3) 处理表：user
正在分析表 x2_user...
成功生成 Model 类文件：D:\wwwroot\127.0.0.1\magnolia\app\User\Service\Model\User.php
  模块：User
  表名：x2_user
  类名：User
  主键：userid
  字段数：6
  非主键字段：5
  必填字段：1

--------------------------------------------------

(2/3) 处理表：user_group
正在分析表 x2_user_group...
成功生成 Model 类文件：D:\wwwroot\127.0.0.1\magnolia\app\User\Service\Model\UserGroup.php
  模块：User
  表名：x2_user_group
  类名：UserGroup
  主键：groupid
  字段数：4
  非主键字段：3
  必填字段：2

--------------------------------------------------

(3/3) 处理表：user_log
正在分析表 x2_user_log...
成功生成 Model 类文件：D:\wwwroot\127.0.0.1\magnolia\app\User\Service\Model\UserLog.php
  模块：User
  表名：x2_user_log
  类名：UserLog
  主键：logid
  字段数：5
  非主键字段：4
  必填字段：3

--------------------------------------------------

==================================================
生成完成！
总计：3 个表
成功：3 个
失败：0 个
==================================================
```

### 部分失败执行

**退出代码**：`1`

**控制台输出**：
```
数据库连接成功

开始生成 3 个 Model 类文件...
==================================================

(1/3) 处理表：user
正在分析表 x2_user...
成功生成 Model 类文件：D:\wwwroot\127.0.0.1\magnolia\app\User\Service\Model\User.php
  模块：User
  表名：x2_user
  类名：User
  主键：userid
  字段数：6
  非主键字段：5
  必填字段：1

--------------------------------------------------

(2/3) 处理表：user_group
错误：表 x2_user_group 不存在

--------------------------------------------------

(3/3) 处理表：user_log
正在分析表 x2_user_log...
成功生成 Model 类文件：D:\wwwroot\127.0.0.1\magnolia\app\User\Service\Model\UserLog.php
  模块：User
  表名：x2_user_log
  类名：UserLog
  主键：logid
  字段数：5
  非主键字段：4
  必填字段：3

--------------------------------------------------

==================================================
生成完成！
总计：3 个表
成功：2 个
失败：1 个
==================================================
```

### 失败执行

**退出代码**：`1`

**可能错误**：
1. 缺少必需参数
2. 数据库连接失败
3. 表不存在
4. 无法获取表结构
5. 无法创建目录
6. 无法写入文件

## 错误处理

### 错误 1：缺少必需参数
```
错误：缺少必需参数

用法：php generate_model.php --module=模块名 --table=表名

参数说明：
  --module  模块名称（首字母大写，如：User, Course, Exam）
  --table   数据表表名（不含表前缀，如：user, course, exam）

示例：
  php generate_model.php --module=User --table=user
  php generate_model.php --module=Course --table=course
```

**解决方法**：检查是否正确提供了 `--module` 和 `--table` 参数。

### 错误 2：数据库连接失败
```
错误：数据库连接失败 - SQLSTATE[HY000] [2002] Connection refused
```

**解决方法**：
1. 检查 `lib/Config/DataBase/MySql.php` 中的数据库配置
2. 确保数据库服务正在运行
3. 检查网络连接和防火墙设置

### 错误 3：表不存在
```
错误：表 x2_user 不存在
```

**解决方法**：
1. 确认表名拼写正确
2. 确认表前缀配置正确
3. 检查数据库中是否存在该表

### 错误 4：无法创建目录
```
错误：无法创建目录 D:\wwwroot\127.0.0.1\magnolia\app\User\Service\Model
```

**解决方法**：
1. 检查是否有目录创建权限
2. 检查磁盘空间是否充足

### 错误 5：无法写入文件
```
错误：无法写入文件 D:\wwwroot\127.0.0.1\magnolia\app\User\Service\Model\User.php
```

**解决方法**：
1. 检查是否有文件写入权限
2. 检查文件是否被其他程序锁定
3. 检查磁盘空间是否充足

## 注意事项

1. **表前缀**：脚本会自动添加配置的表前缀，参数中只需提供表名本身
2. **模块名格式**：模块名必须首字母大写，脚本会自动转换
3. **主键识别**：脚本会自动识别主键字段（`Key = PRI`）
4. **覆盖警告**：如果目标文件已存在，脚本会直接覆盖，请谨慎操作
5. **字段类型**：脚本基于 MySQL 字段类型进行判断，如需自定义规则可手动修改生成的文件
6. **必填字段**：`NOT NULL` 且无默认值的字段会被标记为 `required`
7. **日期字段**：日期/时间字段不会被标记为 `required`，即使设置为 `NOT NULL`

## 常见问题

### Q1: 如何为已存在的表重新生成 Model？
**A:** 直接运行脚本即可，会覆盖原有文件。建议先备份原文件。

### Q2: 如何自定义字段校验规则？
**A:** 生成 Model 文件后，手动编辑 `$rules` 和 `$ruleMessages` 数组。

### Q3: 如何处理多主键的表？
**A:** 脚本会自动识别所有主键字段，并将它们添加到 `$primaryKeys` 数组中。

### Q4: 如何处理没有主键的表？
**A:** 脚本会警告表没有主键，但仍会生成 Model 文件。`$primaryKeys` 数组将为空。

### Q5: 生成的 Model 文件放在哪里？
**A:** 文件路径为 `app/模块名/Service/Model/模型名.php`。

### Q6: 如何查看已生成哪些 Model？
**A:** 查看 `app/*/Service/Model/` 目录下的所有 `.php` 文件。

### Q7: 脚本支持哪些数据库？
**A:** 目前支持 MySQL，使用 `SHOW COLUMNS` 命令获取表结构。

### Q8: 如何批量生成多个表的 Model？
**A:** 脚本已支持多表生成，使用逗号分隔表名即可。

**示例**：
```bash
php generate_model.php --module=User --table=user,user_group,user_log
```

### Q9: 多表生成时，如果某个表不存在会怎样？
**A:** 脚本会跳过该表并继续处理其他表。最后会显示成功和失败的统计信息。

**输出示例**：
```
==================================================
生成完成！
总计：3 个表
成功：2 个
失败：1 个
==================================================
```

### Q10: 如何为不同模块生成 Model？
**A:** 需要分别为每个模块运行脚本。

**示例**：
```bash
# 为 User 模块生成
php generate_model.php --module=User --table=user,user_group

# 为 Course 模块生成
php generate_model.php --module=Course --table=course,course_chapter

# 为 Exam 模块生成
php generate_model.php --module=Exam --table=exam,questions
```

### Q11: 表名分隔符有什么要求？
**A:** 使用英文逗号（`,`）分隔多个表名，支持空格。

**正确示例**：
- `--table=user,user_group`
- `--table=user, user_group, user_log`  （包含空格，脚本会自动去除）

### Q12: 多表生成时的 Model 类名如何确定？
**A:** 每个表的类名会根据该表的名称独立转换，互不影响。

**示例**：
- `user` → `User`
- `user_group` → `UserGroup`
- `user_log` → `UserLog`

## 版本历史

- **v1.1** (2026-03-31)
  - 新增多表生成功能
  - 支持使用逗号分隔多个表名
  - 优化输出格式，显示生成进度和统计信息
  - 改进错误处理，部分失败时继续处理其他表

- **v1.0** (2026-03-31)
  - 初始版本
  - 支持基本的 Model 生成功能
  - 支持字段类型识别
  - 支持默认值生成
  - 支持校验规则生成
  - 支持错误消息生成

## 技术支持

如有问题或建议，请联系开发团队。

---

**文档版本**: 1.0  
**最后更新**: 2026-03-31  
**维护者**: 开发团队