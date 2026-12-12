-- 课后练习讨论插件：审核记录表
-- 执行：php cli/migrate.php migrate --scope=plugin:discuss

CREATE TABLE IF NOT EXISTS `{{prefix}}discuss_audit` (
  `auditid`      int UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '审核记录主键',
  `auditpostid`  int UNSIGNED NOT NULL DEFAULT 0 COMMENT '留言ID',
  `auditadminid` int UNSIGNED NOT NULL DEFAULT 0 COMMENT '审核人ID',
  `auditaction`  tinyint UNSIGNED NOT NULL DEFAULT 0 COMMENT '1通过 2拒绝 3删除 4撤销',
  `auditnote`    varchar(200) NOT NULL DEFAULT '' COMMENT '审核备注',
  `audittime`    int UNSIGNED NOT NULL DEFAULT 0 COMMENT '审核时间',
  PRIMARY KEY (`auditid`),
  KEY `idx_post_time` (`auditpostid`, `audittime`),
  KEY `idx_admin_time` (`auditadminid`, `audittime`)
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_unicode_520_ci COMMENT = '课后练习讨论审核记录';
