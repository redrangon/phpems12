# XLSX Excel 文件处理库使用指南

## 一、库概述

本库是一个轻量级的 PHP Excel (.xlsx) 文件读写库，位于 `lib/Utils/Office/xlsx/` 目录。专门用于处理 Excel 2007+ 格式的 .xlsx 文件。

### 核心特性

- ✅ **读取 Excel 文件** - 解析 .xlsx 文件并提取工作表数据
- ✅ **写入 Excel 文件** - 创建新的 .xlsx 文件并写入数据
- ✅ **支持多工作表** - 可以处理包含多个工作表的 Excel 文件
- ✅ **数据类型支持** - 支持字符串、数字、日期时间、布尔值、公式等
- ✅ **样式支持** - 支持字体、颜色、边框、对齐方式、填充等
- ✅ **高性能** - 使用流式写入和临时文件，适合大数据量场景

### 核心类

| 类名 | 文件 | 说明 |
|------|------|------|
| `Reader` | `Reader.php` | 读取 Excel (.xlsx) 文件 |
| `Writer` | `Writer.php` | 创建和写入 Excel (.xlsx) 文件 |
| `WorkSheet` | `WorkSheet.php` | 表示单个工作表 |
| `Buffer` | `Buffer.php` | 文件写入缓冲区 |

---

## 二、读取 Excel 文件

### 2.1 基础读取

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Reader;

// 创建 Reader 实例
$reader = new Reader('/path/to/file.xlsx');

// 获取所有工作表名称
$sheets = $reader->getSheetNames();
// 返回: ['Sheet1', 'Sheet2', 'Sheet3']

// 获取工作表总数
$count = $reader->getSheetCount();

// 获取第一个工作表的数据
$firstSheet = array_key_first($sheets);
$data = $reader->getSheetData($firstSheet);

// 遍历数据
foreach ($data as $rowIndex => $row) {
    if(empty($row)) continue;
    
    // 访问单元格数据，使用列索引
    $column1 = $row[0];  // 第1列 (A列)
    $column2 = $row[1];  // 第2列 (B列)
    $column3 = $row[2];  // 第3列 (C列)
}
```

### 2.2 按名称或ID读取工作表

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Reader;

$reader = new Reader('/path/to/file.xlsx');

// 方式1：按工作表名称读取
$data = $reader->getSheetData('学生成绩');

// 方式2：按工作表ID读取（从0开始）
$data = $reader->getSheetData(0);  // 第一个工作表
$data = $reader->getSheetData(1);  // 第二个工作表

// 方式3：获取工作表对象
$sheet = $reader->getSheet('学生成绩');
$data = $sheet->getData();
$rowCount = $sheet->rowCount;  // 行数
$colCount = $sheet->colCount;  // 列数
```

### 2.3 获取工作表名称

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Reader;

$reader = new Reader('/path/to/file.xlsx');

// 获取所有工作表名称（返回数组，键为sheetId）
$sheetNames = $reader->getSheetNames();
// 示例返回: [1 => 'Sheet1', 2 => 'Sheet2', 3 => '数据表']

// 根据sheetId获取工作表名称
$sheetName = $reader->getSheetNameById(1);  // 返回: 'Sheet1'
```

### 2.4 获取共享字符串

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Reader;

$reader = new Reader('/path/to/file.xlsx');

// 获取共享字符串表
$sharedStrings = $reader->getSharedStrings();
```

### 2.5 Excel 日期转换

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Reader;

// 将 Excel 日期数字转为 Unix 时间戳
$excelDate = 45352.5;  // Excel 中的日期时间格式
$unixTimestamp = Reader::toUnixTimeStamp($excelDate);

echo date('Y-m-d H:i:s', $unixTimestamp);
// 输出: 2024-03-15 12:00:00
```

### 2.6 实际项目示例

来自 `app/Exam/Controller/Master/Task.php` 的导入功能：

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Reader;

// 获取上传的临时文件路径
$file = $this->request->getFile('file')->getTempFilePath();

if(file_exists($file)) {
    // 创建 Reader 实例
    $reader = new Reader($file);
    
    // 获取所有工作表名称
    $sheets = $reader->getSheetNames();
    
    // 获取第一个工作表
    $sheet = array_key_first($sheets);
    
    // 获取工作表数据（二维数组）
    $data = $reader->getSheetData($sheet);
    
    if(!$data) {
        return error(['error' => '文件中没有数据']);
    }
    
    // 遍历数据行
    $taskData = [];
    foreach ($data as $row) {
        if(empty($row)) continue;
        
        // 访问单元格数据，使用索引
        $taskData[] = [
            'title' => $row[0],           // 第1列：任务标题
            'description' => $row[1],     // 第2列：描述
            'type' => $row[8] ? 1 : 0    // 第9列：类型
        ];
    }
}
```

