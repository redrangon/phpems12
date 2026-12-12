-- 课后练习讨论插件：留言表
-- 执行：php cli/migrate.php migrate --scope=plugin:discuss

CREATE TABLE IF NOT EXISTS `{{prefix}}discuss_post` (
  `discussid`          int UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '留言主键',
  `discussbasicid`     int UNSIGNED NOT NULL DEFAULT 0 COMMENT '考场ID',
  `discussquestionid`  int UNSIGNED NOT NULL DEFAULT 0 COMMENT '题目ID',
  `discusspointid`     int UNSIGNED NOT NULL DEFAULT 0 COMMENT '知识点ID',
  `discussuserid`      int UNSIGNED NOT NULL DEFAULT 0 COMMENT '留言用户ID',
  `discussparentid`    int UNSIGNED NOT NULL DEFAULT 0 COMMENT '父留言ID，0为一级留言',
  `discusscontent`     text NULL COMMENT '留言正文',
  `discussstatus`      tinyint UNSIGNED NOT NULL DEFAULT 0 COMMENT '0待审核 1已通过 2已拒绝 3已删除',
  `discussaudituserid` int UNSIGNED NOT NULL DEFAULT 0 COMMENT '审核人ID',
  `discussaudittime`   int UNSIGNED NOT NULL DEFAULT 0 COMMENT '审核时间',
  `discussauditnote`   varchar(200) NOT NULL DEFAULT '' COMMENT '审核备注/拒绝原因',
  `discussip`          varchar(64) NOT NULL DEFAULT '' COMMENT '留言IP，用于审核追溯',
  `discussua`          varchar(255) NOT NULL DEFAULT '' COMMENT 'User-Agent，用于审核追溯',
  `discusscreatetime`  int UNSIGNED NOT NULL DEFAULT 0 COMMENT '创建时间',
  `discussupdatetime`  int UNSIGNED NOT NULL DEFAULT 0 COMMENT '更新时间',
  `discussdeletetime`  int UNSIGNED NOT NULL DEFAULT 0 COMMENT '作者删除时间',
  PRIMARY KEY (`discussid`),
  KEY `idx_question_status_time` (`discussbasicid`, `discussquestionid`, `discussstatus`, `discussparentid`, `discusscreatetime`),
  KEY `idx_user_time` (`discussuserid`, `discusscreatetime`)
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_unicode_520_ci COMMENT = '课后练习讨论留言';
