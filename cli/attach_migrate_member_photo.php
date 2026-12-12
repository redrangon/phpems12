<?php
/**
 * 会员证件照迁移：storage/attach/public → storage/attach/private + x2_attach 登记
 *
 * 用法：
 *   php cli/attach_migrate_member_photo.php              # dry-run，只打印计划
 *   php cli/attach_migrate_member_photo.php --apply      # 执行迁移（先备份再移动）
 *   php cli/attach_migrate_member_photo.php --rollback=doc/member-photo-migrate-xxx.csv
 *
 * 字段：mphoto（生活照）、mpassportimg（身份证照）
 * 备份：storage/attach/backup/<时间戳>/，建议保留 30 天后手工清理
 */
define('PEPATH', dirname(__DIR__));
require_once(PEPATH . '/boot/cli.php');

use PHPEMS\App\Attach\Service\Model\Attach;
use PHPEMS\App\Member\Service\Model\Member;

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

const FIELD_MAP = [
    'mphoto' => ['key' => 'mphotokey', 'ref' => 'member.mphoto'],
    'mpassportimg' => ['key' => 'mpassportimgkey', 'ref' => 'member.mpassportimg'],
];

$apply = in_array('--apply', $argv, true);
$rollbackFile = '';
foreach ($argv as $arg) {
    if (str_starts_with($arg, '--rollback=')) {
        $rollbackFile = substr($arg, strlen('--rollback='));
    }
}

$privateDir = PEPATH . '/storage/attach/private';
if (!is_dir($privateDir) && !mkdir($privateDir, 0755, true) && !is_dir($privateDir)) {
    fwrite(STDERR, "无法创建 private 目录：{$privateDir}\n");
    exit(1);
}

if ($rollbackFile !== '') {
    exit(rollback($rollbackFile));
}

function mimeToExt(string $file): ?string
{
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($file);
    return match ($mime) {
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        default => null,
    };
}

function resolveSource(string $stored): ?string
{
    $stored = trim(str_replace('\\', '/', $stored));
    if ($stored === '') {
        return null;
    }
    if (str_starts_with($stored, './')) {
        $stored = substr($stored, 2);
    }
    // 仅处理 public 附件路径，其他形态跳过
    if (!str_starts_with($stored, 'storage/attach/public/')) {
        return null;
    }
    $abs = PEPATH . '/' . $stored;
    return is_file($abs) ? $abs : null;
}

function rollback(string $csv): int
{
    if (!is_file($csv)) {
        fwrite(STDERR, "回滚文件不存在：{$csv}\n");
        return 1;
    }
    $fp = fopen($csv, 'r');
    $header = fgetcsv($fp);
    $done = 0;
    while (($row = fgetcsv($fp)) !== false) {
        if (count($row) < 7) {
            continue;
        }
        [$mid, $field, $oldPath, $newPath, $key, $backup] = array_pad($row, 6, '');
        $absNew = PEPATH . '/' . $newPath;
        $absOld = PEPATH . '/' . $oldPath;
        if (is_file($absNew)) {
            $dir = dirname($absOld);
            if (!is_dir($dir)) {
                mkdir($dir, 0755, true);
            }
            rename($absNew, $absOld);
        }
        Attach::getQuery()->where('attachkey', $key)->delete();
        $member = Member::find((int)$mid);
        if ($member->mid) {
            $member->$field = $oldPath;
            $keyField = FIELD_MAP[$field]['key'] ?? '';
            if ($keyField !== '') {
                $member->$keyField = '';
            }
            $member->save();
        }
        $done++;
        echo "ROLLBACK mid={$mid} {$field}\n";
    }
    fclose($fp);
    echo "回滚完成：{$done} 条\n";
    return 0;
}

$members = Member::getQuery()->get();

$plan = [];
foreach ($members as $row) {
    foreach (FIELD_MAP as $field => $meta) {
        $stored = trim((string)($row[$field] ?? ''));
        if ($stored === '') {
            continue;
        }
        $src = resolveSource($stored);
        if ($src === null) {
            echo "SKIP mid={$row['mid']} {$field} 非 public 路径或文件不存在：{$stored}\n";
            continue;
        }
        $ext = mimeToExt($src);
        if ($ext === null) {
            echo "SKIP mid={$row['mid']} {$field} 非 jpg/png：{$stored}\n";
            continue;
        }
        $size = filesize($src);
        if ($size > 10485760) {
            echo "SKIP mid={$row['mid']} {$field} 超过 10MB：{$stored}\n";
            continue;
        }
        $plan[] = [
            'mid' => (int)$row['mid'],
            'field' => $field,
            'keyField' => $meta['key'],
            'ref' => $meta['ref'],
            'oldPath' => $stored,
            'src' => $src,
            'ext' => $ext,
            'size' => $size,
            'mime' => $ext === 'jpg' ? 'image/jpeg' : 'image/png',
        ];
    }
}