---

## 三、创建 Excel 文件

### 3.1 快速创建（一次性写入）

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

// 准备数据
$data = [
    ['张三', 95, 88, 92],
    ['李四', 87, 91, 89],
    ['王五', 92, 85, 90],
];

// 一次性写入整个工作表
$writer->writeSheet(
    $data,                              // 数据（二维数组）
    '成绩表',                            // 工作表名称
    ['string', 'integer', 'integer', 'integer']  // 列类型
);

// 保存到文件
$writer->writeToFile('/path/to/output.xlsx');
```

### 3.2 逐行写入（推荐用于大数据量）

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

// 设置表头及列类型
$headerTypes = [
    '姓名' => 'string',
    '语文' => 'integer',
    '数学' => 'integer',
    '英语' => 'integer',
    '总分' => 'integer',
    '日期' => 'date'
];

// 列选项
$colOptions = [
    'widths' => [15, 10, 10, 10, 10, 15],  // 列宽
    'auto_filter' => true,                  // 启用筛选
    'freeze_rows' => 1                      // 冻结首行
];

// 写入表头
$writer->writeSheetHeader('成绩表', $headerTypes, $colOptions);

// 逐行写入数据
$rows = [
    ['张三', 95, 88, 92, 275, '2024-03-01'],
    ['李四', 87, 91, 89, 267, '2024-03-01'],
    ['王五', 92, 85, 90, 267, '2024-03-01'],
];

foreach ($rows as $row) {
    $writer->writeSheetRow('成绩表', $row);
}

// 保存到文件
$writer->writeToFile('/path/to/grades.xlsx');
```

### 3.3 设置文档属性

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

// 设置文档属性
$writer->setTitle('学生成绩表');           // 文档标题
$writer->setSubject('2024年春季学期');     // 文档主题
$writer->setAuthor('教务处');              // 作者
$writer->setCompany('某某学校');           // 公司
$writer->setDescription('学生成绩统计表'); // 描述
$writer->setKeywords('成绩, 学生, 统计');  // 关键词（字符串或数组）

// 设置临时文件目录（可选）
$writer->setTempDir('/path/to/temp/dir');

// 设置从右到左布局（可选）
$writer->setRightToLeft(true);

// 写入数据
$writer->writeSheet([['数据']], 'Sheet1', ['string']);
$writer->writeToFile('/path/to/output.xlsx');
```

### 3.4 使用单元格样式

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

// 表头样式
$headerStyle = [
    'font' => 'Arial',              // 字体名称
    'font-size' => 12,              // 字体大小
    'font-style' => 'bold',         // 字体样式: bold, italic, underline, strike
    'color' => '#FFFFFF',           // 字体颜色
    'fill' => '#4472C4',            // 背景填充色
    'halign' => 'center',           // 水平对齐: general, left, right, justify, center
    'valign' => 'center'            // 垂直对齐: bottom, center, distributed, top
];

$writer->writeSheetHeader(
    '报表',
    ['姓名' => 'string', '成绩' => 'integer'],
    [
        'widths' => [20, 15],
        0 => $headerStyle,  // 第1列（A列）样式
        1 => $headerStyle   // 第2列（B列）样式
    ]
);

// 数据行带样式
$writer->writeSheetRow('报表', 
    ['张三', 95],
    [
        'height' => 25,  // 行高
        0 => ['font-size' => 11, 'halign' => 'left'],           // A列样式
        1 => ['font-size' => 11, 'halign' => 'center', 'color' => '#FF0000']  // B列样式
    ]
);

$writer->writeToFile('/path/to/styled_report.xlsx');
```

### 3.5 合并单元格

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

