<?php

namespace PHPEMS\Lib\Config\Site;

use PHPEMS\Lib\Config\Config;

class Attach extends Config
{
    public array $config = [
        'default' => [
            'privateSavePath' => PEPATH . '/storage/attach/private',
            'publicSavePath' => PEPATH . '/storage/attach/public',
            'convertSavePath' => PEPATH . '/storage/attach/convert',

            // 各级别上传策略（唯一数据源，FileProvider 与下载输出都以此为准）
            'scopes' => [
                'public' => [
                    'maxSize' => 524288000, // 500MB
                    'mimes' => [
                        'image/jpeg',
                        'image/png',
                        'image/gif',
                        'application/pdf',
                        'text/plain',
                        'application/zip',
                        'application/vnd.rar',
                        'application/json',
                        'video/mp4',
                        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
                    ],
                ],
                'private' => [
                    'maxSize' => 10485760, // 10MB
                    'mimes' => [
                        'image/jpeg',
                        'image/png',
                        'application/pdf',
                        // 不含 application/msword：.doc 可携带 VBA 宏，禁止进入私有附件
                        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
                    ],
                ],
            ],

            // MIME => 落盘扩展名（防 .jpg.php 类扩展名欺骗）
            'extensions' => [
                'image/jpeg' => 'jpg',
                'image/png' => 'png',
                'image/gif' => 'gif',
                'application/pdf' => 'pdf',
                'application/json' => 'json',
                'text/plain' => 'txt',
                'application/zip' => 'zip',
                'application/vnd.rar' => 'rar',
                'video/mp4' => 'mp4',
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' => 'xlsx',
                'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => 'docx',
            ],

            // 扩展名别名
            'aliases' => ['jpeg' => 'jpg'],

            // 可内联输出（直接给原 MIME）的类型，其余统一 octet-stream
            // 只保留浏览器能安全内联的图片与 PDF；Office 文档一律走 octet-stream（附件下载）
            'inlineMimes' => [
                'image/jpeg',
                'image/png',
                'image/gif',
                'application/pdf',
            ],

            // 下载流式输出分块大小（字节）
            'chunkSize' => 8192,
        ]
    ];
}
