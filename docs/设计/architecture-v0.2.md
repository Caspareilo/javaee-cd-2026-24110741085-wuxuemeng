# 税务业务管理系统架构设计 V0.2

- 文档状态：课程仓库整理后的架构基线
- 编制日期：2026-12-28；第 2 轮反馈修订：2026-12-30
- 对应实现：`src/`、`pom.xml`、`struts.xml`、`compose.yaml`
- 需求依据：[需求规格说明 V0.1](../需求/requirements-v0.1.md)

## 1. 架构目标与约束

架构优先满足课程要求的可复现、可解释和可验证：使用传统 Java EE 8 服务端渲染链路，在较小依赖集合内完成权限、动态表单、状态流转、事务、统计和审计。

固定约束如下：

- Java 11 编译目标，Java EE 8 / Servlet 4.0 / `javax.servlet`。
- Struts 6.13.0 控制层，OGNL 3.3.6 由 `dependencyManagement` 固定，保持 `javax.servlet` 兼容；JSP/JSTL 视图，JDBC 持久层。
- 数据库要求为 MySQL 8，本轮实测 8.0.46；H2 2.2.224 仅用于快速自动化测试。
- Maven WAR 部署到 Tomcat 9，本轮实测 9.0.123。
- Docker Compose 编排 MySQL 与 Tomcat；数据库密码只由本地 `.env` 注入。

## 2. 分层架构

```text
浏览器（HTML / CSS / JS）
  → EncodingFilter / AuthFilter
  → StrutsPrepareAndExecuteFilter
  → Action（参数转换、调用 Service、选择 Result）
      ├─ 正常页面 → JSP / JSTL + EL（WEB-INF/views）
      └─ 成功变更 → 302 PRG Redirect
  → Service（权限、校验、事务、状态机）
  → DAO（JDBC PreparedStatement）
  → MySQL 8

Model / DTO ← Service、DAO
JUnit 5 + H2 → Service、DAO
```

各层职责：

| 层 | 主要职责 | 禁止/边界 |
| --- | --- | --- |
| Filter | 统一编码、追踪号、安全响应头、登录态、URL 权限、CSRF | 不承载业务状态机 |
| Action | 读取请求、组装 DTO/表单、调用 Service、决定 JSP Result 或重定向 | 不直接写 SQL 或使用 JDBC，不信任客户端设置视图路径 |
| Service | 权限细校验、字段/业务校验、事务、状态转换、金额计算、登录/注销及业务审计写入 | 不输出 HTML/SQL 细节 |
| DAO | PreparedStatement 查询和更新、行映射 | 不决定业务权限和流程 |
| JSP/JSTL | 只读渲染、转义、局部交互增强 | 不写 SQL 或 Java 脚本片段 |
| Model/DTO | 领域对象、分页、过滤条件、统计结果 | 不包含页面或 JDBC 代码 |

## 3. 模块划分

```text
认证与个人中心 → 用户 / 角色 / 权限 / 字典
认证与个人中心 → 申报管理
纳税人档案 → 申报管理
申报类型与动态模板 → 申报管理
申报管理 → 申报审核、工作台与统计、综合查询与 CSV 导出

用户 / 角色 / 权限 / 字典 → 操作审计
认证与个人中心 → 操作审计
申报管理 → 操作审计
申报审核 → 操作审计
综合查询与 CSV 导出 → 操作审计
```

### 3.1 Java 包模块

| 包 | 内容 |
| --- | --- |
| `action` | 登录、注册、纳税人、模板、申报、审核、统计、查询、系统管理和个人中心 Action |
| `service` | 认证与事务编排、申报状态机、审核、统计、查询、用户角色、审计等业务服务 |
| `dao` | 各聚合的 JDBC 数据访问与通用查询/映射 |
| `filter` | `EncodingFilter`、`AuthFilter` |
| `security` | Session 用户快照、CSRF、BCrypt、权限编码 |
| `model` / `dto` | 实体、筛选器、分页、表单和统计 DTO |
| `exception` | 业务、校验、未找到和禁止访问异常 |
| `util` | 数据库配置与连接池、Web、日期、CSV、JSON 和校验工具 |

## 4. 部署架构

```text
用户浏览器
  → HTTP :18082（或 APP_PORT）
  → Docker Compose
       ├─ tax-jee-app：Tomcat 9.0.123
       │    → mysql:3306（Compose 内部网络）
       │    → tax-jee-mysql：MySQL 8.0.46
       │         → tax-business-jee-mysql-data（持久化数据卷）
       │         ← db/schema.sql、db/seed-demo.sql（仅首次初始化）
       └─ target/tax-business-system.war（构建后部署为应用 WAR）
```

- 应用镜像由 Maven 3.9.9/Temurin 11 构建，并运行在 Temurin 11 JRE + Tomcat 9.0.123。
- MySQL 不映射宿主机端口，只加入内部网络。
- 命名卷 `tax-business-jee-mysql-data` 持久化数据；首次初始化读取 `db/schema.sql` 与 `db/seed-demo.sql`。
- `.env` 的 `MYSQL_PASSWORD` 和 `MYSQL_ROOT_PASSWORD` 为必填，Compose 文件与示例不提供可直接使用的默认密码；本地缺少 `.env` 或密码为空时，`scripts/start-docker.ps1` 会按模板自动生成 `.env` 并填入随机强密码（不回显、不提交）。

### 4.1 非 Docker 部署

传统部署由 Maven 生成 `target/tax-business-system.war`，复制到 Tomcat 9 的 `webapps/`。数据库连接按“JVM 系统属性 → `TAX_DB_*` 环境变量 → `db.properties`”解析；本地 `db.properties` 被忽略且应由部署者填写密码。

