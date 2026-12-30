# 数据库设计说明

- 数据库：MySQL 8（本轮实测 8.0.46）
- 字符集/排序规则：`utf8mb4` / `utf8mb4_0900_ai_ci`
- 存储引擎：InnoDB（支持事务、行级锁、外键）
- 脚本：`db/schema.sql`（结构）、`db/seed-demo.sql`（演示数据）
- 测试库：JUnit 使用 H2 2.2.224 的 MySQL 兼容模式执行同构脚本 `src/test/resources/schema-h2.sql`、`seed-h2.sql`

> 说明：数据库版本要求为 MySQL 8，本轮实测小版本为 8.0.46。原生 MySQL 脚本执行 `schema.sql` 与 `seed-demo.sql` 并运行集成测试；Service 与 DAO 另由 H2 MySQL 兼容模式快速回归。

## 1. 设计目标

1. 覆盖九大模块：工作台、用户/角色/权限、纳税人、申报类型、表单模板、申报、审核、统计、综合查询与审计。
2. 申报数据可追溯：纳税人名称、申报类型名称、模板版本在申报单上留快照。
3. 状态流转可审计：每次审核写入独立审核记录，关键操作写入操作日志。
4. 不做无法追溯的硬删除：业务表使用 `deleted` 软删除或状态字段；审核记录、日志不随业务删除。
5. 金额使用 `DECIMAL(18,2)`，禁止浮点。
6. 查询可命中索引：列表页的纳税人、状态、期间、创建人、提交时间均有索引支撑。

## 2. ER 图

```mermaid
erDiagram
    SYS_USER ||--o{ SYS_USER_ROLE : has
    SYS_ROLE ||--o{ SYS_USER_ROLE : assigned
    SYS_ROLE ||--o{ SYS_ROLE_PERMISSION : grants
    SYS_PERMISSION ||--o{ SYS_ROLE_PERMISSION : included
    SYS_PERMISSION ||--o{ SYS_PERMISSION : parent

    DECLARATION_TYPE ||--o{ FORM_TEMPLATE : defines
    FORM_TEMPLATE ||--o{ FORM_FIELD : contains
    SYS_USER ||--o{ FORM_TEMPLATE : creates

    TAXPAYER ||--o{ TAX_DECLARATION : files
    DECLARATION_TYPE ||--o{ TAX_DECLARATION : classifies
    FORM_TEMPLATE ||--o{ TAX_DECLARATION : snapshots
    SYS_USER ||--o{ TAX_DECLARATION : creates

    TAX_DECLARATION ||--o{ DECLARATION_REVIEW : reviewed
    SYS_USER ||--o{ DECLARATION_REVIEW : reviews
    SYS_USER ||--o{ SYS_OPERATION_LOG : operates

    SYS_USER {
        bigint id PK
        varchar username UK
        varchar password_hash
        varchar display_name
        varchar status
        int failed_login_count
        datetime locked_until
        datetime last_login_at
        tinyint deleted
    }
    SYS_ROLE {
        bigint id PK
        varchar role_code UK
        varchar role_name
        varchar status
    }
    SYS_PERMISSION {
        bigint id PK
        varchar permission_code UK
        varchar group_name
        bigint parent_id FK
        varchar url_pattern
    }
    TAXPAYER {
        bigint id PK
        varchar taxpayer_code UK
        varchar taxpayer_name
        varchar taxpayer_type
        varchar registration_status
        tinyint deleted
    }
    DECLARATION_TYPE {
        bigint id PK
        varchar type_code UK
        varchar type_name
        tinyint enabled
        int deadline_day
    }
    FORM_TEMPLATE {
        bigint id PK
        varchar template_code
        bigint declaration_type_id FK
        int version_no
        varchar status
        datetime published_at
    }
    FORM_FIELD {
        bigint id PK
        bigint template_id FK
        varchar field_code
        varchar field_type
        tinyint required
        decimal min_value
        decimal max_value
        json options_json
    }
    TAX_DECLARATION {
        bigint id PK
        varchar declaration_no UK
        bigint taxpayer_id FK
        varchar taxpayer_name_snapshot
        bigint declaration_type_id FK
        varchar declaration_type_snapshot
        bigint template_id FK
        int template_version_no
        date period_start
        date period_end
        varchar status
        decimal declared_amount
        json form_data_json
        bigint created_by FK
        int version
        tinyint deleted
    }
    DECLARATION_REVIEW {
        bigint id PK
        bigint declaration_id FK
        bigint reviewer_id FK
        varchar review_action
        varchar review_comment
        varchar from_status
        varchar to_status
        datetime reviewed_at
    }
    SYS_OPERATION_LOG {
        bigint id PK
        bigint operator_id FK
        varchar operator_name_snapshot
        varchar operation_type
        varchar target_type
        varchar target_id
        varchar result
        varchar trace_id
        datetime created_at
    }
    SYS_DICT {
        bigint id PK
        varchar dict_type
        varchar dict_key
        varchar dict_label
    }
```

