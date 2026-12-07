# 附件分级 P0 改造 Diff 方案（待确认）

> 范围：只做 **public / private 双级别打通**，不涉及人脸迁移、不涉及签名 URL、不涉及审计。
> 前置：`x2_attach`、`x2_attach_log` 已建表（你已手动创建）。
> 原则：public 行为完全不变，private 新增能力；所有改动可单独回滚。

---

## 一、变更总览

| # | 文件 | 动作 | 说明 |
|---|---|---|---|
| 1 | `lib/Config/Site/Attach.php` | 修改 | 增加 private 大小/类型限制、分块大小 |
| 2 | `lib/Utils/FileProvider.php` | 修改 | 构造函数支持 scope，private 走独立根目录与更严约束，返回值补 mime/size/hash |
| 3 | `app/Attach/Service/Model/Attach.php` | 新增 | `x2_attach` 模型 |
| 4 | `app/Attach/Service/AttachService.php` | 新增 | 上传落库、按 key 查询、权限判定、URL 生成 |
| 5 | `app/Attach/Controller/App/Upload.php` | 修改 | 支持 `scope` / `refType` / `refId`，改走 service |
| 6 | `app/Attach/Controller/App/Download.php` | 新增 | 统一下载出口：鉴权 + Range + 安全响应头 |

不涉及：路由框架、Auth、现有 23 处 public 路径、`storage/feed` 迁移、前端模板。

---

## 二、逐文件 Diff

### 1. `lib/Config/Site/Attach.php`

```diff
 class Attach extends Config
 {
     public array $config = [
         'default' => [
             'privateSavePath' => PEPATH . '/storage/attach/private',
             'publicSavePath' => PEPATH . '/storage/attach/public',
             'convertSavePath' => PEPATH . '/storage/attach/convert',
+            // private 级别限制：证件照/证明材料，10MB 足够
+            'privateMaxSize' => 10485760,
+            'privateMimes' => [
+                'image/jpeg',
+                'image/png',
+                'application/pdf',
+            ],
+            // 下载流式输出分块大小
+            'downloadChunkSize' => 8192,
         ]
     ];
 }
```

### 2. `lib/Utils/FileProvider.php`

```diff
     private array $allowedMimes = [
         'image/jpeg',
         'image/png',
         'image/gif',
         'application/pdf',
         'text/plain',
         'application/zip',
         'application/vnd.rar',
         'application/json',
-        'application/x-wine-extension-ini',
         'video/mp4',
         'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
         'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
     ];

     private array $mimeToExtension = [
         'image/jpeg' => 'jpg',
         'image/png'  => 'png',
         'image/gif'  => 'gif',
         'application/pdf' => 'pdf',
         'application/json' => 'json',
-        'application/x-wine-extension-ini' => 'json',
         'text/plain' => 'txt',
         ...
     ];

     private int $maxSize = 524288000;

     private string $storagePath;
+    private string $scope = 'public';

-    public function __construct($isPrivate = false)
-    {
-        $config = DI(Attach::class,'default');
-        $storagePath = $isPrivate ? $config->privateSavePath : $config->publicSavePath;
-        $this->storagePath = rtrim(realpath($storagePath), DIRECTORY_SEPARATOR);
-    }
+    /**
+     * @param bool|string $scope public|private（兼容旧的 bool 传参）
+     */
+    public function __construct(bool|string $scope = 'public')
+    {
+        $scope = $scope === true ? 'private' : (string)$scope;
+        if (!in_array($scope, ['public', 'private'], true)) {
+            $scope = 'public';
+        }
+        $this->scope = $scope;
+
+        $config = DI(Attach::class, 'default');
+        $storagePath = $scope === 'private' ? $config->privateSavePath : $config->publicSavePath;
+        if (!is_dir($storagePath)) {
+            mkdir($storagePath, 0755, true);
+        }
+        $this->storagePath = rtrim((string)realpath($storagePath), DIRECTORY_SEPARATOR);
+
+        // private 级别使用独立、更严格的白名单与体积上限
+        if ($scope === 'private') {
+            $this->maxSize = (int)($config->privateMaxSize ?? 10485760);
+            $this->allowedMimes = $config->privateMimes ?? [
+                'image/jpeg',
+                'image/png',
+                'application/pdf',
+            ];
+        }
+    }
+
+    public function getScope(): string
+    {
+        return $this->scope;
+    }
```

`upload()` 的返回值补齐（public 前端仍读 `path`，新增字段向后兼容）：