## 5. 请求链路

```text
1. 浏览器发起 HTTP 请求。
2. EncodingFilter 处理 UTF-8、TraceId 与安全响应头。
3. AuthFilter 校验登录态、URL 权限以及 POST CSRF，允许后交给
   StrutsPrepareAndExecuteFilter。
4. Struts 按 struts.xml 完成路由与参数转换，调用 Action。
5. Action 调用 Service；Service 执行权限、校验、事务与状态规则。
6. Service 调用 DAO；DAO 通过 PreparedStatement 查询或更新 MySQL/H2。
7. 数据库结果依次返回 DAO、Service 和 Action，形成模型/DTO 或业务异常。
8. 输出分支：
   - GET 或校验失败回显：Action 设置受控 resultView，JSP/JSTL 返回 HTML。
   - 成功状态变更：Action 返回 302 Post/Redirect/Get，不直接输出成功页。
```

关键会话规则：

- 登录成功调用 `changeSessionId()`；退出 POST 调用 `invalidate()`，GET 退出不改变状态。
- Session 保存用户身份与权限快照，客户端传入的角色参数不参与授权。
- 所有 POST 先校验 CSRF Token；所有业务状态变更采用 PRG。
- JSP 位于 `WEB-INF/views/`，外部不能直接访问；错误页不暴露堆栈、SQL 或服务器路径。

## 6. 数据与事务设计

- 申报单保存纳税人名称、申报类型、模板 ID/版本号和动态表单 JSON 快照。
- `declared_amount` 在提交/保存时由金额字段汇总，数据库使用 `DECIMAL(18,2)`，Java 使用 `BigDecimal`。
- 申报状态机集中在 Service；审核更新使用状态和版本条件，受影响行数为 0 时视为并发冲突。
- 状态更新、审核记录和操作日志在同一事务内完成；失败不留下半成品。
- 动态字段定义保存在 `form_field`，用户值保存在申报单 JSON 中，避免为每种申报表增加独立表。
- `StatisticsDao` 使用一条包含多分支的 `UNION ALL` SQL 完成状态、金额、类型、主体类型和月度聚合；Service 只补充连续月份和通过率，避免把业务表全量拉入 Java。

## 7. 架构决策记录（ADR）

架构决策记录单独保存于 [ADR 文档](adr.md)，当前包含已采纳的 ADR-001 至 ADR-007：

| 编号 | 决策 |
| --- | --- |
| ADR-001 | 采用 Java EE 8 / Tomcat 9，不采用 Spring Boot 或 Tomcat 10+ |
| ADR-002 | 采用兼容 Java EE 8 的 Struts 6.13.0 作为 MVC 控制层 |
| ADR-003 | 采用 JDBC + PreparedStatement + 手写 DAO |
| ADR-004 | 采用 JSP/JSTL + 本地 Bootstrap/原生 JS，不采用 Vue 前后端分离 |
| ADR-005 | 生产部署使用 MySQL，自动化测试使用 H2 MySQL 模式 |
| ADR-006 | 使用 Docker Compose 固定演示部署，不把本机安装作为唯一路径 |
| ADR-007 | 动态表单值以 JSON 快照保存 |

## 8. 质量属性与已知限制

| 质量属性 | 现有措施 | 已知限制 |
| --- | --- | --- |
| 安全 | BCrypt、CSRF、PreparedStatement、输出转义、双重授权、错误脱敏、单账号登录失败 5 次/10 分钟短时锁定与失败审计 | 未做专业渗透测试；课程演示账号需在正式环境移除；未实现 IP/分布式限流/验证码，生产 HTTPS/HSTS、数据库最小权限等部署清单见安全测试报告 |
| 一致性 | 事务、条件更新、数据库唯一键、快照 | “活动申报唯一”依赖 Service 事务校验；高并发可增加占位唯一索引 |
| 性能 | 数据库统计聚合、待审核复合索引、导出上限、原生 MySQL 基准 | 500,000 量级基准中待审核列表显著改善，但优化器选择新索引使全量统计查询退化；需后续采用独立汇总表或受控索引提示 |
| 可维护性 | 分层包、集中路由、DTO、统一异常和基线脚本 | 传统 JSP 项目组件复用和类型检查能力有限 |
| 可部署性 | Docker 固定版本、健康检查、命名卷 | Compose 需要本地设置密码；数据库卷首次初始化后不会因 `.env` 改密自动更新 |
| 兼容性 | Tomcat 9 与 `javax.servlet` 基线检查；Chromium、Firefox、WebKit、Edge（本地 `msedge` channel）× 三视口 12 项自动化 | WebKit 不等同于真实 Safari，Edge 本机 channel 不等同于跨平台认证，三视口不等同于物理真机；不能直接部署到 Tomcat 10+ |

## 9. 与代码的追溯关系

- 路由：`src/main/resources/struts.xml` 与 [接口清单](api-route-list.md)。
- 数据库：`db/schema.sql`、`db/seed-demo.sql` 与 [数据库设计](database-design.md)。
- 请求链：`src/main/java/com/example/tax/filter/`、`action/`、`service/`、`dao/`。
- 测试：`src/test/`、`e2e/`、[测试计划与结果](../测试/test-plan.md)、[缺陷回归记录](../测试/defects-regression.md)、[跨浏览器与响应式视口报告](../测试/cross-browser-mobile-report.md)。
- 数据库证据：[数据库设计](database-design.md)、[MySQL 原生验证报告](../测试/mysql-native-verification.md) 与 [MySQL 性能报告](../测试/mysql-performance-report.md)。
- 安全证据：[安全测试报告](../测试/security-test-report.md)。
- 基线：`scripts/verify-baseline.ps1` 与 [版本基线](version-baseline.md)。