### 2.1 外键约束清单（与 `db/schema.sql` 一致）

`db/schema.sql` 共定义 15 个外键约束；本节用于消除文档与建表脚本的歧义：

| 约束名 | 子表.字段 | 父表.字段 | 删除策略 |
| --- | --- | --- | --- |
| `fk_permission_parent` | `sys_permission.parent_id` | `sys_permission.id` | `SET NULL` |
| `fk_user_role_user` | `sys_user_role.user_id` | `sys_user.id` | `CASCADE` |
| `fk_user_role_role` | `sys_user_role.role_id` | `sys_role.id` | `CASCADE` |
| `fk_role_permission_role` | `sys_role_permission.role_id` | `sys_role.id` | `CASCADE` |
| `fk_role_permission_permission` | `sys_role_permission.permission_id` | `sys_permission.id` | `CASCADE` |
| `fk_template_type` | `form_template.declaration_type_id` | `declaration_type.id` | 默认（RESTRICT） |
| `fk_template_creator` | `form_template.created_by` | `sys_user.id` | `SET NULL` |
| `fk_field_template` | `form_field.template_id` | `form_template.id` | `CASCADE` |
| `fk_declaration_taxpayer` | `tax_declaration.taxpayer_id` | `taxpayer.id` | 默认（RESTRICT） |
| `fk_declaration_type` | `tax_declaration.declaration_type_id` | `declaration_type.id` | 默认（RESTRICT） |
| `fk_declaration_template` | `tax_declaration.template_id` | `form_template.id` | 默认（RESTRICT） |
| `fk_declaration_creator` | `tax_declaration.created_by` | `sys_user.id` | 默认（RESTRICT） |
| `fk_review_declaration` | `declaration_review.declaration_id` | `tax_declaration.id` | `CASCADE` |
| `fk_review_reviewer` | `declaration_review.reviewer_id` | `sys_user.id` | 默认（RESTRICT） |
| `fk_log_operator` | `sys_operation_log.operator_id` | `sys_user.id` | `SET NULL` |

> 核对结论：`tax_declaration` 表没有 `reviewer_id` 列，审核人外键位于 `declaration_review.reviewer_id`（约束名 `fk_review_reviewer`），`db/schema.sql` 与 `src/test/resources/schema-h2.sql` 均已实现。反馈中提到的“第 2.4 节”在当前文档中不存在；本节按实际 schema 逐项列出，避免后续误读。

## 3. 表清单

