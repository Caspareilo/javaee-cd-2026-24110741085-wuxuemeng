# 税务业务管理系统架构设计 V0.2

- 文档状态：课程仓库整理后的架构基线
- 编制日期：2026-12-28
- 对应实现：`src/`、`pom.xml`、`struts.xml`、`compose.yaml`
- 需求依据：[需求规格说明 V0.1](../需求/requirements-v0.1.md)

## 1. 架构目标与约束

架构优先满足课程要求的可复现、可解释和可验证：使用传统 Java EE 8 服务端渲染链路，在较小依赖集合内完成权限、动态表单、状态流转、事务、统计和审计。

固定约束如下：

- Java 11 编译目标，Java EE 8 / Servlet 4.0 / `javax.servlet`。
- Struts 6.13.0 控制层，保持 `javax.servlet` 兼容；JSP/JSTL 视图，JDBC 持久层。
- 数据库要求为 MySQL 8，本轮实测 8.0.46；H2 2.2.224 仅用于快速自动化测试。
- Maven WAR 部署到 Tomcat 9，本轮实测 9.0.123。
- Docker Compose 编排 MySQL 与 Tomcat；数据库密码只由本地 `.env` 注入。

## 2. 分层架构

```mermaid
flowchart TB
    Browser[浏览器<br/>HTML / CSS / JS] --> Filter[Servlet Filter<br/>EncodingFilter / AuthFilter]
    Filter --> Struts[StrutsPrepareAndExecuteFilter]
    Struts --> Action[Action 层<br/>参数转换、调用 Service、选择 Result]
    Action --> Service[Service 层<br/>权限、校验、事务、状态机]
    Service --> DAO[DAO 层<br/>JDBC PreparedStatement]
    DAO --> DB[(MySQL 8)]
    Action --> View[JSP / JSTL + EL<br/>WEB-INF/views]
    Action --> Redirect[PRG 302 Redirect]
    Service --> Model[Model / DTO]
    DAO --> Model
    Test[JUnit 5 + H2] --> Service
    Test --> DAO
```

各层职责：

| 层 | 主要职责 | 禁止/边界 |
| --- | --- | --- |
| Filter | 统一编码、追踪号、安全响应头、登录态、URL 权限、CSRF | 不承载业务状态机 |
| Action | 读取请求、组装 DTO/表单、调用 Service、决定 JSP Result 或重定向 | 不直接写 SQL，不信任客户端设置视图路径 |
| Service | 权限细校验、字段/业务校验、事务、状态转换、金额计算 | 不输出 HTML/SQL 细节 |
| DAO | PreparedStatement 查询和更新、行映射 | 不决定业务权限和流程 |
| JSP/JSTL | 只读渲染、转义、局部交互增强 | 不写 SQL 或 Java 脚本片段 |
| Model/DTO | 领域对象、分页、过滤条件、统计结果 | 不包含页面或 JDBC 代码 |

## 3. 模块划分

```mermaid
flowchart LR
    Auth[认证与个人中心] --> UserRole[用户 / 角色 / 权限 / 字典]
    Auth --> Declaration[申报管理]
    Taxpayer[纳税人档案] --> Declaration
    Config[申报类型与动态模板] --> Declaration
    Declaration --> Review[申报审核]
    Declaration --> Statistics[工作台与统计]
    Declaration --> Search[综合查询与 CSV 导出]
    UserRole --> Audit[操作审计]
    Auth --> Audit
    Declaration --> Audit
    Review --> Audit
    Search --> Audit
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

```mermaid
flowchart LR
    U[用户浏览器] -->|HTTP :18082 或 APP_PORT| A[Tomcat 9.0.123<br/>tax-jee-app]
    subgraph Docker Compose
      A -->|mysql:3306<br/>内部网络| M[(MySQL 8.0.46<br/>tax-jee-mysql)]
      M --- V[(tax-business-jee-mysql-data)]
      S1[db/schema.sql] -.首次初始化.-> M
      S2[db/seed-demo.sql] -.首次初始化.-> M
    end
    A -. WAR .-> W[target/tax-business-system.war]