if (!$plan) {
    echo "没有需要迁移的记录。\n";
    exit(0);
}

$stamp = date('Ymd_His');
$backupDir = PEPATH . '/storage/attach/backup/' . $stamp;
$csvPath = PEPATH . '/doc/member-photo-migrate-' . $stamp . '.csv';

if (!$apply) {
    echo "DRY-RUN（共 " . count($plan) . " 项，未做任何修改）\n";
    foreach ($plan as $item) {
        $newRel = 'storage/attach/private/' . date('Ymd') . '/' . bin2hex(random_bytes(16)) . '.' . $item['ext'];
        echo sprintf(
            "mid=%d %-13s %s -> %s (%s, %dB)\n",
            $item['mid'],
            $item['field'],
            $item['oldPath'],
            $newRel,
            $item['mime'],
            $item['size']
        );
    }
    echo "执行迁移请追加 --apply\n";
    exit(0);
}

if (!is_dir($backupDir) && !mkdir($backupDir, 0755, true) && !is_dir($backupDir)) {
    fwrite(STDERR, "无法创建备份目录：{$backupDir}\n");
    exit(1);
}
$csv = fopen($csvPath, 'w');
fputcsv($csv, ['mid', 'field', 'oldpath', 'newpath', 'attachkey', 'backup', 'mime', 'size']);
fclose($csv);

$ok = 0;
foreach ($plan as $item) {
    $newRel = 'storage/attach/private/' . date('Ymd') . '/' . bin2hex(random_bytes(16)) . '.' . $item['ext'];
    $absNew = PEPATH . '/' . $newRel;
    $newDir = dirname($absNew);
    if (!is_dir($newDir) && !mkdir($newDir, 0755, true) && !is_dir($newDir)) {
        echo "FAIL mid={$item['mid']} 无法创建目录 {$newDir}\n";
        continue;
    }

    // 1. 先备份到不可 Web 访问的目录
    $backupAbs = $backupDir . '/' . $item['mid'] . '-' . $item['field'] . '-' . basename($item['oldPath']);
    if (!copy($item['src'], $backupAbs)) {
        echo "FAIL mid={$item['mid']} 备份失败 {$item['oldPath']}\n";
        continue;
    }

    // 2. 移动文件（旧 URL 立即失效）
    if (!rename($item['src'], $absNew)) {
        echo "FAIL mid={$item['mid']} 移动失败 {$item['oldPath']}\n";
        continue;
    }

    // 3. 登记附件
    $key = bin2hex(random_bytes(16));
    $attach = Attach::fillWithInit([
        'attachkey' => $key,
        'attachscope' => 'private',
        'attachpath' => $newRel,
        'attachname' => basename($item['oldPath']),
        'attachext' => $item['ext'],
        'attachmime' => $item['mime'],
        'attachsize' => $item['size'],
        'attachhash' => (string)hash_file('sha256', $absNew),
        'attachowner' => '',
        'attachreftype' => $item['ref'],
        'attachrefid' => (string)$item['mid'],
        'attachstatus' => 1,
        'attachtime' => TIME,
        'attachupdatetime' => TIME,
    ]);
    if (!$attach->save()) {
        rename($absNew, $item['src']);
        echo "FAIL mid={$item['mid']} 附件登记失败，已回退文件\n";
        continue;
    }

    // 4. 更新会员字段
    $member = Member::find($item['mid']);
    $member->{$item['field']} = $newRel;
    $member->{$item['keyField']} = $key;
    if (!$member->save()) {
        Attach::getQuery()->where('attachkey', $key)->delete();
        rename($absNew, $item['src']);
        echo "FAIL mid={$item['mid']} 会员字段更新失败，已回退\n";
        continue;
    }

    $csv = fopen($csvPath, 'a');
    fputcsv($csv, [
        $item['mid'],
        $item['field'],
        $item['oldPath'],
        $newRel,
        $key,
        'storage/attach/backup/' . $stamp . '/' . basename($backupAbs),
        $item['mime'],
        $item['size'],
    ]);
    fclose($csv);

    $ok++;
    echo "OK mid={$item['mid']} {$item['field']} -> {$newRel} key={$key}\n";
}

echo "迁移完成：{$ok}/" . count($plan) . "，备份目录 {$backupDir}\n";
echo "回滚清单：{$csvPath}\n";
exit(0);
