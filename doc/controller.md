# 控制器生成脚本帮助文档

## 概述

`generate_controller.php` 是一个用于自动生成控制器类文件的 CLI 脚本。该脚本根据提供的参数生成符合框架规范的控制器类文件，包含常用的 CRUD 操作方法。

## 功能说明

脚本执行以下操作：

1. **参数解析**：解析命令行参数（模块名、类型名、控制器名）
2. **名称转换**：自动将参数转换为首字母大写的驼峰命名
3. **生成控制器**：生成完整的控制器类文件
4. **自动引入**：智能检测并引入对应的 Model 类
5. **安全检查**：如果文件已存在，提示用户确认覆盖

## 使用方法

### Windows 系统

#### 命令行运行
```bash
cd D:\wwwroot\127.0.0.1\magnolia\cli
php generate_controller.php --module=User --type=Master --controller=User
```

#### 直接执行 PHP
```bash
php D:\wwwroot\127.0.0.1\magnolia\cli\generate_controller.php --module=User --type=Master --controller=User
```

### Linux/Mac 系统
```bash
cd /path/to/magnolia/cli
php generate_controller.php --module=User --type=Master --controller=User
```

## 参数说明

| 参数 | 说明 | 必填 | 示例 |
|------|------|------|------|
| `--module` | 模块名称（首字母大写） | 是 | `User`, `Course`, `Exam` |
| `--type` | 类型名称（首字母大写） | 是 | `Master`, `App` |
| `--controller` | 控制器名称（首字母大写，驼峰命名） | 是 | `User`, `Course`, `Order` |

## 使用示例

### 示例 1：生成用户模块的管理端控制器
```bash
php generate_controller.php --module=User --type=Master --controller=User
```

**生成文件**：`app/User/Controller/Master/User.php`

### 示例 2：生成课程模块的应用端控制器
```bash
php generate_controller.php --module=Course --type=App --controller=Course
```

**生成文件**：`app/Course/Controller/App/Course.php`

### 示例 3：生成考试模块的管理端控制器
```bash
php generate_controller.php --module=Exam --type=Master --controller=Exam
```

**生成文件**：`app/Exam/Controller/Master/Exam.php`

## 生成内容

### 控制器结构

生成的控制器包含以下内容：

1. **命名空间**：`PHPEMS\App\{模块名}\Controller\{类型名}`
2. **Use 语句**：自动引入必要的类
3. **类定义**：继承 `Controller`，实现 `ControllerInterface`
4. **属性**：
   - `protected Json $request`：请求对象
   - `protected array $publicFlows = ['Auth','Json']`：公共流程

### 生成的方法

| 方法名 | 路由名 | 说明 |
|--------|--------|------|
| `Index()` | index | 默认首页方法 |
| `Data()` | data | 获取数据列表 |
| `Add()` | add | 添加操作 |
| `modify()` | modify | 修改操作 |
| `delete()` | delete | 删除操作 |
| `getRoutes()` | - | 返回路由映射 |
| `withFlows()` | - | 设置流程中间件 |
| `withOutFlows()` | - | 排除流程中间件 |

### 生成的文件示例