// 写入表头
$writer->writeSheetHeader('报表', ['标题' => 'string'], ['widths' => [30]]);

// 合并单元格：合并 A1:B2 区域
// 参数：工作表名称, 起始行, 起始列, 结束行, 结束列
$writer->markMergedCell('报表', 0, 0, 1, 1);

$writer->writeToFile('/path/to/merged.xlsx');
```

### 3.6 输出方式

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();
$writer->writeSheet([['数据1'], ['数据2']], 'Sheet1', ['string']);

// 方式1：写入文件
$writer->writeToFile('/path/to/output.xlsx');

// 方式2：获取字符串（用于进一步处理）
$xlsxString = $writer->writeToString();

// 方式3：直接输出到浏览器（触发下载）
header('Content-Type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
header('Content-Disposition: attachment; filename="export.xlsx"');
header('Cache-Control: max-age=0');
$writer->writeToStdOut();
exit;
```

### 3.7 统计工作表行数

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();
$writer->writeSheetHeader('数据表', ['名称' => 'string', '值' => 'integer']);

$writer->writeSheetRow('数据表', ['张三', 95]);
$writer->writeSheetRow('数据表', ['李四', 87]);

// 统计工作表行数
$rowCount = $writer->countSheetRows('数据表');
echo "已写入 {$rowCount} 行数据";  // 输出: 已写入 2 行数据
```

---

## 四、数据类型格式

Writer 支持以下数据类型格式，在定义列类型时使用：

| 类型名称 | 别名 | 格式代码 | 说明 | 示例 |
|---------|------|---------|------|------|
| `GENERAL` | - | - | 自动检测（默认） | 任意类型 |
| `string` | `@` | @ | 字符串 | `'张三'` |
| `integer` | `0` | 0 | 整数 | `95` |
| `date` | `YYYY-MM-DD` | YYYY-MM-DD | 日期 | `'2024-03-01'` |
| `datetime` | `YYYY-MM-DD HH:MM:SS` | YYYY-MM-DD HH:MM:SS | 日期时间 | `'2024-03-01 10:30:00'` |
| `time` | `HH:MM:SS` | HH:MM:SS | 时间 | `'10:30:00'` |
| `price` | `#,##0.00` | #,##0.00 | 价格 | `1234.56` |
| `dollar` | `[$$-1009]#,##0.00;[RED]-[$$-1009]#,##0.00` | - | 美元 | `1234.56` |
| `euro` | `#,##0.00 [$€-407];[RED]-#,##0.00 [$€-407]` | - | 欧元 | `1234.56` |
| `money` | - | 同 dollar | 货币 | `1234.56` |
| `number` | - | 同 integer | 数字 | `1234` |

### 使用示例

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

// 定义列类型
$headerTypes = [
    '姓名' => 'string',              // 字符串
    '年龄' => 'integer',             // 整数
    '出生日期' => 'date',            // 日期
    '注册时间' => 'datetime',        // 日期时间
    '成绩' => 'price',               // 价格格式
    '奖金' => 'dollar',              // 美元格式
    '备注' => 'GENERAL'              // 自动检测
];

$writer->writeSheetHeader('员工信息', $headerTypes);

// 写入数据
$writer->writeSheetRow('员工信息', [
    '张三',
    28,
    '1996-05-15',
    '2024-03-01 09:00:00',
    95.50,
    1234.56,
    '优秀员工'
]);

$writer->writeToFile('/path/to/employees.xlsx');
```

---

## 五、列选项和行选项

### 5.1 列选项 ($col_options)

在 `writeSheetHeader()` 方法中使用：

```php
$colOptions = [
    'suppress_row' => true|false,     // 是否抑制表头行（不显示表头）
    'widths' => [10, 20, 15],         // 列宽数组（单位：字符宽度）
    'auto_filter' => true|false,      // 启用自动筛选
    'freeze_rows' => 1,               // 冻结行数（通常冻结表头）
    'freeze_columns' => 1             // 冻结列数
];
```

#### 完整示例

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

$headerTypes = [
    'ID' => 'integer',
    '姓名' => 'string',
    '部门' => 'string',
    '入职日期' => 'date'
];

$colOptions = [
    'widths' => [10, 15, 20, 15],      // 设置每列宽度
    'auto_filter' => true,              // 启用筛选功能
    'freeze_rows' => 1,                 // 冻结首行（表头）
    'freeze_columns' => 1               // 冻结首列（ID列）
];

$writer->writeSheetHeader('员工列表', $headerTypes, $colOptions);

$writer->writeSheetRow('员工列表', [1, '张三', '技术部', '2024-01-15']);
$writer->writeSheetRow('员工列表', [2, '李四', '人事部', '2024-02-20']);

$writer->writeToFile('/path/to/employees.xlsx');
```