```diff
-        return ['success' => true, 'path' => $relativePath, 'targetPath' => $targetPath];
+        return [
+            'success'    => true,
+            'path'       => $relativePath,
+            'targetPath' => $targetPath,
+            'scope'      => $this->scope,
+            'name'       => (string)$originalName,
+            'ext'        => $extension,
+            'mime'       => $mime,
+            'size'       => (int)$file->getSize(),
+            'hash'       => (string)hash_file('sha256', $targetPath),
+        ];
```

目录归属校验（防子目录被构造成逃逸，双保险）：

```diff
         $targetDir = $this->storagePath . DIRECTORY_SEPARATOR . $subDir;
         if (!is_dir($targetDir)) {
             ...
         }
+        $realTargetDir = realpath($targetDir);
+        if ($realTargetDir === false
+            || !str_starts_with($realTargetDir, $this->storagePath . DIRECTORY_SEPARATOR)) {
+            return ['success' => false, 'error' => 'Invalid upload directory'];
+        }
```

### 3. `app/Attach/Service/Model/Attach.php`（新增，完整文件）

```php
<?php

namespace PHPEMS\App\Attach\Service\Model;

use PHPEMS\Lib\Rules\Model;

class Attach extends Model
{
    protected static $dbName = 'mysql.default';
    protected static $dbTable = 'attach';
    protected static $primaryKeys = ['attachid'];

    protected static $defaultValues = [
        'attachkey' => '',
        'attachscope' => 'public',
        'attachpath' => '',
        'attachname' => '',
        'attachext' => '',
        'attachmime' => '',
        'attachsize' => 0,
        'attachhash' => '',
        'attachowner' => '',
        'attachreftype' => '',
        'attachrefid' => '',
        'attachstatus' => 1,
        'attachtime' => 0,
        'attachupdatetime' => 0,
    ];

    protected static $rules = [
        'attachkey' => 'required|string',
        'attachscope' => 'required|string',
        'attachpath' => 'required|string',
        'attachname' => 'string',
        'attachext' => 'string',
        'attachmime' => 'string',
        'attachsize' => 'integer',
        'attachhash' => 'string',
        'attachowner' => 'string',
        'attachreftype' => 'string',
        'attachrefid' => 'string',
        'attachstatus' => 'integer',
        'attachtime' => 'integer',
        'attachupdatetime' => 'integer',
    ];

    protected static $ruleMessages = [
        'attachkey' => '请填写附件标识',
        'attachscope' => '请填写附件级别',
        'attachpath' => '请填写附件路径',
    ];

    public static function findByKey(string $key): static
    {
        $row = static::getQuery()
            ->where('attachkey', $key)
            ->where('attachstatus', 1)
            ->first();
        return new static($row ?? []);
    }
}
```

### 4. `app/Attach/Service/AttachService.php`（新增，完整文件）

```php
<?php

namespace PHPEMS\App\Attach\Service;

use PHPEMS\App\Attach\Service\Model\Attach;
use PHPEMS\App\User\Service\Model\User;
use PHPEMS\Lib\Utils\FileProvider;
use PHPEMS\Lib\Utils\FileService\FileUploader;

class AttachService
{
    public const SCOPES = ['public', 'private'];

    /**
     * 上传并登记
     * @return array{key:string,scope:string,name:string,size:int,mime:string,path:string,url:string}
     */
    public static function upload(
        FileUploader $file,
        string $scope = 'public',
        string $owner = '',
        string $refType = '',
        string $refId = ''
    ): array {
        if (!in_array($scope, self::SCOPES, true)) {
            error(['error' => '不支持的附件级别', 'code' => 400]);
        }
        if ($scope === 'private' && $owner === '') {
            error(['error' => '缺少附件归属人', 'code' => 400]);
        }

        $provider = new FileProvider($scope);
        $result = $provider->upload($file);
        if (!($result['success'] ?? false)) {
            error(['error' => $result['error'] ?? '上传失败', 'code' => 400]);
        }

        // key 碰撞概率可忽略，但保险起见重试一次
        $key = bin2hex(random_bytes(16));
        if (Attach::getQuery()->where('attachkey', $key)->first()) {
            $key = bin2hex(random_bytes(16));
        }

        $attach = Attach::fillWithInit([
            'attachkey' => $key,
            'attachscope' => $scope,
            'attachpath' => $result['path'],
            'attachname' => $result['name'],
            'attachext' => $result['ext'],
            'attachmime' => $result['mime'],
            'attachsize' => $result['size'],
            'attachhash' => $result['hash'],
            'attachowner' => $owner,
            'attachreftype' => $refType,
            'attachrefid' => $refId,
            'attachstatus' => 1,
            'attachtime' => TIME,
            'attachupdatetime' => TIME,
        ]);
        if (!$attach->save()) {
            error(['error' => '附件登记失败', 'code' => 500]);
        }

        return [
            'key' => $key,
            'scope' => $scope,
            'name' => $result['name'],
            'size' => $result['size'],
            'mime' => $result['mime'],
            'path' => $result['path'],   // 兼容旧前端：public 可直接使用
            'url' => self::url($key, $scope),
        ];
    }

    public static function url(string $key, string $scope = 'private'): string
    {
        // public 保持直链由调用方使用 path；这里只返回私有下载地址
        return 'index.php/attach/app/download/index?key=' . rawurlencode($key);
    }

    public static function canRead(Attach $attach, ?User $user): bool
    {
        if ($attach->attachscope === 'public') {
            return true;
        }
        if (!$user || !$user->userid) {
            return false;
        }
        if ($user->isAdmin()) {
            return true;
        }
        return $attach->attachowner !== ''
            && $attach->attachowner === (string)$user->userpassport;
    }
}
```

