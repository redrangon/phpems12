<?php

namespace PHPEMS\Lib\Migration;

/**
 * 迁移执行异常。
 *
 * 用于把「文件不合规」「校验和漂移」「执行失败」等情况包装成同一种可读错误，
 * CLI 捕获后统一输出，不向用户抛堆栈。
 */
final class MigrationException extends \RuntimeException
{
}
