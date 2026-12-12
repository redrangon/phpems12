<?php

namespace PHPEMS\App\Cert\Service;

use PHPEMS\App\Cert\Service\Model\Cert;
use PHPEMS\App\Cert\Service\Model\CertMember;
use PHPEMS\App\Member\Service\Model\Member;
use PHPEMS\Lib\DataBase\QueryBuilder;

/**
 * 证书业务：查询、版面指令解析、变量替换、证书图片生成与缓存。
 *
 * 版面指令（cert.cetags）每行一条：
 *   txt,x,y,文本,字号
 *   img,x,y,站内图片路径,宽,高
 *   qrcode,x,y,二维码内容,宽,高
 * x/y 为模板原图像素坐标，文本的 y 表示文字顶部。
 */
class CertService
{
    private const IMAGE_DIR = 'storage/cert';

    private const TEXT_VARIABLES = [
        '{username}' => 'username',
        '{passport}' => 'passport',
        '{passport_masked}' => 'passportMasked',
        '{certsn}' => 'certsn',
        '{ceqtime}' => 'ceqtime',
        '{cemexpirytime}' => 'cemexpirytime',
    ];

    public static function getCertQueryWithMember(): QueryBuilder
    {
        $memberTable = CertMember::getTableName();
        $certKey = Cert::getPrimaryKey();
        return Cert::getQuery()->join($memberTable, 'cemceid', '=', $certKey);
    }

    /**
     * 解析版面指令；空行、注释行、非法行直接跳过。
     *
     * @return array<int, array<string, mixed>>
     */
    public static function directives(?string $raw): array
    {
        if ($raw === null || trim($raw) === '') {
            return [];
        }

        $out = [];
        foreach (preg_split("/\r\n|\r|\n/", $raw) ?: [] as $line) {
            $line = trim($line);
            if ($line === '' || str_starts_with($line, '#') || str_starts_with($line, '--')) {
                continue;
            }

            if (preg_match('/^(txt|img|qrcode)\s*,\s*(-?\d+)\s*,\s*(-?\d+)\s*,\s*(.*)$/i', $line, $m) !== 1) {
                self::log('忽略非法指令：' . $line);
                continue;
            }

            $type = strtolower($m[1]);
            $x = (int)$m[2];
            $y = (int)$m[3];
            $rest = trim($m[4]);

            if ($type === 'txt') {
                if (preg_match('/^(.*),(\d+)\s*$/s', $rest, $t) !== 1) {
                    self::log('忽略非法文本指令：' . $line);
                    continue;
                }
                $content = trim($t[1]);
                $size = (int)$t[2];
                if ($content === '' || $size <= 0) {
                    self::log('忽略空文本或非法字号：' . $line);
                    continue;
                }
                $out[] = ['type' => 'txt', 'x' => $x, 'y' => $y, 'content' => $content, 'size' => $size];
                continue;
            }

            if (preg_match('/^(.*),(\d+),(\d+)\s*$/s', $rest, $t) !== 1) {
                self::log('忽略非法图片指令：' . $line);
                continue;
            }

            $content = trim($t[1]);
            $width = (int)$t[2];
            $height = (int)$t[3];
            if ($content === '' || $width <= 0 || $height <= 0) {
                self::log('忽略空内容或非法尺寸：' . $line);
                continue;
            }

            $out[] = $type === 'img'
                ? ['type' => 'img', 'x' => $x, 'y' => $y, 'src' => $content, 'width' => $width, 'height' => $height]
                : ['type' => 'qrcode', 'x' => $x, 'y' => $y, 'text' => $content, 'width' => $width, 'height' => $height];
        }

        return $out;
    }

    /**
     * 未配置版面时使用的默认版式：标题、姓名、编号、发证日期。
     *
     * @return array<int, array<string, mixed>>
     */
    public static function defaultDirectives(int $width, int $height): array
    {
        $titleSize = max(18, (int)round($width * 0.055));
        $nameSize = max(20, (int)round($width * 0.065));
        $metaSize = max(12, (int)round($width * 0.028));
        $center = intdiv($width, 2);

        return [
            ['type' => 'txt', 'x' => $center, 'y' => (int)round($height * 0.40), 'content' => '{cetitle}', 'size' => $titleSize, 'align' => 'center'],
            ['type' => 'txt', 'x' => $center, 'y' => (int)round($height * 0.54), 'content' => '{username}', 'size' => $nameSize, 'align' => 'center'],
            ['type' => 'txt', 'x' => $center, 'y' => (int)round($height * 0.68), 'content' => '证书编号：{certsn}', 'size' => $metaSize, 'align' => 'center'],
            ['type' => 'txt', 'x' => $center, 'y' => (int)round($height * 0.76), 'content' => '发证日期：{ceqtime}', 'size' => $metaSize, 'align' => 'center'],
        ];
    }

