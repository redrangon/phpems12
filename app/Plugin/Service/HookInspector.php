<?php

namespace PHPEMS\App\Plugin\Service;

use PHPEMS\Lib\Cache\Cache;
use RecursiveDirectoryIterator;
use RecursiveIteratorIterator;
use SplFileInfo;
use Throwable;

/**
 * Hook 清单巡检器。
 *
 * 扫描 app/ 和 lib/ 中的 PHP 源码，只识别 Hook::doAction() / Hook::applyFilters()
 * 的第一个字符串参数，不执行任何业务代码。用于发现：
 * - 代码中调用了、但 HookCatalog 没有登记；
 * - HookCatalog 登记了、但代码中找不到调用；
 * - 同一个 tag 被登记成 Action，代码却按 Filter 调用（或相反）。
 */
final class HookInspector
{
    private const CACHE_KEY = 'plugin.hook.scan.v1';
    private const CACHE_TTL = Cache::DEFAULT_TTL;

    private static ?array $cache = null;

    public static function reset(): void
    {
        self::$cache = null;
    }

    /**
     * 清除当前请求内存缓存和持久化扫描缓存。
     */
    public static function clearCache(): void
    {
        self::reset();
        Cache::forget(self::CACHE_KEY);
    }

    /**
     * @return array<string, mixed>
     */
    public static function check(): array
    {
        if (self::$cache !== null) {
            return self::$cache;
        }

        $catalog = HookCatalog::map();
        $calls = self::scan();
        $actual = [];
        $undocumented = [];

        foreach ($calls as $call) {
            $tag = $call['tag'];
            $type = $call['type'];
            $actual[$tag][$type] = true;

            if (!isset($catalog[$tag])) {
                $undocumented[$tag . ':' . $type . ':' . $call['file'] . ':' . $call['line']] = [
                    'tag' => $tag,
                    'type' => $type,
                    'summary' => '代码中有调用，但 HookCatalog 未登记',
                    'params' => [],
                    'returns' => '',
                    'source' => $call['file'] . ':' . $call['line'],
                    'example' => '',
                    'undocumented' => true,
                ];
                continue;
            }

            if (($catalog[$tag]['type'] ?? '') !== $type) {
                $call['expected'] = $catalog[$tag]['type'] ?? '';
                $call['actual'] = $type;
                $call['mismatch'] = true;
                $undocumented[$tag . ':mismatch:' . $call['file'] . ':' . $call['line']] = $call;
            }
        }

        $stale = [];
        foreach ($catalog as $tag => $entry) {
            if (!isset($actual[$tag])) {
                $stale[] = $entry;
            }
        }

        $mismatch = array_values(array_filter(
            $undocumented,
            static fn(array $row): bool => !empty($row['mismatch'])
        ));
        $undocumented = array_values(array_filter(
            $undocumented,
            static fn(array $row): bool => empty($row['mismatch'])
        ));

        $result = [
            'catalog' => array_values($catalog),
            'calls' => $calls,
            'undocumented' => $undocumented,
            'stale' => $stale,
            'mismatch' => $mismatch,
            'healthy' => $undocumented === [] && $stale === [] && $mismatch === [],
            'scannedAt' => date('Y-m-d H:i:s'),
        ];

        self::$cache = $result;
        return $result;
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    public static function scan(): array
    {
        $fingerprint = self::sourceFingerprint();
        $cached = Cache::get(self::CACHE_KEY);
        if (
            is_array($cached)
            && is_string($cached['fingerprint'] ?? null)
            && $cached['fingerprint'] === $fingerprint
            && is_array($cached['calls'] ?? null)
        ) {
            return $cached['calls'];
        }

        $calls = self::scanUncached();
        Cache::put(
            self::CACHE_KEY,
            ['fingerprint' => $fingerprint, 'calls' => $calls],
            self::CACHE_TTL,
            'plugin'
        );

        return $calls;
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private static function scanUncached(): array
    {
        $root = defined('PEPATH') ? PEPATH : dirname(__DIR__, 4);
        $dirs = [$root . '/app', $root . '/lib'];
        $found = [];

        foreach ($dirs as $dir) {
            if (!is_dir($dir)) {
                continue;
            }
            try {
                $iterator = new RecursiveIteratorIterator(
                    new RecursiveDirectoryIterator($dir, RecursiveDirectoryIterator::SKIP_DOTS)
                );
                foreach ($iterator as $file) {
                    if (!$file instanceof SplFileInfo || !$file->isFile() || $file->getExtension() !== 'php') {
                        continue;
                    }
                    $path = $file->getPathname();
                    if (str_contains(str_replace('\\', '/', $path), '/vendor/')) {
                        continue;
                    }
                    foreach (self::scanFile($path, $root) as $call) {
                        $key = $call['tag'] . ':' . $call['type'] . ':' . $call['file'] . ':' . $call['line'];
                        $found[$key] = $call;
                    }
                }
            } catch (Throwable) {
                // 单个目录不可读时跳过，不影响其它目录巡检。
            }
        }

        usort($found, static function (array $a, array $b): int {
            return [$a['file'], $a['line']] <=> [$b['file'], $b['line']];
        });

        return array_values($found);
    }

    /**
     * 轻量源码指纹：只取路径、mtime、size，不做 token 解析。
     */
    private static function sourceFingerprint(): string
    {
        $root = defined('PEPATH') ? PEPATH : dirname(__DIR__, 4);
        $rootNormalized = rtrim(str_replace('\\', '/', $root), '/');
        $parts = [];

        foreach ([$root . '/app', $root . '/lib'] as $dir) {
            if (!is_dir($dir)) {
                continue;
            }
            try {
                $iterator = new RecursiveIteratorIterator(
                    new RecursiveDirectoryIterator($dir, RecursiveDirectoryIterator::SKIP_DOTS)
                );
                foreach ($iterator as $file) {
                    if (!$file instanceof SplFileInfo || !$file->isFile() || $file->getExtension() !== 'php') {
                        continue;
                    }
                    $path = $file->getPathname();
                    $relative = str_replace('\\', '/', $path);
                    if (str_contains($relative, '/vendor/')) {
                        continue;
                    }
                    if (str_starts_with($relative, $rootNormalized . '/')) {
                        $relative = substr($relative, strlen($rootNormalized) + 1);
                    }
                    $mtime = @filemtime($path);
                    $size = @filesize($path);
                    $parts[] = $relative . ':' . ($mtime === false ? 0 : $mtime) . ':' . ($size === false ? 0 : $size);
                }
            } catch (Throwable) {
                // 单个目录不可读时跳过，指纹仍可基于其它目录生成。
            }
        }

        sort($parts);
        return sha1(implode("\n", $parts));
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private static function scanFile(string $path, string $root): array
    {
        $code = @file_get_contents($path);
        if ($code === false || $code === '') {
            return [];
        }

        try {
            $tokens = token_get_all($code);
        } catch (Throwable) {
            return [];
        }

        $calls = [];
        $count = count($tokens);
        for ($i = 0; $i < $count; $i++) {
            if (!self::isHookName($tokens[$i])) {
                continue;
            }

            $j = self::nextMeaningful($tokens, $i + 1);
            if ($j === null || !is_array($tokens[$j]) || $tokens[$j][0] !== T_DOUBLE_COLON) {
                continue;
            }

            $k = self::nextMeaningful($tokens, $j + 1);
            if ($k === null || !is_array($tokens[$k]) || $tokens[$k][0] !== T_STRING) {
                continue;
            }
            $method = strtolower((string)$tokens[$k][1]);
            $type = match ($method) {
                'doaction' => 'action',
                'applyfilters' => 'filter',
                default => '',
            };
            if ($type === '') {
                continue;
            }

            $l = self::nextMeaningful($tokens, $k + 1);
            if ($l === null || $tokens[$l] !== '(') {
                continue;
            }
            $m = self::nextMeaningful($tokens, $l + 1);
            if ($m === null || !is_array($tokens[$m]) || $tokens[$m][0] !== T_CONSTANT_ENCAPSED_STRING) {
                continue;
            }

            $tag = self::unquote((string)$tokens[$m][1]);
            if ($tag === '') {
                continue;
            }

            $relative = str_replace('\\', '/', $path);
            $rootNormalized = rtrim(str_replace('\\', '/', $root), '/');
            if (str_starts_with($relative, $rootNormalized . '/')) {
                $relative = substr($relative, strlen($rootNormalized) + 1);
            }

            $calls[] = [
                'tag' => $tag,
                'type' => $type,
                'file' => $relative,
                'line' => (int)($tokens[$m][2] ?? 0),
            ];
        }

        return $calls;
    }

    private static function isHookName(mixed $token): bool
    {
        if (!is_array($token)) {
            return false;
        }
        if (!in_array($token[0], [T_STRING, T_NAME_QUALIFIED, T_NAME_FULLY_QUALIFIED], true)) {
            return false;
        }
        $name = strtolower(ltrim((string)$token[1], '\\'));
        return $name === 'hook' || str_ends_with($name, '\\hook');
    }

    private static function nextMeaningful(array $tokens, int $start): ?int
    {
        $count = count($tokens);
        for ($i = $start; $i < $count; $i++) {
            $token = $tokens[$i];
            if (is_array($token) && in_array($token[0], [T_WHITESPACE, T_COMMENT, T_DOC_COMMENT], true)) {
                continue;
            }
            return $i;
        }
        return null;
    }

    private static function unquote(string $literal): string
    {
        if (strlen($literal) < 2) {
            return '';
        }
        $quote = $literal[0];
        $body = substr($literal, 1, -1);
        if ($quote === "'") {
            return str_replace(["\\\\", "\\'"], ["\\", "'"], $body);
        }
        return stripcslashes($body);
    }
}
