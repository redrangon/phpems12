<?php
// 仅允许命令行执行
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}
$domain = "localhost"; // 实际应从请求头或配置中获取
$secret = "your_wasm_secret_key_2024";

// 生成 HMAC-SHA256 授权码，与 WASM 内部逻辑完全一致
$license = hash_hmac('sha256', strtolower(trim($domain)), $secret);
echo $license;