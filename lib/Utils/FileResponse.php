<?php

namespace PHPEMS\Lib\Utils;

/**
 * 文件下载响应器
 *
 * 统一处理 200/206/416、Range 解析、安全响应头与分块流式输出。
 * 调用方只需完成鉴权与路径校验，然后交给本类输出并终止请求。
 */
class FileResponse
{
    /**
     * @param string      $realPath 已校验的真实文件路径
     * @param string      $mime     已经过策略过滤的输出 MIME
     * @param string      $filename 展示用文件名（可含中文）
     * @param string      $ext      兜底扩展名
     * @param string|null $range    原始 Range 头，null/空表示整文件
     * @param string|null $disposition 强制 inline / attachment；null 按 MIME 自动判断
     */
    public static function send(
        string $realPath,
        string $mime,
        string $filename,
        string $ext = '',
        ?string $range = null,
        ?string $disposition = null
    ): void {
        $size = (int)filesize($realPath);
        $span = self::parseRange((string)$range, $size);
        if ($span === null) {
            header('Content-Range: bytes */' . $size);
            http_response_code(416);
            exit;
        }
        [$start, $end, $partial] = $span;
        $length = $end - $start + 1;

        // 清理可能已开启的输出缓冲，避免污染二进制内容
        while (ob_get_level() > 0) {
            ob_end_clean();
        }

        http_response_code($partial ? 206 : 200);
        header('Content-Type: ' . $mime);
        header('Content-Length: ' . $length);
        // 仅图片与 PDF 允许内联预览，其余（Office 文档等）强制作为附件下载
        $disposition = in_array($disposition, ['inline', 'attachment'], true)
            ? $disposition
            : (in_array($mime, AttachPolicy::inlineMimes(), true) ? 'inline' : 'attachment');
        header('Content-Disposition: ' . $disposition . '; ' . self::dispositionFilename($filename, $ext));
        header('Accept-Ranges: bytes');
        if ($partial) {
            header('Content-Range: bytes ' . $start . '-' . $end . '/' . $size);
        }
        header('X-Content-Type-Options: nosniff');
        header('Cache-Control: private, no-store, max-age=0');
        header('Pragma: no-cache');

        $fp = fopen($realPath, 'rb');
        if ($fp === false) {
            http_response_code(500);
            exit;
        }
        fseek($fp, $start);
        $chunkSize = AttachPolicy::chunkSize();
        $remaining = $length;
        while ($remaining > 0 && !feof($fp)) {
            $read = fread($fp, (int)min($chunkSize, $remaining));
            if ($read === false || $read === '') {
                break;
            }
            echo $read;
            $remaining -= strlen($read);
            flush();
        }
        fclose($fp);
        exit;
    }

    /**
     * 解析单段 Range
     *
     * @return array{0:int,1:int,2:bool}|null [start, end, partial]，非法返回 null（对外 416）
     */
    private static function parseRange(string $range, int $size): ?array
    {
        $range = trim($range);
        if ($range === '' || $size <= 0) {
            if ($size <= 0) {
                return null;
            }
            return [0, $size - 1, false];
        }
        if (!preg_match('/^bytes=(\d*)-(\d*)$/', $range, $m)) {
            return null;
        }
        if ($m[1] === '' && $m[2] === '') {
            return null;
        }

        $start = 0;
        $end = $size - 1;
        if ($m[1] === '') {
            $suffix = (int)$m[2];
            if ($suffix <= 0) {
                return null;
            }
            $start = max(0, $size - $suffix);
        } else {
            $start = (int)$m[1];
            if ($m[2] !== '') {
                $end = min((int)$m[2], $size - 1);
            }
        }
        if ($start > $end || $start >= $size) {
            return null;
        }
        return [$start, $end, true];
    }

    /**
     * 兼容中文名的 Content-Disposition 片段（ASCII 回退 + filename*）
     */
    public static function dispositionFilename(string $name, string $ext = ''): string
    {
        $name = trim($name) !== '' ? $name : ('attach.' . ($ext !== '' ? $ext : 'bin'));
        $name = str_replace(['/', '\\', '"', "\r", "\n"], '_', $name);
        $ascii = preg_replace('/[^\x20-\x7e]/', '_', $name);
        return 'filename="' . $ascii . '"; filename*=UTF-8\'\'' . rawurlencode($name);
    }
}