```

- 应用镜像由 Maven 3.9.9/Temurin 11 构建，并运行在 Temurin 11 JRE + Tomcat 9.0.123。
- MySQL 不映射宿主机端口，只加入内部网络。
- 命名卷 `tax-business-jee-mysql-data` 持久化数据；首次初始化读取 `db/schema.sql` 与 `db/seed-demo.sql`。
- `.env` 的 `MYSQL_PASSWORD` 和 `MYSQL_ROOT_PASSWORD` 为必填，Compose 文件与示例不提供可直接使用的默认密码。

### 4.1 非 Docker 部署

传统部署由 Maven 生成 `target/tax-business-system.war`，复制到 Tomcat 9 的 `webapps/`。数据库连接按“JVM 系统属性 → `TAX_DB_*` 环境变量 → `db.properties`”解析；本地 `db.properties` 被忽略且应由部署者填写密码。

## 5. 请求链路

```mermaid
sequenceDiagram
    actor User as 浏览器
    participant EF as EncodingFilter
    participant AF as AuthFilter
    participant ST as Struts
    participant AC as Action
    participant SV as Service
    participant DA as DAO
    participant DB as MySQL/H2
    participant JS as JSP

    User->>EF: HTTP 请求
    EF->>AF: UTF-8、TraceId、安全头
    AF->>AF: 登录态 / URL 权限 / POST CSRF
    AF->>ST: 允许进入
    ST->>AC: struts.xml 路由与参数转换
    AC->>SV: 业务调用
    SV->>SV: 权限、校验、事务与状态规则
    SV->>DA: 查询或更新
    DA->>DB: PreparedStatement
    DB-->>DA: 结果
    DA-->>SV: 模型/DTO
    SV-->>AC: 结果或业务异常
    alt GET 或校验失败回显
        AC->>JS: 设置安全 resultView
        JS-->>User: HTML
    else 成功状态变更
        AC-->>User: 302 PRG
    end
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

### ADR-001：采用 Java EE 8 / Tomcat 9，不采用 Spring Boot 或 Tomcat 10+

- **状态**：已采纳。
- **背景**：课程目标是传统 Java EE 分层与部署实践，需要直接展示 Servlet、Filter、JSP、WAR 和容器边界。
- **决策**：固定 Servlet 4.0 / JSP 2.3 / `javax.servlet`，使用 Tomcat 9.0.123 部署 WAR。
- **备选方案**：Spring Boot 可减少容器和配置工作，但会弱化课程对传统 WAR/Tomcat 的要求；Tomcat 10+ 使用 Jakarta EE 9+ 命名空间，会与现有 `javax.servlet` 依赖和课程基线冲突。
- **后果**：需要自行管理 WAR、Filter 和连接池配置；换容器时必须保持 Tomcat 9，不能直接升级到 Tomcat 10+。

### ADR-002：采用兼容 Java EE 8 的 Struts 6.13.0 作为 MVC 控制层

- **状态**：已采纳。
- **背景**：业务入口数量较多，需要集中路由、输入封装、拦截器和 JSP Result，同时保留 Servlet API 兼容。
- **决策**：由 `struts.xml` 定义命名空间和 `.action` 路由，Action 调用 Service；关闭不需要的动态方法能力。安全整改将核心依赖升级到 Struts 6.13.0，该版本仍使用 `javax.servlet` 并保持 Java 8 字节码目标。
- **备选方案**：纯 Servlet 路由重复配置较多；Spring MVC 会引入更完整的 Spring Web 容器和不同控制器模型，与既定 Java EE 8/Struts 课程实现基线不同。
- **后果**：必须用 `BaseAction` 统一异常和结果视图，避免客户端控制视图路径；升级依赖后必须重新核对 Servlet 命名空间、JSP Result 和拦截器行为，不能仅以能解析依赖作为兼容性结论。

### ADR-003：采用 JDBC + PreparedStatement + 手写 DAO

- **状态**：已采纳。
- **背景**：课程需要明确展示 SQL、事务、参数绑定和行映射，业务模型规模可控。
- **决策**：DAO 使用 JDBC、连接池和 PreparedStatement，动态条件仅拼接固定 SQL 片段，值全部绑定。
- **备选方案**：MyBatis 能减少映射代码但会隐藏部分 SQL 与 JDBC 过程；Hibernate/JPA 提供更完整的 ORM，但课程目标没有要求实体生命周期和跨数据库抽象，且会提高学习与调试成本。
- **后果**：SQL 和映射需显式维护；需要自行处理资源关闭、事务边界和结果映射，但行为可追踪。

### ADR-004：采用 JSP/JSTL + 本地 Bootstrap/原生 JS，不采用 Vue 前后端分离

- **状态**：已采纳。
- **背景**：页面以服务端表单、列表和报表为主，部署链应保持单一 WAR，课程重点是 Java EE 分层。
- **决策**：JSP/JSTL/EL 负责模板和转义，Bootstrap 5.3、Chart.js 与少量原生 JS 提供样式和交互，静态资源本地托管。
- **备选方案**：Vue 3 前后端分离需要 REST API、双工程构建、跨端认证和额外 CORS/部署配置；React 或其他 SPA 方案存在同样复杂度。
- **后果**：页面交互不如 SPA 灵活，组件复用有限；但认证、CSRF、视图和部署均在同一容器内，便于课程演示和追责。