### 5.2 行选项 ($row_options)

在 `writeSheetRow()` 方法中使用：

```php
$rowOptions = [
    'height' => 20.5,                 // 行高
    'hidden' => true|false,           // 是否隐藏该行
    'collapsed' => true|false,        // 是否折叠（用于分组）
    // 可以为每个单元格单独设置样式
    0 => ['font' => 'Arial', 'font-size' => 12, 'color' => '#FF0000'],
    1 => ['fill' => '#FFFF00', 'halign' => 'center']
];
```

#### 单元格样式属性

| 属性 | 说明 | 可选值 | 示例 |
|------|------|--------|------|
| `font` | 字体名称 | Arial, Times New Roman, Comic Sans MS, Courier New | `'font' => 'Arial'` |
| `font-size` | 字体大小 | 数字 | `'font-size' => 12` |
| `font-style` | 字体样式 | bold, italic, underline, strike | `'font-style' => 'bold'` |
| `color` | 字体颜色 | #RRGGBB 格式 | `'color' => '#FF0000'` |
| `fill` | 背景填充色 | #RRGGBB 格式 | `'fill' => '#FFFF00'` |
| `halign` | 水平对齐 | general, left, right, justify, center | `'halign' => 'center'` |
| `valign` | 垂直对齐 | bottom, center, distributed, top | `'valign' => 'center'` |
| `wrap_text` | 自动换行 | true/false | `'wrap_text' => true` |
| `border` | 边框位置 | left, right, top, bottom（逗号分隔） | `'border' => 'left,right,top,bottom'` |
| `border-style` | 边框样式 | thin, medium, thick, dashed, dotted, double | `'border-style' => 'thin'` |
| `border-color` | 边框颜色 | #RRGGBB 格式 | `'border-color' => '#000000'` |

#### 完整示例

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

$writer->writeSheetHeader('报表', 
    ['项目' => 'string', '金额' => 'price'],
    ['widths' => [25, 15]]
);

// 普通数据行
$writer->writeSheetRow('报表', ['办公费用', 1500.50]);

// 带样式的行
$writer->writeSheetRow('报表', 
    ['总计', 1500.50],
    [
        'height' => 30,                     // 行高
        0 => [                              // A列样式
            'font' => 'Arial',
            'font-size' => 14,
            'font-style' => 'bold',
            'color' => '#FFFFFF',
            'fill' => '#4472C4',
            'halign' => 'center'
        ],
        1 => [                              // B列样式
            'font-size' => 14,
            'font-style' => 'bold',
            'color' => '#FF0000',
            'fill' => '#FFFF00',
            'halign' => 'center'
        ]
    ]
);

// 带边框的行
$writer->writeSheetRow('报表',
    ['备注', '这是重要信息'],
    [
        0 => [
            'border' => 'left,right,top,bottom',
            'border-style' => 'thin',
            'border-color' => '#000000'
        ],
        1 => [
            'border' => 'left,right,top,bottom',
            'border-style' => 'thin',
            'border-color' => '#000000',
            'wrap_text' => true
        ]
    ]
);

$writer->writeToFile('/path/to/report.xlsx');
```

---

## 六、实用工具方法

### 6.1 行列坐标转Excel单元格标识

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

// 行列坐标转 Excel 单元格标识
// 参数：行号（从0开始）, 列号（从0开始）, 是否绝对引用
$cell = Writer::xlsCell(0, 0, false);   // 返回: 'A1'
$cell = Writer::xlsCell(1, 2, false);   // 返回: 'C2'
$cell = Writer::xlsCell(0, 25, false);  // 返回: 'Z1'
$cell = Writer::xlsCell(0, 26, false);  // 返回: 'AA1'
```

### 6.2 清理文件名

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

