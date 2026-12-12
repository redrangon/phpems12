<?php

namespace PHPEMS\App\Cert\Service;

use Exception;
use PHPEMS\Lib\Config\Site\Site;
use PHPEMS\Lib\Utils\QrcodeProvider;

/**
 * 证书图片合成。
 *
 * 只负责“把版面指令画到模板上”，不做鉴权、不决定缓存路径。
 * 指令由 CertService::directives()/defaultDirectives() 提供。
 */
class CertMaker
{
    private function __construct(private readonly string $fontRootPath)
    {
    }

    public static function make(): self
    {
        $config = new Site();
        return new self((string)$config->fontRootPath);
    }

    /**
     * 合成并写入目标文件；先写临时文件再改名，避免半张图。
     *
     * @param array<int, array<string, mixed>> $directives
     */
    public function compose(string $backgroundPath, array $directives, string $targetPath): void
    {
        $canvas = $this->createCanvas($backgroundPath);
        $width = imagesx($canvas);
        $height = imagesy($canvas);

        foreach ($directives as $directive) {
            $x = (int)($directive['x'] ?? 0);
            $y = (int)($directive['y'] ?? 0);
            switch (strtolower((string)($directive['type'] ?? 'txt'))) {
                case 'txt':
                    $this->drawText($canvas, $directive, $x, $y, $width, $height);
                    break;
                case 'img':
                    $this->drawImage($canvas, $directive, $x, $y);
                    break;
                case 'qrcode':
                    $this->drawQrCode($canvas, $directive, $x, $y);
                    break;
            }
        }

        $dir = dirname($targetPath);
        if (!is_dir($dir) && !mkdir($dir, 0777, true) && !is_dir($dir)) {
            throw new Exception('无法创建证书缓存目录：' . $dir);
        }

        $tmp = $targetPath . '.tmp';
        if (!imagepng($canvas, $tmp, 9)) {
            throw new Exception('证书图片保存失败：' . $tmp);
        }
        imagedestroy($canvas);

        if (!@rename($tmp, $targetPath)) {
            @unlink($tmp);
            throw new Exception('证书图片写入失败：' . $targetPath);
        }
    }

    private function createCanvas(string $path)
    {
        if (!is_file($path)) {
            throw new Exception('证书模板不存在：' . $path);
        }
        if (!function_exists('imagecreatefromstring')) {
            throw new Exception('GD 库未安装或未启用');
        }

        $ext = strtolower(pathinfo($path, PATHINFO_EXTENSION));
        $resource = match ($ext) {
            'jpg', 'jpeg' => imagecreatefromjpeg($path),
            'png' => imagecreatefrompng($path),
            'gif' => imagecreatefromgif($path),
            default => false,
        };
        if (!$resource) {
            throw new Exception('无法读取证书模板：' . $path);
        }
        return $resource;
    }

    /**
     * @param array<string, mixed> $directive
     */
    private function drawText($canvas, array $directive, int $x, int $y, int $width, int $height): void
    {
        $content = (string)($directive['content'] ?? '');
        if ($content === '') {
            return;
        }

        $size = max(8, (int)($directive['size'] ?? 25));
        $font = $this->fontFile((string)($directive['font'] ?? 'simfang.ttf'));

        $box = imagettfbbox($size, 0, $font, $content);
        $textWidth = (int)abs($box[2] - $box[0]);

        $align = strtolower((string)($directive['align'] ?? 'left'));
        if ($align === 'center') {
            $x -= intdiv($textWidth, 2);
        } elseif ($align === 'right') {
            $x -= $textWidth;
        }

        $x = max(0, min($x, max(0, $width - $textWidth)));
        $y = max(0, min($y, max(0, $height - $size)));

        $color = $this->allocateColor($canvas, (string)($directive['color'] ?? ''));
        // imagettftext 的 y 是基线，这里统一把 y 当作文字顶部。
        imagettftext($canvas, $size, 0, $x, $y + $size, $color, $font, $content);
    }

    /**
     * @param array<string, mixed> $directive
     */
    private function drawImage($canvas, array $directive, int $x, int $y): void
    {
        $path = (string)($directive['src'] ?? '');
        if ($path === '' || !is_file($path)) {
            return;
        }

        $resource = $this->createCanvas($path);
        $srcWidth = imagesx($resource);
        $srcHeight = imagesy($resource);

        $targetWidth = (int)($directive['width'] ?? $srcWidth);
        $targetHeight = (int)($directive['height'] ?? $srcHeight);
        if ($targetWidth <= 0) {
            $targetWidth = $srcWidth;
        }
        if ($targetHeight <= 0) {
            $targetHeight = (int)round($srcHeight * $targetWidth / max(1, $srcWidth));
        }

        imagecopyresampled($canvas, $resource, $x, $y, 0, 0, $targetWidth, $targetHeight, $srcWidth, $srcHeight);
        imagedestroy($resource);
    }

    /**
     * @param array<string, mixed> $directive
     */
    private function drawQrCode($canvas, array $directive, int $x, int $y): void
    {
        $text = (string)($directive['text'] ?? '');
        if ($text === '') {
            return;
        }

        $resource = imagecreatefromstring(QrcodeProvider::outSimpleQrcodeString($text));
        if (!$resource) {
            return;
        }

        $srcWidth = imagesx($resource);
        $srcHeight = imagesy($resource);
        $targetWidth = (int)($directive['width'] ?? $srcWidth);
        $targetHeight = (int)($directive['height'] ?? $srcHeight);
        if ($targetWidth <= 0) {
            $targetWidth = $srcWidth;
        }
        if ($targetHeight <= 0) {
            $targetHeight = (int)round($srcHeight * $targetWidth / max(1, $srcWidth));
        }

        imagecopyresampled($canvas, $resource, $x, $y, 0, 0, $targetWidth, $targetHeight, $srcWidth, $srcHeight);
        imagedestroy($resource);
    }

    private function fontFile(string $name): string
    {
        $name = basename(str_replace('\\', '/', $name));
        $path = rtrim($this->fontRootPath, '/\\') . DIRECTORY_SEPARATOR . $name;
        if (!is_file($path)) {
            $path = rtrim($this->fontRootPath, '/\\') . DIRECTORY_SEPARATOR . 'simfang.ttf';
        }
        if (!is_file($path)) {
            throw new Exception('证书字体文件缺失');
        }
        return $path;
    }

    private function allocateColor($canvas, string $color): int
    {
        $color = trim($color);
        if (preg_match('/^#?([0-9a-f]{6})$/i', $color, $m) === 1) {
            $hex = $m[1];
            return imagecolorallocate(
                $canvas,
                hexdec(substr($hex, 0, 2)),
                hexdec(substr($hex, 2, 2)),
                hexdec(substr($hex, 4, 2))
            );
        }

        return imagecolorallocate($canvas, 0, 0, 0);
    }
}