### ADR-005：生产部署使用 MySQL，自动化测试使用 H2 MySQL 模式

- **状态**：已采纳。
- **背景**：部署环境需要真实 MySQL 语法；自动化测试需要离线、快速且可重复。
- **决策**：Compose 固定 MySQL 8.0.46；JUnit 5 使用 H2 2.2.224 的 MySQL 兼容模式，并在每个测试重建 schema/seed。
- **备选方案**：所有测试直连 MySQL 会依赖本机服务和凭据，隔离性和可移植性较差；完全不使用数据库而大量 mock 则无法覆盖事务、约束和 DAO。
- **后果**：H2 与 MySQL 仍存在语法差异，因此保留 `db/schema.sql` 与 `src/test/resources/schema-h2.sql` 双份同构脚本；实库行为仍需在可用 Docker 环境中冒烟验证。

### ADR-006：使用 Docker Compose 固定演示部署，不把本机安装作为唯一路径

- **状态**：已采纳。
- **背景**：JVM、Tomcat、MySQL 版本和初始化顺序容易产生环境差异。
- **决策**：用 Dockerfile 构建 WAR，Compose 编排 Tomcat 9 与 MySQL 8，并通过健康检查控制启动顺序；保留手工部署说明。
- **备选方案**：仅提供手工安装文档最轻，但复现成本高，难以保证镜像、JDK、容器和 SQL 初始化一致。
- **后果**：使用者需安装 Docker；首次构建需下载镜像。数据库密码改为必填本地 `.env`，提高首次配置步骤以换取仓库不含可用凭据。

### ADR-007：动态表单值以 JSON 快照保存

- **状态**：已采纳。
- **背景**：不同申报类型字段随模板版本演进，需要保存历史申报的可解释数据。
- **决策**：字段定义在 `form_field`，申报填写值存为 `form_data_json`，同时保存模板 ID/版本号和可统计的金额冗余列。
- **备选方案**：EAV 表灵活但查询、约束和映射复杂；为每种税种建宽表需要频繁 schema 变更。
- **后果**：动态字段内容在应用层校验，数据库无法对所有字段值提供完整类型约束；金额汇总另存以支持稳定统计。

## 8. 质量属性与已知限制

| 质量属性 | 现有措施 | 已知限制 |
| --- | --- | --- |
| 安全 | BCrypt、CSRF、PreparedStatement、输出转义、双重授权、错误脱敏 | 未做专业渗透测试；课程演示账号需在正式环境移除 |
| 一致性 | 事务、条件更新、数据库唯一键、快照 | “活动申报唯一”依赖 Service 事务校验；高并发可增加占位唯一索引 |
| 性能 | 数据库统计聚合、待审核复合索引、导出上限、原生 MySQL 基准 | 500,000 量级基准中待审核列表显著改善，但优化器选择新索引使全量统计查询退化；需后续采用独立汇总表或受控索引提示 |
| 可维护性 | 分层包、集中路由、DTO、统一异常和基线脚本 | 传统 JSP 项目组件复用和类型检查能力有限 |
| 可部署性 | Docker 固定版本、健康检查、命名卷 | Compose 需要本地设置密码；数据库卷首次初始化后不会因 `.env` 改密自动更新 |
| 兼容性 | Tomcat 9 与 `javax.servlet` 基线检查；Chromium、Firefox、WebKit 三视口自动化 | WebKit 不等同于真实 Safari，三视口不等同于物理真机；不能直接部署到 Tomcat 10+ |

## 9. 与代码的追溯关系

- 路由：`src/main/resources/struts.xml` 与 [接口清单](api-route-list.md)。
- 数据库：`db/schema.sql`、`db/seed-demo.sql` 与 [数据库设计](database-design.md)。
- 请求链：`src/main/java/com/example/tax/filter/`、`action/`、`service/`、`dao/`。
- 测试：`src/test/`、`e2e/`、[测试计划与结果](../测试/test-plan.md)、[缺陷回归记录](../测试/defects-regression.md)、[跨浏览器与响应式视口报告](../测试/cross-browser-mobile-report.md)。
- 数据库证据：[数据库设计](database-design.md)、[MySQL 原生验证报告](../测试/mysql-native-verification.md) 与 [MySQL 性能报告](../测试/mysql-performance-report.md)。
- 安全证据：[安全测试报告](../测试/security-test-report.md)。
- 基线：`scripts/verify-baseline.ps1` 与 [版本基线](version-baseline.md)。