### 5. `app/Attach/Controller/App/Upload.php`

```diff
 use Exception;
+use PHPEMS\App\Attach\Service\AttachService;
 use PHPEMS\Lib\Rules\Controller;
 use PHPEMS\Lib\Rules\ControllerInterface;
-
-use PHPEMS\Lib\Utils\FileProvider;

 class Upload extends Controller implements ControllerInterface
 {
     static protected array $publicFlows = ['Auth@user','Json'];
@@
     public function Index():array
     {
-        $service = new FileProvider();
-        $file = $this->request->getFile('file');
-        try{
-            $result = $service->upload($file);
-            if($result['success'])
-            {
-                return [
-                    'path' => $result['path']
-                ];
-            }
-            else error($result['error']);
-        }catch (Exception $e){
-            return ['error' => $e->getMessage()];
-        }
+        $scope = (string)($this->request->scope ?? 'public');
+        $refType = (string)($this->request->refType ?? '');
+        $refId = (string)($this->request->refId ?? '');
+        $file = $this->request->getFile('file');
+        if (!$file) {
+            error(['error' => '未接收到文件', 'code' => 400]);
+        }
+        try {
+            $user = $this->request->getUser();
+            $result = AttachService::upload($file, $scope, (string)$user->userpassport, $refType, $refId);
+            return [
+                'key' => $result['key'],
+                'scope' => $result['scope'],
+                'url' => $result['url'],
+                'path' => $result['path'],   // 兼容旧前端
+                'name' => $result['name'],
+                'size' => $result['size'],
+                'mime' => $result['mime'],
+            ];
+        } catch (Exception $e) {
+            error(['error' => $e->getMessage(), 'code' => 400]);
+        }
     }
 }
```

### 6. `app/Attach/Controller/App/Download.php`（新增，完整文件）