| 表名 | 用途 | 关键约束/索引 |
| --- | --- | --- |
| `sys_user` | 登录账号、BCrypt 摘要、状态、连续登录失败次数、短时锁定截止时间 | `username` 唯一；`(status, deleted)` |
| `sys_role` | 角色 ADMIN/CLERK/REVIEWER/ANALYST/VIEWER | `role_code` 唯一 |
| `sys_permission` | 权限点，含分组与 URL 前缀 | `permission_code` 唯一；自关联父级 |
| `sys_user_role` | 用户-角色 M:N | 复合主键；双向索引 |
| `sys_role_permission` | 角色-权限 M:N | 复合主键；双向索引 |
| `taxpayer` | 纳税人档案 | `taxpayer_code` 唯一；名称索引；类型+状态索引 |
| `declaration_type` | 申报类型/税种 | `type_code` 唯一 |
| `form_template` | 模板主表，同编码多版本 | `(template_code, version_no)` 唯一；`(type,status)` |
| `form_field` | 动态字段定义 | `(template_id, field_code)` 唯一；模板删除级联字段 |
| `tax_declaration` | 申报单 | `declaration_no` 唯一；纳税人+类型+期间索引；状态索引；待审核复合索引 `idx_declaration_pending_review (deleted, status, submitted_at, id)` |
| `declaration_review` | 审核历史，含累计退回次数 `reject_count` | 申报单+审核时间索引；随申报单级联删除（仅测试/清理场景） |
| `sys_operation_log` | 操作审计 | 时间、类型、操作人索引；操作人删除时置空 |
| `sys_dict` | 枚举展示字典 | `(dict_type, dict_key)` 唯一 |

> 登录锁定字段：`sys_user.failed_login_count INT NOT NULL DEFAULT 0` 与 `sys_user.locked_until DATETIME NULL`（H2 测试脚本为 `TIMESTAMP NULL`）用于同一账号连续 5 次密码错误后的 10 分钟短时锁定；种子脚本使用显式列清单插入，旧数据按默认值 0/NULL 兼容。该机制为应用内单账号锁定，不替代反向代理/WAF 的 IP 或分布式限流。
>
> 退回次数字段：`declaration_review.reject_count INT NOT NULL DEFAULT 0`（`db/schema.sql` 与 `src/test/resources/schema-h2.sql` 同步）。`RETURN` 记录写入累计退回次数，`APPROVE` 记录保留此前累计值；同一申报累计退回最多 3 次，由 `ReviewService` 在事务内校验。旧库由幂等脚本 `db/migrations/20261230-add-declaration-review-reject-count.sql` 补列，并按 `reviewed_at, id` 顺序重算每个申报的累计值；Docker 启动和原生 MySQL 验证均执行该迁移。

## 4. 关键设计决策

### 4.1 为什么保存名称与版本快照

`tax_declaration` 同时保存：

- `taxpayer_id` + `taxpayer_name_snapshot`
- `declaration_type_id` + `declaration_type_snapshot`
- `template_id` + `template_version_no`

原因：

- 纳税人改名、申报类型改名后，历史申报仍应显示提交时的名称。
- 模板会发布新版本；申报单必须能定位到当时使用的字段定义，否则旧数据无法解释。
- 外键仍保留，用于关联查询；快照用于展示与审计，两者不冲突。

### 4.2 动态表单数据

`form_data_json` 以 `field_code` 为键保存用户填写值：

```json
{
  "sales_amount": "100000.00",
  "deductible_amount": "20000.00",
  "tax_method": "一般计税",
  "declaration_cycle": "月度",
  "has_contract": "true",
  "remark": "演示草稿"
}
```

- 字段定义在 `form_field`，校验规则（必填、长度、数值范围、选项）由服务端读取模板后执行。
- 金额汇总只读取字段类型为 `AMOUNT` 的字段，累加得到 `declared_amount`。
- JSON 便于模板演进；同时保留 `declared_amount` 冗余列，统计查询无需解析 JSON。
- 不把动态字段拆成 EAV 表，避免列表/统计查询复杂化；课程项目数据量下 JSON 足够。

### 4.3 申报状态机

```mermaid
stateDiagram-v2
    [*] --> DRAFT: 新建/保存草稿
    DRAFT --> PENDING_REVIEW: 提交
    PENDING_REVIEW --> WITHDRAWN: 申报人撤回
    PENDING_REVIEW --> APPROVED: 审核通过
    PENDING_REVIEW --> RETURNED: 审核退回（意见必填）
    RETURNED --> PENDING_REVIEW: 修改后重新提交
    DRAFT --> DRAFT: 继续编辑
    APPROVED --> [*]
    WITHDRAWN --> [*]
```

约束：

