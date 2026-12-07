# PHPStan 报警信息（Hook 相关文件）



* 生成时间：2026-11-25

* PHPStan：项目现有 1.12.x

* 分析级别：level 5

* 分析范围：`lib/Plugin`、`lib/Core/Router.php`、`lib/Core/Disclose.php`、`lib/Core/Flow/Tpl.php`、`lib/Rules/Model.php`、`app/Exam/Controller/Master/Paper.php`

* 结果：共 60 条，`lib/Plugin` 目录 0 条

## 分类统计



| 文件                                     | 数量 |
| -------------------------------------- | -- |
| `app/Exam/Controller/Master/Paper.php` | 49 |
| `lib/Core/Disclose.php`                | 3  |
| `lib/Core/Router.php`                  | 4  |
| `lib/Rules/Model.php`                  | 4  |

## 说明

这批告警主要来自框架现有的动态属性访问、全局辅助函数和全局常量，PHPStan 目前无法识别：



* `Model` 的 `__get` 动态属性，导致大量 `Access to an undefined property`；

* `boot/helpers.php` 中的全局函数 `DI()`、`error()`；

* 全局常量 `TIME`；

* `Model` 原有 `new static()` 写法。

另外 `Paper.php:91` 的 `Variable $question might not be defined` 是实际可关注的问题，位于题帽题导出循环中。

## 原始输出



```
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:57:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examQuestions.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:57:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examQuestions.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:58:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examSetting.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:58:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examSetting.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:91:Variable $question might not be defined.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:283:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$exam.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:312:Constant TIME not found.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:320:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examsetting.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:321:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examquestions.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:323:Function error not found.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:334:Access to an undefined property PHPEMS\Lib\Core\Request\RequestInterface::$examid.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:336:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examid.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:336:Function error not found.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$exam.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$exampassmark.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examquestions.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examscalemodel.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examscore.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examsetting.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examsubject.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examtotalscore.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:356:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examtotaltime.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$exam.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$exampassmark.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examquestions.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examscalemodel.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examscore.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examsetting.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examsubject.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examtotalscore.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:358:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examtotaltime.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:360:Function error not found.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:371:Access to an undefined property PHPEMS\Lib\Core\Request\RequestInterface::$ids.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:372:Function error not found.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:380:Access to an undefined property PHPEMS\Lib\Core\Request\RequestInterface::$paperid.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:382:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examid.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:382:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examtype.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:384:Function error not found.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:386:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examquestions.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:387:Function error not found.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:388:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examscore.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:389:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examsetting.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:444:Access to an undefined property PHPEMS\Lib\Core\Request\RequestInterface::$subjectid.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:457:Access to an undefined property PHPEMS\Lib\Core\Request\RequestInterface::$paperid.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:459:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examsetting.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:459:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examsetting.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:460:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examquestions.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:460:Access to an undefined property PHPEMS\App\Exam\Service\Model\ExamPaper::$examquestions.
D:\wwwroot\127.0.0.1\compe12\app\Exam\Controller\Master\Paper.php:474:Access to an undefined property PHPEMS\Lib\Core\Request\RequestInterface::$search.
D:\wwwroot\127.0.0.1\compe12\lib\Core\Disclose.php:62:Function DI not found.
D:\wwwroot\127.0.0.1\compe12\lib\Core\Disclose.php:78:Function DI not found.
D:\wwwroot\127.0.0.1\compe12\lib\Core\Disclose.php:98:Function DI not found.
D:\wwwroot\127.0.0.1\compe12\lib\Core\Router.php:31:Function DI not found.
D:\wwwroot\127.0.0.1\compe12\lib\Core\Router.php:44:Function DI not found.
D:\wwwroot\127.0.0.1\compe12\lib\Core\Router.php:62:Function DI not found.
D:\wwwroot\127.0.0.1\compe12\lib\Core\Router.php:74:Function DI not found.
D:\wwwroot\127.0.0.1\compe12\lib\Rules\Model.php:42:Unsafe usage of new static().
D:\wwwroot\127.0.0.1\compe12\lib\Rules\Model.php:162:Unsafe usage of new static().
D:\wwwroot\127.0.0.1\compe12\lib\Rules\Model.php:170:Function DI not found.
D:\wwwroot\127.0.0.1\compe12\lib\Rules\Model.php:175:Function DI not found.
```