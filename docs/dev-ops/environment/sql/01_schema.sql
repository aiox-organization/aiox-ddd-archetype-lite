-- 应用表结构（MySQL）。app 模块不再自带建表脚本，以本文件为准。
-- 由 MySQL 镜像在首次初始化时于 MYSQL_DATABASE（.env 中的 APP_DB_NAME）库中执行。
-- 避免 mysql 客户端按默认的 latin1 解析中文表注释和字段注释。
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS employee (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    employee_number VARCHAR(16)  NOT NULL DEFAULT '' COMMENT '雇员编号',
    employee_name   VARCHAR(32)  NOT NULL DEFAULT '' COMMENT '雇员姓名',
    employee_level  VARCHAR(8)   NOT NULL DEFAULT '' COMMENT '雇员级别',
    employee_title  VARCHAR(16)  NOT NULL DEFAULT '' COMMENT '雇员岗位',
    create_time     DATETIME     NOT NULL COMMENT '创建时间',
    update_time     DATETIME     NOT NULL COMMENT '更新时间',
    PRIMARY KEY (id),
    UNIQUE KEY uq_employee_number (employee_number)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT '雇员';

CREATE TABLE IF NOT EXISTS employee_salary (
    id                  INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    employee_number     VARCHAR(16)   NOT NULL DEFAULT '' COMMENT '雇员编号',
    salary_total_amount DECIMAL(8, 2) NOT NULL COMMENT '薪资总额',
    salary_merit_amount DECIMAL(8, 2) NOT NULL COMMENT '绩效工资',
    salary_base_amount  DECIMAL(8, 2) NOT NULL COMMENT '基本工资',
    create_time         DATETIME      NOT NULL COMMENT '创建时间',
    update_time         DATETIME      NULL COMMENT '更新时间',
    PRIMARY KEY (id),
    KEY idx_salary_employee_number (employee_number)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT '雇员薪资';

CREATE TABLE IF NOT EXISTS employee_salary_adjust (
    id                  INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    employee_number     VARCHAR(16)   NOT NULL DEFAULT '' COMMENT '雇员编号',
    adjust_order_id     VARCHAR(32)   NOT NULL DEFAULT '' COMMENT '调薪单号',
    adjust_total_amount DECIMAL(8, 2) NOT NULL COMMENT '调薪总额',
    adjust_base_amount  DECIMAL(8, 2) NOT NULL COMMENT '基础调薪',
    adjust_merit_amount DECIMAL(8, 2) NOT NULL COMMENT '绩效调薪',
    create_time         DATETIME      NOT NULL COMMENT '创建时间',
    update_time         DATETIME      NOT NULL COMMENT '更新时间',
    PRIMARY KEY (id),
    UNIQUE KEY uq_adjust_order_id (adjust_order_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT '雇员调薪单';