// 清理文件名，移除非法字符
$filename = Writer::sanitize_filename('报告/2024:最终版.xlsx');
// 返回: '报告2024最终版.xlsx'
```

### 6.3 清理工作表名称

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

// 清理工作表名称，移除非法字符
$sheetName = Writer::sanitize_sheetname('成绩/最终版\\2024');
// 返回: '成绩最终版2024'
```

### 6.4 日期时间转换

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

// 日期时间转 Excel 日期格式
$excelDate = Writer::convert_date_time('2024-03-15 10:30:00');
// 返回: 45366.4375（Excel日期数字）

$excelDate = Writer::convert_date_time('2024-03-15');
// 返回: 45366.0
```

---

## 七、完整示例

### 7.1 导入 Excel 数据到系统

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Reader;

// 假设从上传的文件获取路径
$filePath = $_FILES['import']['tmp_name'];

try {
    $reader = new Reader($filePath);
    
    // 获取第一个工作表
    $sheetNames = $reader->getSheetNames();
    $firstSheet = array_key_first($sheetNames);
    
    // 读取数据
    $data = $reader->getSheetData($firstSheet);
    
    if(!$data || empty($data)) {
        die('文件中没有数据');
    }
    
    // 跳过表头（第一行）
    $header = array_shift($data);
    
    // 处理每一行数据
    $imported = 0;
    foreach ($data as $row) {
        if(empty($row)) continue;
        
        // 提取字段
        $studentData = [
            'name' => $row[0] ?? '',
            'student_no' => $row[1] ?? '',
            'class' => $row[2] ?? '',
            'score' => floatval($row[3] ?? 0)
        ];
        
        // 保存到数据库（示例）
        // $db->insert('students', $studentData);
        
        $imported++;
    }
    
    echo "成功导入 {$imported} 条数据";
    
} catch (\Exception $e) {
    die('导入失败: ' . $e->getMessage());
}
```

### 7.2 导出系统数据到 Excel

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

// 从数据库获取数据（示例）
// $students = $db->query('SELECT * FROM students')->fetchAll();

$students = [
    ['张三', 'S001', '一班', 95.5],
    ['李四', 'S002', '一班', 88.0],
    ['王五', 'S003', '二班', 92.0],
];