1. 仅 `DRAFT`、`RETURNED` 可编辑。
2. 仅 `DRAFT`、`RETURNED` 可提交；提交后写 `submitted_at`，版本号加一。
3. 仅 `PENDING_REVIEW` 可撤回、可审核。
4. 同一纳税人 + 同一申报类型 + 同一所属期，只能存在一条“活动”申报（`DRAFT/PENDING_REVIEW/RETURNED/APPROVED`）；`WITHDRAWN` 不占用名额。
5. 审核人不能审核自己创建的申报。
6. 审核通过/退回使用条件更新：`UPDATE ... WHERE id=? AND status='PENDING_REVIEW' AND version=?`，受影响行数为 0 视为并发冲突。
7. 同一申报累计退回最多 3 次；第 4 次退回被拒绝，`declaration_review.reject_count` 记录累计退回次数。
8. 所有状态变更在一个事务内完成：更新申报单 + 插入审核记录 + 写操作日志。

### 4.4 唯一性与并发

数据库层没有对“活动申报”建部分唯一索引（MySQL 不支持带 `WHERE` 的部分索引），因此在服务层事务中：

1. `SELECT ... FOR UPDATE` 锁定同纳税人/类型/期间的活动申报。
2. 若存在则拒绝。
3. 否则插入/更新。

H2 测试覆盖了重复提交被拒绝（DECL-02）、`RETURNED` 仍占用活动名额（DECL-05）、退回后重新提交仍可撤回（DECL-06）以及审核更新必须匹配版本号（REVIEW-05）。生产环境若并发量高，可增加“活动申报占位表 + 唯一索引”作为强化方案。

### 4.5 软删除与留痕

- `sys_user`、`taxpayer`、`tax_declaration` 有 `deleted` 标记；列表查询默认过滤。
- 业务上不物理删除已提交申报；撤回是状态变更，不是删除。
- `declaration_review` 的级联删除只用于测试数据清理；生产不应删除申报单。
- `sys_operation_log.operator_id` 使用 `ON DELETE SET NULL`，同时保存 `operator_name_snapshot`，即使用户被清理也能追溯操作人名称。

### 4.6 金额与精度

- 所有金额列 `DECIMAL(18,2)`。
- Java 使用 `BigDecimal`，比较用 `compareTo`，禁止 `double`。
- 汇总金额在服务层按模板字段类型累加，写入 `declared_amount`；统计查询直接 `SUM(declared_amount)`。

## 5. 索引与典型查询

| 查询场景 | SQL 条件 | 命中索引 |
| --- | --- | --- |
| 登录 | `username = ? AND deleted = 0` | `uk_user_username` |
| 用户列表 | `status = ? AND deleted = 0` | `idx_user_status` |
| 纳税人搜索 | `taxpayer_name LIKE ?` / `taxpayer_code = ?` | `idx_taxpayer_name` / 唯一键 |
| 申报列表（申报人） | `created_by = ? AND deleted = 0` | `idx_declaration_creator` |
| 申报列表（状态） | `status = ? AND deleted = 0` | `idx_declaration_status` |
| 重复申报检查 | `taxpayer_id=? AND declaration_type_id=? AND period_start=? AND period_end=?` | `idx_declaration_taxpayer_period` |
| 待审核列表 | `deleted=0 AND status='PENDING_REVIEW' ORDER BY submitted_at, id` | `idx_declaration_pending_review` |
| 审核历史 | `declaration_id = ? ORDER BY reviewed_at` | `idx_review_declaration` |
| 审计列表 | `created_at BETWEEN ? AND ?` | `idx_log_created` |
| 统计聚合 | 状态、金额、类型、主体类型和月度区间由数据库 `COUNT/SUM/GROUP BY` 完成 | MySQL 路径显式 `IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)`，保持基线统计计划；H2 测试库不输出该提示 |

模糊搜索使用 `LIKE '%关键字%'`，无法命中普通 B-Tree 索引；演示数据量下可接受。数据量大时应引入全文索引或搜索引擎，本项目不超出课程范围。

