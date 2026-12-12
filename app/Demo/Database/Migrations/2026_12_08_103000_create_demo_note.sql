-- Demo 插件示例迁移：演示表创建
-- 保留在库中供测试：执行 php cli/migrate.php migrate --scope=plugin:demo

CREATE TABLE IF NOT EXISTS `{{prefix}}demo_note` (
  `noteid`         int UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '自增主键',
  `notetitle`      varchar(120) NOT NULL DEFAULT ''       COMMENT '标题',
  `notecontent`    text NULL                              COMMENT '内容',
  `notestatus`     tinyint UNSIGNED NOT NULL DEFAULT 1    COMMENT '状态：1正常 0停用',
  `notecreatetime` int UNSIGNED NOT NULL DEFAULT 0        COMMENT '创建时间',
  `noteupdatetime` int UNSIGNED NOT NULL DEFAULT 0        COMMENT '更新时间',
  PRIMARY KEY (`noteid`),
  KEY `idx_notecreatetime` (`notecreatetime`)
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_unicode_520_ci COMMENT = 'Demo 插件示例便签';