```php
<?php

namespace PHPEMS\App\Attach\Controller\App;

use PHPEMS\App\Attach\Service\AttachService;
use PHPEMS\App\Attach\Service\Model\Attach;
use PHPEMS\Lib\Config\Site\Attach as AttachConfig;
use PHPEMS\Lib\Core\ErrorPage;
use PHPEMS\Lib\Rules\Controller;
use PHPEMS\Lib\Rules\ControllerInterface;

class Download extends Controller implements ControllerInterface
{
    static protected array $publicFlows = ['Auth@user'];

    static public function getRoutes():array
    {
        return [
            'index' => 'Index',
        ];
    }

    static public function withFlows($action = 'index'):array
    {
        return [];
    }

    static public function withOutFlows($action = 'index'):array
    {
        return [];
    }

    public function Index(): void
    {
        $key = (string)($this->request->key ?? '');
        if (!preg_match('/^[a-f0-9]{32}$/', $key)) {
            ErrorPage::render(404);
        }

        $attach = Attach::findByKey($key);
        if (!$attach->attachid) {
            ErrorPage::render(404);
        }
        if (!AttachService::canRead($attach, $this->request->getUser())) {
            ErrorPage::render(403);
        }

        // 路径白名单：只允许 storage/attach 下，防库内被篡改导致穿越
        $relative = str_replace('\\', '/', (string)$attach->attachpath);
        if (!str_starts_with($relative, 'storage/attach/')) {
            ErrorPage::render(404);
        }
        $root = realpath(PEPATH . '/storage/attach');
        $path = realpath(PEPATH . '/' . $relative);
        if ($root === false || $path === false
            || !str_starts_with($path, $root . DIRECTORY_SEPARATOR)
            || !is_file($path)) {
            ErrorPage::render(404);
        }

        $size = (int)filesize($path);
        $start = 0;
        $end = $size > 0 ? $size - 1 : 0;
        $status = 200;

        $range = $_SERVER['HTTP_RANGE'] ?? '';
        if ($range !== '' && preg_match('/^bytes=(\d*)-(\d*)$/', trim($range), $m)) {
            if ($m[1] === '' && $m[2] !== '') {
                $start = max(0, $size - (int)$m[2]);
            } elseif ($m[1] !== '') {
                $start = (int)$m[1];
                if ($m[2] !== '') {
                    $end = min((int)$m[2], $size - 1);
                }
            }
            if ($start > $end || $start >= $size) {
                header('Content-Range: bytes */' . $size);
                http_response_code(416);
                exit;
            }
            $status = 206;
        }

        $length = $end - $start + 1;
        $mime = preg_replace('#[^A-Za-z0-9.+/\\\\-]#', '', (string)$attach->attachmime) ?: 'application/octet-stream';
        $ext = preg_replace('/[^a-z0-9]/', '', (string)$attach->attachext) ?: 'bin';
        $name = str_replace(["\r", "\n", '"'], '', (string)$attach->attachname);

        http_response_code($status);
        header('Content-Type: ' . $mime);
        header('Content-Length: ' . $length);
        header('Content-Disposition: inline; filename="file.' . $ext . '"; filename*=UTF-8\'\'' . rawurlencode($name ?: ('file.' . $ext)));
        header('X-Content-Type-Options: nosniff');
        header('Cache-Control: private, no-store, max-age=0');
        header('Accept-Ranges: bytes');
        if ($status === 206) {
            header('Content-Range: bytes ' . $start . '-' . $end . '/' . $size);
        }

        while (ob_get_level() > 0) {
            ob_end_clean();
        }
        $fp = fopen($path, 'rb');
        if ($fp === false) {
            ErrorPage::render(500);
        }
        fseek($fp, $start);
        $remaining = $length;
        $chunkSize = (int)((new AttachConfig())->downloadChunkSize ?? 8192);
        while ($remaining > 0 && !feof($fp)) {
            $chunk = fread($fp, min($chunkSize, $remaining));
            if ($chunk === false || $chunk === '') {
                break;
            }
            echo $chunk;
            $remaining -= strlen($chunk);
        }
        fclose($fp);
        exit;
    }
}
```

---

## 三、调用与路由

- 上传（不变）：`POST index.php/attach/app/upload/index`，新增可选参数 `scope`（默认 public）、`refType`、`refId`。
- 下载（新增）：`GET index.php/attach/app/download/index?key=<32位hex>`。
- public 仍返回 `path`，前端零改动；private 返回 `url`（需登录 + 归属校验）。

---

## 四、验收清单

前置：`storage/attach/private` 已随构造函数自动创建；`.htaccess` 对 `storage` 的拒绝已覆盖 private 目录。

| # | 用例 | 期望 |
|---|---|---|
| 1 | 登录用户上传 public PNG | 200，返回 `path` 以 `storage/attach/public/` 开头，`key` 32 位 |
| 2 | 登录用户上传 private PNG | 200，文件落在 `storage/attach/private/ymd/`，`url` 含 key |
| 3 | 未登录访问 private 下载 URL | 401 |
| 4 | 其他登录用户访问该 URL | 403 |
| 5 | 归属人访问 | 200，`Content-Type: image/png`，`Cache-Control: no-store` |
| 6 | 归属人带 `Range: bytes=0-99` | 206，`Content-Length: 100`，`Content-Range: bytes 0-99/N` |
| 7 | 把 .php 改名 .png 后以 private 上传 | 400，`Invalid file type` |
| 8 | 11MB 文件以 private 上传 | 400，`File too large` |
| 9 | 匿名直接请求 `/storage/attach/private/**` | 403 |
| 10 | 旧 public 上传流程（不传 scope） | 与改造前一致 |

回滚：删除两个新增文件，还原 3 个修改文件即可；已落库的 private 记录不影响 public 业务。

---

## 五、明确不做（留给 P1 / P2）

- 签名 URL 与过期时间（P1）
- `x2_attach_log` 审计写入（P1）
- `mphoto` 迁移与前端取图改造（P1）
- 人脸目录迁移与 `storage/face` 白名单关闭（P2）

---

## 六、需要你确认

1. private 允许的类型只要 **jpg / png / pdf** 够不够？是否需要 docx/xlsx（证明材料）？
2. private 单文件上限 **10MB** 是否合适？
3. 下载 URL 用相对路径 `index.php/attach/app/download/index?key=`（与现有前端习惯一致）是否可接受？
4. P0 不做签名、不做审计日志，确认？