```php
<?php

namespace PHPEMS\App\User\Controller\Master;

use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\Core\Request\Json;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;
use PHPEMS\Lib\Rules\Error;

class User extends Controller implements ControllerInterface
{
    protected Json $request;
    protected array $publicFlows = ['Auth','Json'];

    public function getRoutes():array
    {
        return [
            'index' => 'Index',
            'data' => 'Data',
            'modify' => 'Modify',
            'delete' => 'Delete',
            'add' => 'Add'
        ];
    }

    public function withFlows($action = 'index'):array
    {
        $flows = [];
        return $flows[$action]??$this->publicFlows;
    }

    public function withOutFlows($action = 'index'):array
    {
        $outFlows = [];
        return $outFlows[$action]??[];
    }

    /**
     * 添加操作
     */
    public function Add():array
    {
        // 获取请求数据
        $data = [];

        // TODO: 实现添加逻辑
        // 示例：
        // $model = User::fill($data);
        // if(!$model->save()) return error(['error' => '添加失败']);

        return ['msg' => '添加成功'];
    }

    /**
     * 修改操作
     */
    public function modify():array|Error
    {
        // TODO: 实现修改逻辑
        // 示例：
        // $id = $this->request->id;
        // $model = User::find($id);
        // if(!$model) return error(['error' => '记录不存在']);
        // $data = [];
        // foreach ($data as $key => $value) {
        //     $model->$key = $value;
        // }
        // if(!$model->save()) return error(['error' => '修改失败']);

        return ['msg' => '修改成功'];
    }

    /**
     * 删除操作
     */
    public function delete():array|Error
    {
        // TODO: 实现删除逻辑
        // 示例：
        // $ids = $this->request->ids;
        // if(empty($ids)) return error(['error' => '未选择要删除的记录']);
        // User::getQuery()->whereIn('id', $ids)->delete();

        return ['msg' => '删除成功'];
    }

    /**
     * 获取数据列表
     */
    public function Data(): array
    {
        // TODO: 实现数据查询逻辑
        // 示例：
        // $query = User::getQuery()->orderBy('id', 'DESC');
        // $page = $this->request->page ?? 1;
        // $limit = $this->request->limit ?? 20;
        // $search = $this->request->search;
        // if($search) {
        //     // 处理搜索条件
        // }
        // $data = $query->paginate($page, $limit);
        // return $data;

        return [];
    }

    public function Index(): Error|array
    {
        return [];
    }
}
```

## 执行结果

### 成功执行

**退出代码**：`0`

**控制台输出**：
```
成功生成控制器类文件：D:\wwwroot\127.0.0.1\magnolia\app\User\Controller\Master\User.php

生成的类信息：
  模块：User
  类型：Master
  控制器：User
  命名空间：PHPEMS\App\User\Controller\Master
  文件路径：D:\wwwroot\127.0.0.1\magnolia\app\User\Controller\Master\User.php

可用的路由方法：
  index  -> Index()      // 默认首页
  data   -> Data()       // 获取数据列表
  modify -> modify()     // 修改操作
  delete -> delete()     // 删除操作
  add    -> Add()        // 添加操作

路由访问路径：
  /user/master/user/action

提示：
  - 所有方法都标记了 TODO，请根据实际需求实现业务逻辑
  - 记得修改 getRoutes() 中的路由映射
  - 如果使用了自定义 Service，记得添加 use 语句
```

### 文件已存在

当目标文件已存在时，脚本会提示确认：

```
警告：文件 D:\wwwroot\127.0.0.1\magnolia\app\User\Controller\Master\User.php 已存在
是否覆盖？(y/n):
```

- 输入 `y` 或 `Y`：覆盖文件
- 输入其他字符：取消操作

### 失败执行

**退出代码**：`1`

**可能错误**：
1. 缺少必需参数
2. 无法创建目录
3. 无法写入文件

## 路由访问

生成的控制器可以通过以下路由访问：

```
/{module}/{type}/{controller}/{action}
```

**示例**：
- `/user/master/user/index` - 访问 Index 方法
- `/user/master/user/data` - 访问 Data 方法
- `/user/master/user/modify` - 访问 modify 方法
- `/user/master/user/delete` - 访问 delete 方法
- `/user/master/user/add` - 访问 Add 方法

## 后续开发

### 1. 实现 CRUD 方法

生成的方法都标记了 TODO，需要根据实际需求实现：

```php
// 添加操作
public function Add():array
{
    $data = [
        'field1' => $this->request->field1,
        'field2' => $this->request->field2,
    ];

    $model = User::fill($data);
    if(!$model->save()) return error(['error' => '添加失败']);

    return ['msg' => '添加成功'];
}
```