try {
    $writer = new Writer();
    
    // 设置文档属性
    $writer->setTitle('学生成绩表');
    $writer->setAuthor('教务处');
    $writer->setCompany('某某学校');
    
    // 定义表头
    $headerTypes = [
        '姓名' => 'string',
        '学号' => 'string',
        '班级' => 'string',
        '成绩' => 'price'
    ];
    
    // 列选项
    $colOptions = [
        'widths' => [15, 15, 15, 12],
        'auto_filter' => true,
        'freeze_rows' => 1
    ];
    
    // 表头样式
    $headerStyle = [
        'font' => 'Arial',
        'font-size' => 12,
        'font-style' => 'bold',
        'color' => '#FFFFFF',
        'fill' => '#4472C4',
        'halign' => 'center',
        'valign' => 'center'
    ];
    
    // 写入表头
    $colOptions[0] = $headerStyle;
    $colOptions[1] = $headerStyle;
    $colOptions[2] = $headerStyle;
    $colOptions[3] = $headerStyle;
    
    $writer->writeSheetHeader('学生成绩', $headerTypes, $colOptions);
    
    // 逐行写入数据
    foreach ($students as $index => $student) {
        $rowStyle = ($index % 2 == 0) 
            ? ['fill' => '#F2F2F2']  // 偶数行浅灰色背景
            : [];
            
        $writer->writeSheetRow('学生成绩', $student, [
            0 => $rowStyle,
            1 => $rowStyle,
            2 => $rowStyle,
            3 => $rowStyle
        ]);
    }
    
    // 输出到浏览器下载
    $filename = '学生成绩_' . date('Y-m-d') . '.xlsx';
    
    header('Content-Type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    header('Content-Disposition: attachment; filename="' . $filename . '"');
    header('Cache-Control: max-age=0');
    
    $writer->writeToStdOut();
    exit;
    
} catch (\Exception $e) {
    die('导出失败: ' . $e->getMessage());
}
```

### 7.3 生成带格式的报表

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

$writer = new Writer();

// 文档属性
$writer->setTitle('月度销售报表');
$writer->setAuthor('销售部');
$writer->setCompany('某某公司');

// 表头定义
$headerTypes = [
    '产品名称' => 'string',
    '销售数量' => 'integer',
    '单价' => 'price',
    '销售总额' => 'price',
    '销售日期' => 'date'
];

$colOptions = [
    'widths' => [25, 12, 12, 15, 15],
    'auto_filter' => true,
    'freeze_rows' => 1
];

// 样式定义
$headerStyle = [
    'font' => 'Arial',
    'font-size' => 11,
    'font-style' => 'bold',
    'color' => '#FFFFFF',
    'fill' => '#2E75B6',
    'halign' => 'center',
    'valign' => 'center',
    'border' => 'left,right,top,bottom',
    'border-style' => 'thin'
];

$titleStyle = [
    'font' => 'Arial',
    'font-size' => 16,
    'font-style' => 'bold',
    'color' => '#2E75B6',
    'halign' => 'center'
];

// 写入表头
$colOptions[0] = $headerStyle;
$colOptions[1] = $headerStyle;
$colOptions[2] = $headerStyle;
$colOptions[3] => $headerStyle;
$colOptions[4] = $headerStyle;

$writer->writeSheetHeader('销售报表', $headerTypes, $colOptions);

// 示例数据
$salesData = [
    ['产品A', 100, 50.00, 5000.00, '2024-03-01'],
    ['产品B', 150, 35.50, 5325.00, '2024-03-02'],
    ['产品C', 80, 75.00, 6000.00, '2024-03-03'],
    ['产品D', 200, 25.00, 5000.00, '2024-03-04'],
];

// 写入数据
$totalQuantity = 0;
$totalAmount = 0;

foreach ($salesData as $index => $row) {
    $totalQuantity += $row[1];
    $totalAmount += $row[3];
    
    // 交替行背景色
    $bgColor = ($index % 2 == 0) ? '#F2F7FB' : '#FFFFFF';
    
    $writer->writeSheetRow('销售报表', $row, [
        0 => ['fill' => $bgColor, 'border' => 'left,right,top,bottom', 'border-style' => 'thin'],
        1 => ['fill' => $bgColor, 'halign' => 'center', 'border' => 'left,right,top,bottom', 'border-style' => 'thin'],
        2 => ['fill' => $bgColor, 'halign' => 'center', 'border' => 'left,right,top,bottom', 'border-style' => 'thin'],
        3 => ['fill' => $bgColor, 'halign' => 'center', 'border' => 'left,right,top,bottom', 'border-style' => 'thin'],
        4 => ['fill' => $bgColor, 'halign' => 'center', 'border' => 'left,right,top,bottom', 'border-style' => 'thin']
    ]);
}

// 汇总行
$summaryStyle = [
    'font' => 'Arial',
    'font-size' => 11,
    'font-style' => 'bold',
    'fill' => '#D6E4F0',
    'border' => 'left,right,top,bottom',
    'border-style' => 'thin'
];

$writer->writeSheetRow('销售报表', 
    ['合计', $totalQuantity, '', $totalAmount, ''],
    [
        0 => $summaryStyle,
        1 => array_merge($summaryStyle, ['halign' => 'center']),
        2 => $summaryStyle,
        3 => array_merge($summaryStyle, ['halign' => 'center']),
        4 => $summaryStyle
    ]
);

$writer->writeToFile('/path/to/sales_report.xlsx');
```

---

## 八、注意事项

### 8.1 读取相关

- **文件编码**: Reader 假设 .xlsx 文件是有效的 XML ZIP 归档，如果文件损坏会抛出异常
- **共享字符串**: Excel 使用共享字符串表优化存储，Reader 自动处理
- **空单元格**: 解析后的数据中，空单元格值为 `null`
- **尾部空行**: 默认配置 `removeTrailingRows => true` 会自动移除尾部空行
- **工作表索引**: `getSheetData()` 可以使用名称（字符串）或 ID（从 0 开始的整数）
- **富文本**: 单元格可能包含富文本格式，Reader 会提取纯文本内容

### 8.2 写入相关

- **临时文件**: Writer 使用系统临时目录存储中间文件
  - 创建大型电子表格时，可能需要增加文件句柄限制
  - Linux/Mac: `ulimit -n 8192`
  - 使用 `setTempDir()` 指定临时文件目录
  
- **工作表名称限制**: 
  - 最大 31 个字符
  - 不能包含 `\ / ? * : [ ]` 等字符
  - 不能以单引号开头或结尾
  
- **Excel 限制**:
  - 最大行数: 1,048,576
  - 最大列数: 16,384

- **数据类型**: 
  - 字符串以 0 开头会被当作字符串处理（除非是 `0` 本身）
  - 超过 9 位的数字字符串会自动转为字符串类型避免精度丢失
  - 公式以 `=` 开头，如 `=SUM(A1:A10)`

- **样式性能**: 使用样式会增加内存消耗，建议在必要时才使用

- **写入顺序**: 
  - 必须先调用 `writeSheetHeader()` 或 `writeSheetRow()` 初始化工作表
  - 数据只能按顺序逐行写入，不能随机访问单元格

### 8.3 性能优化

- **大数据量**: 对于大量数据，建议：
  - 使用逐行写入而非一次性写入
  - 设置合适的临时目录
  - 避免过多使用单元格样式
  
- **内存管理**: Writer 在析构函数中自动清理临时文件

- **UTF-8 支持**: Buffer 类支持 UTF-8 编码，完美支持中文

### 8.4 常见错误处理

```php
<?php
use PHPEMS\Lib\Utils\Office\Xlsx\Reader;
use PHPEMS\Lib\Utils\Office\Xlsx\Writer;

// 错误1：文件不存在或损坏
try {
    $reader = new Reader('/nonexistent/file.xlsx');
} catch (\Exception $e) {
    // 处理: 检查文件路径和文件是否有效
    echo '文件错误: ' . $e->getMessage();
}

// 错误2：工作表不存在
try {
    $data = $reader->getSheetData('NonExistentSheet');
} catch (\Exception $e) {
    // 处理: 检查工作表名称是否正确
    echo '工作表错误: ' . $e->getMessage();
}

// 错误3：文件不可写
try {
    $writer->writeToFile('/readonly/path/output.xlsx');
} catch (\Exception $e) {
    // 处理: 检查文件权限
    echo '写入错误: ' . $e->getMessage();
}

// 错误4：临时文件问题
$writer = new Writer();
$writer->setTempDir('/path/to/writable/dir');  // 设置可写的临时目录
```

---

## 九、与其他库的对比

| 特性 | 本库 | PHPSpreadsheet | PhpExcel |
|------|------|----------------|----------|
| 文件大小 | 轻量（4个文件） | 重量级 | 重量级 |
| 内存占用 | 低（流式写入） | 高 | 高 |
| 读取支持 | ✅ 是 | ✅ 是 | ✅ 是 |
| 写入支持 | ✅ 是 | ✅ 是 | ✅ 是 |
| 样式支持 | ✅ 基础支持 | ✅ 完整支持 | ✅ 完整支持 |
| 图表支持 | ❌ 否 | ✅ 是 | ⚠️ 部分 |
| 学习曲线 | 🟢 低 | 🔴 高 | 🔴 高 |
| 适用场景 | 简单导入导出 | 复杂报表 | 复杂报表 |

---

## 十、总结

这个 XLSX 库是一个**轻量级、高性能**的 Excel 文件处理库，非常适合以下场景：

### 适用场景

1. ✅ **数据导入**: 从 Excel 文件读取数据到系统
2. ✅ **数据导出**: 将系统数据导出为 Excel 文件
3. ✅ **简单报表**: 生成格式简单的报表文件
4. ✅ **批量处理**: 处理大量数据而不用担心内存溢出

### 优势

- 🚀 代码简洁，易于理解和使用
- 💾 流式写入，内存占用低
- 🎨 支持基本的样式和格式
- 🗑️ 自动处理临时文件

### 局限

- ❌ 不支持读取现有文件并修改（只能创建新文件或读取）
- ❌ 不支持图表、图片等高级功能
- ⚠️ 样式功能相对基础

对于 Magnolia 考试管理系统来说，这个库完全满足导入导出试题、成绩报表等日常需求。

---

**文档版本**: v1.0  
**最后更新**: 2026-06-16  
**库位置**: `lib/Utils/Office/xlsx/`