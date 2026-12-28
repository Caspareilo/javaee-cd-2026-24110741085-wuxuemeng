# 架构决策记录（ADR）

- 文档状态：已采纳
- 编制日期：2026-12-28
- 关联文档：[架构设计 V0.2](architecture-v0.2.md)
- 当前范围：ADR-001 至 ADR-007

## ADR-001：采用 Java EE 8 / Tomcat 9，不采用 Spring Boot 或 Tomcat 10+

- **状态**：已采纳。
- **背景**：课程目标是传统 Java EE 分层与部署实践，需要直接展示 Servlet、Filter、JSP、WAR 和容器边界。
- **决策**：固定 Servlet 4.0 / JSP 2.3 / `javax.servlet`，使用 Tomcat 9.0.123 部署 WAR。
- **备选方案**：Spring Boot 可减少容器和配置工作，但会弱化课程对传统 WAR/Tomcat 的要求；Tomcat 10+ 使用 Jakarta EE 9+ 命名空间，会与现有 `javax.servlet` 依赖和课程基线冲突。
- **后果**：需要自行管理 WAR、Filter 和连接池配置；换容器时必须保持 Tomcat 9，不能直接升级到 Tomcat 10+。

## ADR-002：采用兼容 Java EE 8 的 Struts 6.13.0 作为 MVC 控制层

- **状态**：已采纳。
- **背景**：业务入口数量较多，需要集中路由、输入封装、拦截器和 JSP Result，同时保留 Servlet API 兼容。
- **决策**：由 `struts.xml` 定义命名空间和 `.action` 路由，Action 调用 Service；关闭不需要的动态方法能力。安全整改将核心依赖升级到 Struts 6.13.0，该版本仍使用 `javax.servlet` 并保持 Java 8 字节码目标。
- **备选方案**：纯 Servlet 路由重复配置较多；Spring MVC 会引入更完整的 Spring Web 容器和不同控制器模型，与既定 Java EE 8/Struts 课程实现基线不同。
- **后果**：必须用 `BaseAction` 统一异常和结果视图，避免客户端控制视图路径；升级依赖后必须重新核对 Servlet 命名空间、JSP Result 和拦截器行为，不能仅以能解析依赖作为兼容性结论。

## ADR-003：采用 JDBC + PreparedStatement + 手写 DAO

- **状态**：已采纳。
- **背景**：课程需要明确展示 SQL、事务、参数绑定和行映射，业务模型规模可控。
- **决策**：DAO 使用 JDBC、连接池和 PreparedStatement，动态条件仅拼接固定 SQL 片段，值全部绑定。
- **备选方案**：MyBatis 能减少映射代码但会隐藏部分 SQL 与 JDBC 过程；Hibernate/JPA 提供更完整的 ORM，但课程目标没有要求实体生命周期和跨数据库抽象，且会提高学习与调试成本。
- **后果**：SQL 和映射需显式维护；需要自行处理资源关闭、事务边界和结果映射，但行为可追踪。

## ADR-004：采用 JSP/JSTL + 本地 Bootstrap/原生 JS，不采用 Vue 前后端分离

- **状态**：已采纳。
- **背景**：页面以服务端表单、列表和报表为主，部署链应保持单一 WAR，课程重点是 Java EE 分层。
- **决策**：JSP/JSTL/EL 负责模板和转义，Bootstrap 5.3、Chart.js 与少量原生 JS 提供样式和交互，静态资源本地托管。
- **备选方案**：Vue 3 前后端分离需要 REST API、双工程构建、跨端认证和额外 CORS/部署配置；React 或其他 SPA 方案存在同样复杂度。
- **后果**：页面交互不如 SPA 灵活，组件复用有限；但认证、CSRF、视图和部署均在同一容器内，便于课程演示和追责。

## ADR-005：生产部署使用 MySQL，自动化测试使用 H2 MySQL 模式

- **状态**：已采纳。
- **背景**：部署环境需要真实 MySQL 语法；自动化测试需要离线、快速且可重复。
- **决策**：Compose 固定 MySQL 8.0.46；JUnit 5 使用 H2 2.2.224 的 MySQL 兼容模式，并在每个测试重建 schema/seed。
- **备选方案**：所有测试直连 MySQL 会依赖本机服务和凭据，隔离性和可移植性较差；完全不使用数据库而大量 mock 则无法覆盖事务、约束和 DAO。
- **后果**：H2 与 MySQL 仍存在语法差异，因此保留 `db/schema.sql` 与 `src/test/resources/schema-h2.sql` 双份同构脚本；实库行为仍需在可用 Docker 环境中冒烟验证。

## ADR-006：使用 Docker Compose 固定演示部署，不把本机安装作为唯一路径

- **状态**：已采纳。
- **背景**：JVM、Tomcat、MySQL 版本和初始化顺序容易产生环境差异。
- **决策**：用 Dockerfile 构建 WAR，Compose 编排 Tomcat 9 与 MySQL 8，并通过健康检查控制启动顺序；保留手工部署说明。
- **备选方案**：仅提供手工安装文档最轻，但复现成本高，难以保证镜像、JDK、容器和 SQL 初始化一致。
- **后果**：使用者需安装 Docker；首次构建需下载镜像。数据库密码改为必填本地 `.env`，提高首次配置步骤以换取仓库不含可用凭据。

## ADR-007：动态表单值以 JSON 快照保存

- **状态**：已采纳。
- **背景**：不同申报类型字段随模板版本演进，需要保存历史申报的可解释数据。
- **决策**：字段定义在 `form_field`，申报填写值存为 `form_data_json`，同时保存模板 ID/版本号和可统计的金额冗余列。
- **备选方案**：EAV 表灵活但查询、约束和映射复杂；为每种税种建宽表需要频繁 schema 变更。
- **后果**：动态字段内容在应用层校验，数据库无法对所有字段值提供完整类型约束；金额汇总另存以支持稳定统计。