### 2. 修改路由映射

在 `getRoutes()` 方法中添加或修改路由：

```php
public function getRoutes():array
{
    return [
        'index' => 'Index',
        'data' => 'Data',
        'modify' => 'Modify',
        'delete' => 'Delete',
        'add' => 'Add',
        'detail' => 'Detail',  // 新增路由
        'export' => 'Export',  // 新增路由
    ];
}
```

### 3. 添加 Service 类

如果需要使用 Service 层，添加 use 语句：

```php
use PHPEMS\App\User\Service\UserService;
```

然后在方法中使用：

```php
public function Data(): array
{
    return UserService::getUserList();
}
```

### 4. 自定义流程中间件

在 `withFlows()` 或 `withOutFlows()` 方法中配置：

```php
public function withFlows($action = 'index'):array
{
    $flows = [
        'add' => ['Auth', 'Json'],  // 只有 add 方法需要 Auth 流程
    ];
    return $flows[$action]??$this->publicFlows;
}

public function withOutFlows($action = 'index'):array
{
    $outFlows = [
        'index' => ['Auth'],  // index 方法不需要 Auth 流程
    ];
    return $outFlows[$action]??[];
}
```

## 注意事项

1. **文件覆盖**：如果文件已存在，脚本会提示确认
2. **Model 类**：脚本会自动检测对应的 Model 类是否存在，如果不存在则不引入
3. **TODO 标记**：所有业务逻辑方法都标记了 TODO，需要手动实现
4. **路由映射**：记得在 `getRoutes()` 中添加自定义路由
5. **命名规范**：确保模块名、类型名、控制器名符合驼峰命名规范
6. **权限控制**：根据需要配置流程中间件

## 常见问题

### Q1: 如何为控制器添加新的方法？
**A:** 在控制器类中添加新方法，并在 `getRoutes()` 中添加路由映射。

```php
public function getRoutes():array
{
    return [
        // ... 其他路由
        'detail' => 'Detail',
    ];
}

public function Detail():array
{
    $id = $this->request->id;
    // 实现逻辑
    return [];
}
```

### Q2: 如何修改默认的流程中间件？
**A:** 修改 `$publicFlows` 属性或在 `withFlows()` 方法中自定义。

```php
protected array $publicFlows = ['Auth', 'Json', 'Tpl'];  // 添加 Tpl 流程
```

### Q3: 生成的控制器没有对应的 Model 类怎么办？
**A:** 脚本会自动检测 Model 类是否存在，如果不存在则不引入对应的 use 语句。你可以手动添加或生成 Model 类。

```bash
php generate_model.php --module=User --table=user
```

### Q4: 如何在控制器中使用其他模块的 Model？
**A:** 手动添加 use 语句。

```php
use PHPEMS\App\Course\Service\Model\Course;
```

### Q5: 如何处理文件上传？
**A:** 在控制器方法中使用文件上传逻辑。

```php
public function upload():array|Error
{
    $file = $_FILES['file'];
    // 处理文件上传
    return ['msg' => '上传成功'];
}
```

### Q6: 如何返回 JSON 响应？
**A:** 直接返回数组，框架会自动转换为 JSON。

```php
public function Data(): array
{
    return [
        'code' => 200,
        'data' => [],
        'msg' => 'success'
    ];
}
```

### Q7: 如何处理错误？
**A:** 使用 `error()` 函数返回错误信息。

```php
if (!$model) return error(['error' => '记录不存在']);
```

## 版本历史

- **v1.0** (2026-03-31)
  - 初始版本
  - 支持基本的控制器生成功能
  - 自动检测 Model 类
  - 生成 CRUD 方法模板
  - 支持文件覆盖确认

## 技术支持

如有问题或建议，请联系开发团队。

---

**文档版本**: 1.0
**最后更新**: 2026-03-31
**维护者**: 开发团队