`idx_declaration_pending_review` 是 500,000 量级基准后唯一新增并保留的候选索引。AL-04 历史实测（2026-12-28）中待审核列表 P95 从 1,005.600 ms 降至 1.196 ms，但优化器在全量统计查询中选择该复合索引的 `deleted=0` 前缀，使统计中位数从 2,940.683 ms 上升至 8,393.996 ms。2026-12-30 在当前最终基线重跑（AL-13）结果同一方向：待审核 P95 726.025 → 1.584 ms，全量统计中位数 3,933.281 → 13,324.216 ms，经办员统计中位数 2,820.338 → 3,404.565 ms。同日通过独立实验（AL-14）采用 `IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)` 统计提示：待审核中位数 0.240 ms，全量统计中位数 3,086.136 ms，经办员统计中位数 1,549.101 ms；退化已缓解但历史退化记录保留，详细数据见 [MySQL 性能报告](../测试/mysql-performance-report.md) §8。

## 6. 权限模型

```mermaid
flowchart LR
    U[用户] -->|M:N| R[角色]
    R -->|M:N| P[权限点]
    P -->|URL 前缀| F[AuthFilter 粗粒度拦截]
    P -->|服务层断言| S[业务方法细粒度校验]
```

- 角色是权限集合，不在代码里写死“某某角色可以做什么”。
- `AuthFilter` 做 URL 级粗过滤；Service 再做业务级校验（例如审核人不得审核自己的申报、分析师不能导出）。
- ADMIN 默认拥有系统管理权限，但**不包含** `review:manage`，因此管理员不能代替审核员审批。这是刻意设计，测试 PERM-03 覆盖。

## 7. 演示数据

`seed-demo.sql` 提供：

- 5 个角色、15 个权限点、6 个用户（含 1 个停用账号）。
- 6 个虚构纳税人（编号 `DEMO-*`，不涉及真实企业信息）。
- 4 个申报类型：增值税、企业所得税、个人所得税、印花税。
- 5 个模板版本（含同一模板的 v1 已发布、v2 草稿）。
- 23 个模板字段，覆盖 TEXT/INTEGER/AMOUNT/DATE/RADIO/MULTI/BOOLEAN。
- 12 张申报单，覆盖 5 种状态（DRAFT 2、PENDING_REVIEW 3、RETURNED 1、APPROVED 5、WITHDRAWN 1）；7 条审核记录；14 条审计日志；12 条字典。
- `TD20261003-000012` 形成完整业务链：提交（2026-10-03）→ 退回（2026-10-05）→ 修改后重新提交（2026-10-07）→ 审核通过（2026-10-08）；对应的 2 条审核记录（id 6、7）和 4 条审计日志（id 11-14）与状态时间线一致。

演示账号与密码见 README，均为虚构账号；密码以 BCrypt 摘要存储。

## 8. 验证状态

| 项目 | 状态 | 说明 |
| --- | --- | --- |
| MySQL 8 DDL 与演示数据 | 已通过 | 2026-12-30 `verify-mysql.ps1` 在 MySQL 8.0.46 原生实例执行 `schema.sql`、`seed-demo.sql` 及集成查询 |
| H2 MySQL 模式建表 | 已通过 | 自动化测试使用同构脚本重建库；登录锁定、退回次数字段变更后 H2 46/46 通过 |
| 原生 MySQL 登录锁定 schema | 已通过 | 2026-12-30 任务 5 增加 `failed_login_count`、`locked_until` 后 `verify-mysql.ps1` 复测 MySQL 8.0.46 schema/seed/Integration 1/1 通过 |
| 外键/唯一约束 | 已通过 | 重复编号、重复提交、并发审核测试覆盖 |
| 事务回滚 | 已通过 | 审核失败不产生半成品记录 |
| 索引效果 | 已实测并记录取舍与缓解 | 2026-12-30 重跑（AL-13）验证待审核改善与统计退化；同日 AL-14 通过 MySQL 统计索引提示缓解退化（统计中位数 3,086.136 ms） |

后续如获得 MySQL 账号，应执行：

```bash
mysql -u <user> -p < db/schema.sql
mysql -u <user> -p tax_demo < db/seed-demo.sql
```

并抽查 `SHOW CREATE TABLE tax_declaration` 与 `EXPLAIN` 结果。