    /**
     * 生成（或复用缓存）证书图片，返回绝对路径。
     */
    public static function buildCertificate(CertMember $member): string
    {
        $cert = Cert::find($member->cemceid);
        if (!$cert->ceid) {
            error(['error' => '证书不存在', 'code' => 404]);
        }

        $template = self::resolvePath((string)$cert->cetpl);
        if ($template === null || !is_file($template)) {
            error(['error' => '证书模板缺失', 'code' => 500]);
        }
        $info = @getimagesize($template);
        if ($info === false) {
            error(['error' => '证书模板无法读取', 'code' => 500]);
        }

        $raw = (string)$cert->cetags;
        $directives = self::directives($raw);
        if ($directives === []) {
            $directives = self::defaultDirectives((int)$info[0], (int)$info[1]);
        }

        $variables = self::variables($member, $cert);
        foreach ($directives as &$directive) {
            if (isset($directive['content'])) {
                $directive['content'] = strtr($directive['content'], $variables);
                continue;
            }
            if (isset($directive['text'])) {
                $directive['text'] = strtr($directive['text'], $variables);
                continue;
            }
            if (isset($directive['src'])) {
                $directive['src'] = strtr($directive['src'], $variables);
                $resolved = self::resolvePath($directive['src']);
                if ($resolved === null) {
                    self::log('忽略越界或不存在的图片：' . $directive['src']);
                    $directive['type'] = 'skip';
                    continue;
                }
                $directive['src'] = $resolved;
            }
        }
        unset($directive);
        $directives = array_values(array_filter(
            $directives,
            static fn(array $item): bool => ($item['type'] ?? '') !== 'skip'
        ));

        $fingerprint = sha1(implode('|', [
            (string)@filemtime($template),
            (string)@filesize($template),
            $raw,
            $variables['{username}'],
            $variables['{certsn}'],
            $variables['{ceqtime}'],
            $variables['{cemexpirytime}'],
        ]));

        $bucket = str_pad((string)(intdiv((int)$member->cemid, 100) + 1), 8, '0', STR_PAD_LEFT);
        $dir = rtrim(PEPATH, '/\\') . '/' . self::IMAGE_DIR . '/' . $bucket;
        $target = $dir . '/' . (int)$member->cemid . '-' . substr($fingerprint, 0, 10) . '.png';

        if (!is_file($target)) {
            CertMaker::make()->compose($template, $directives, $target);
            self::cleanup($dir, (int)$member->cemid, $target);
        }

        return $target;
    }

    /**
     * 下载文件名：证书标题-姓名.png
     */
    public static function downloadName(CertMember $member): string
    {
        $cert = Cert::find($member->cemceid);
        $name = trim((string)$cert->cetitle);
        $variables = self::variables($member, $cert);
        $person = trim((string)$variables['{username}']);
        $file = trim($name . ($person !== '' ? '-' . $person : ''));
        if ($file === '') {
            $file = '证书-' . (string)$member->cemsn;
        }
        return $file . '.png';
    }

    /**
     * @return array<string, string>
     */
    private static function variables(CertMember $member, Cert $cert): array
    {
        $person = Member::findByPassport((string)$member->cempassport);
        $passport = (string)$person->mpassport;
        $masked = $passport === '' ? '' : (substr($passport, 0, 4) . str_repeat('*', max(0, strlen($passport) - 8)) . substr($passport, -4));

        $values = [
            'username' => (string)$person->mname,
            'passport' => $passport,
            'passportMasked' => $masked,
            'certsn' => (string)$member->cemsn,
            'ceqtime' => (int)$member->cemtime > 0 ? date('Y-m-d', (int)$member->cemtime) : '',
            'cemexpirytime' => (int)$member->cemexpirytime > 0 ? date('Y-m-d', (int)$member->cemexpirytime) : '',
            'cetitle' => (string)$cert->cetitle,
        ];

        $map = [];
        foreach (self::TEXT_VARIABLES as $placeholder => $key) {
            $map[$placeholder] = $values[$key] ?? '';
        }
        $map['{cetitle}'] = $values['cetitle'];

        return $map;
    }

    /**
     * 站内相对路径解析，只允许 storage/attach/public 与 resources。
     */
    private static function resolvePath(string $path): ?string
    {
        $path = trim(str_replace('\\', '/', $path));
        if ($path === '' || str_contains($path, '..') || preg_match('#^[A-Za-z]:/#', $path) === 1) {
            return null;
        }

        $root = rtrim(str_replace('\\', '/', (string)realpath(PEPATH)), '/');
        $abs = str_starts_with($path, '/') ? $path : $root . '/' . ltrim($path, '/');
        $real = realpath($abs);
        if ($real === false) {
            return null;
        }
        $real = str_replace('\\', '/', $real);

        foreach (['/storage/attach/public/', '/resources/'] as $prefix) {
            $base = rtrim(str_replace('\\', '/', (string)realpath($root . $prefix)), '/');
            if ($base !== '' && str_starts_with($real, $base . '/')) {
                return $real;
            }
        }

        return null;
    }

    /**
     * 同一成员只保留最新一张图。
     */
    private static function cleanup(string $dir, int $id, string $keep): void
    {
        foreach (glob($dir . '/' . $id . '-*.png') ?: [] as $file) {
            if (str_replace('\\', '/', $file) !== str_replace('\\', '/', $keep)) {
                @unlink($file);
            }
        }
    }

    private static function log(string $message): void
    {
        @file_put_contents(
            rtrim(PEPATH, '/\\') . '/storage/logs/cert.log',
            date('Y-m-d H:i:s') . ' - ' . $message . "\n",
            FILE_APPEND
        );
    }
}
