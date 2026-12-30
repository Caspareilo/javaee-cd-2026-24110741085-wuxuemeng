# 税务业务管理系统（传统 Java EE 版）

基于 **Java EE 8 + Struts 6.13.0 + JSP/JSTL + JDBC + MySQL 8** 的课程设计项目，部署于 Apache Tomcat 9。系统覆盖纳税人管理、动态表单模板、申报流转、审核、统计、综合查询与操作审计，全部业务数据均为虚构演示数据。

> 作者：24 软工 2 班 吴学孟（24110741085）
>
> 课程仓库：<https://github.com/Caspareilo/javaee-cd-2026-24110741085-wuxuemeng>
>
> 部署步骤：[DEPLOY.md](DEPLOY.md)

项目固定使用 `javax.servlet` 命名空间，不使用 Jakarta EE 9+ API；请求入口是真正的 Struts `Action`，路由、拦截器与视图结果由 `struts.xml` 管理。

## 课程交付导航

| 材料 | 位置 |
| --- | --- |
| 需求规格说明 | [docs/需求/requirements-v0.1.md](docs/需求/requirements-v0.1.md) |
| 架构设计 | [docs/设计/architecture-v0.2.md](docs/设计/architecture-v0.2.md) |
| 架构决策记录（ADR） | [docs/设计/adr.md](docs/设计/adr.md)（ADR-001 至 ADR-007） |
| 数据库设计 | [docs/设计/database-design.md](docs/设计/database-design.md) |
| 路由与接口清单 | [docs/设计/api-route-list.md](docs/设计/api-route-list.md) |
| 测试计划与结果 | [docs/测试/test-plan.md](docs/测试/test-plan.md) |
| 缺陷与回归记录 | [docs/测试/defects-regression.md](docs/测试/defects-regression.md) |
| 跨浏览器与响应式视口报告 | [docs/测试/cross-browser-mobile-report.md](docs/测试/cross-browser-mobile-report.md) |
| MySQL 原生验证报告 | [docs/测试/mysql-native-verification.md](docs/测试/mysql-native-verification.md) |
| MySQL 性能报告 | [docs/测试/mysql-performance-report.md](docs/测试/mysql-performance-report.md) |
| 安全测试报告 | [docs/测试/security-test-report.md](docs/测试/security-test-report.md) |
| AI 协作记录 | [AI_LOG.md](AI_LOG.md) |
| 按评语修改情况 | [按评语修改情况.md](按评语修改情况.md) |
| 课程八次实验报告 | [实验报告/](实验报告/) |

### AI 工具使用声明

本项目在实验一至三未使用 AI 编程助手；自实验四起使用 Codex（实验四至八为 Codex 桌面版 GPT-5；2026-12-28 整改使用 Codex；2026-12-30 第 2 轮反馈整改使用 Freecode 编程代理）辅助架构与代码草案审查、统计聚合、可访问表单错误、并发注册、依赖整改、浏览器自动化与文档整理。实质性协作的提示要点、产出、人工修改、未采纳建议及验证证据见 [AI_LOG.md](AI_LOG.md)；代码补全、语法查询、报错解释等 L1 自由使用不逐条登记。AI 生成内容均以仓库差异和真实执行记录为准，不替代开发过程证据。

### 变更与 Pull Request 流程

后续功能开发使用“Issue/需求条目 → 特性分支 → 小步提交 → Pull Request → 自审清单与测试证据 → 合并到 `main`”的流程；PR 描述使用仓库中的 [Pull Request 模板](.github/pull_request_template.md)。历史提交不重写，也不补造未实际发生的 PR 或审查记录。

## 最新界面

![最新登录与注册页](docs/设计/screenshots/01-login-register.png)

![最新工作台](docs/设计/screenshots/02-dashboard.png)

## 1. 技术栈

| 层次 | 技术 | 版本/约束 |
| --- | --- | --- |
| Web 容器 | Apache Tomcat | 9.0.123 |
| Web MVC | Apache Struts | 6.13.0，仍基于 `javax.servlet` |
| Servlet/JSP | `javax.servlet` / JSP | Servlet 4.0 / JSP 2.3 |
| 视图 | JSP + JSTL 1.2 + EL | 仅展示，无 SQL、无 Java 脚本片段 |
| 控制器 | Struts Action + Filter | `ActionSupport`、XML 路由、全局 JSP Result |
| 业务 | Java Service | 事务、权限、状态机 |
| 持久层 | JDBC + PreparedStatement | 无 ORM、无 MyBatis |
| 数据库 | MySQL | 要求 MySQL 8；本轮实测 8.0.46，InnoDB，utf8mb4 |
| 连接池 | HikariCP | 4.0.3 |
| 密码 | BCrypt（jbcrypt） | cost 10 |
| JSON | Gson | 动态表单与图表数据 |
| 前端 | Bootstrap 5.3 + 原生 JS + Chart.js | 静态资源本地化 |
| 构建 | JDK 11 + Maven WAR | `maven.compiler.release=11` |
| 容器运行时 | Eclipse Temurin 11 JRE | Docker 应用镜像 |
| 测试 | JUnit 5 + H2 + Playwright | H2 2.2.224 MySQL 模式；Playwright 1.66.1 |

禁止项确认：课程交付未使用 Spring Boot、Vue、React、MyBatis、Hibernate 或 JPA，未混用两套 Servlet 命名空间，未使用 Tomcat 10+。

## 2. 功能模块

1. **工作台**：申报总数、待审核、通过数、金额合计、草稿/退回/撤回、趋势图、状态环图、类型金额、最近申报。
2. **用户与权限**：登录页自助注册（默认只读访客）、用户增改、启停、重置密码；角色-权限多对多；URL 粗过滤 + Service 细校验。
3. **纳税人**：档案增改、搜索、启停；停用后禁止新建申报。
4. **申报类型**：编码、名称、截止日、启停。
5. **表单模板**：动态字段（文本/整数/金额/日期/单选/多选/布尔）、预览、发布、停用、版本复制。
6. **申报管理**：草稿保存、提交、撤回、退回后修改重提、详情与模板版本快照。
7. **审核**：待审核列表、通过、退回（意见必填）、审核历史、禁止自审、并发冲突提示。
8. **统计分析**：6/12 个月趋势、状态分布、按类型/主体类型金额、通过率。
9. **综合能力**：组合查询、CSV 导出（BOM、公式注入防护）、操作日志、数据字典、个人改密。

## 3. 快速开始

### 3.1 一键 Docker 启动（推荐）

前置条件是 Docker Desktop。首次运行无需手工准备密码：本地 `.env` 不存在（或两项数据库密码为空）时，`START.bat` 会按 `.env.docker.example` 自动生成本地 `.env`，并为 `MYSQL_PASSWORD`、`MYSQL_ROOT_PASSWORD` 写入随机强密码；密码不会显示在终端，也不会提交到 Git。

如需自定义数据库密码或端口，可先复制模板再编辑：

```powershell
Copy-Item .env.docker.example .env
```

`.env` 已被 `.gitignore` 忽略，禁止提交；两项密码不能留空，否则 Docker Compose 会拒绝启动。若已有旧版 `tax-jee-mysql` 容器/数据卷，启动脚本会优先沿用旧容器密码，并在启动后自动补齐旧数据库缺少的登录锁定列与统计索引。

然后在项目根目录双击：

```text
START.bat
```

也可以运行：

```powershell
docker compose up -d --build
```

脚本会先准备并校验本地数据库密码配置，再构建 WAR、启动 MySQL 8 与 Tomcat 9。首次启动自动导入 `db/schema.sql` 和 `db/seed-demo.sql`，等待 Struts 登录页可用后打开浏览器。

登录页包含“账号登录 / 注册账号 / 角色说明”三个并列页签。新注册账号默认获得只读访客权限。

| 项目 | 默认值 |
| --- | --- |
| 访问地址 | <http://localhost:18082> |
| 容器 | `tax-jee-mysql`、`tax-jee-app` |
| 数据库卷 | `tax-business-jee-mysql-data` |
| 修改端口 | 复制 `.env.docker.example` 为 `.env`，修改 `APP_PORT` |
| 数据库密码 | 首次 `START.bat` 自动生成随机密码并写入本地 `.env`；如需自定义，先在本地 `.env` 填写 `MYSQL_PASSWORD`、`MYSQL_ROOT_PASSWORD` |

18082 是项目的唯一默认页面端口。停止和查看日志分别使用 `docker-stop.bat`、`docker-logs.bat`；`docker compose down` 不会删除数据库卷。

### 3.2 本地前置条件

- JDK 11
- Maven 3.8+
- MySQL 8（本轮验证版本 8.0.46）
- Apache Tomcat 9（本轮验证版本 9.0.123）

> 不要把项目部署到 Tomcat 10/11：本项目依赖 Tomcat 9 提供的 Servlet 4.0 / JSP 2.3 API。

### 3.3 初始化数据库

```bash
mysql -u root -p < db/schema.sql
mysql -u root -p tax_demo < db/seed-demo.sql
```

建议创建独立应用账号（示例，密码请自行替换，禁止提交真实密码）：

```sql
CREATE USER 'tax_app'@'localhost' IDENTIFIED BY 'replace-with-strong-password';
GRANT SELECT, INSERT, UPDATE, DELETE ON tax_demo.* TO 'tax_app'@'localhost';
FLUSH PRIVILEGES;
```

### 3.4 配置数据库连接

方式一（推荐本地开发）：复制示例文件后填入自己设置的数据库密码，`db.properties` 已被 `.gitignore` 忽略。

```bash
cp src/main/resources/db.properties.example src/main/resources/db.properties
# 编辑 db.properties：db.url / db.username / db.password
```

方式二（不改包，通过 JVM 参数）：

```bash
export CATALINA_OPTS="-Dtax.db.url=jdbc:mysql://localhost:3306/tax_demo?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai&useSSL=false&allowPublicKeyRetrieval=true \
-Dtax.db.username=tax_app -Dtax.db.password=your-password -Dtax.db.driver=com.mysql.cj.jdbc.Driver"
```

优先级为 JVM 系统属性 → `TAX_DB_*` 环境变量 → `db.properties`。Docker 使用环境变量注入连接信息。不要在生产环境使用 `allowPublicKeyRetrieval=true` 配合弱口令；生产应启用 TLS 并用密钥管理保存凭据。

### 3.5 构建与部署

```bash
mvn clean package
# 产物：target/tax-business-system.war
cp target/tax-business-system.war $CATALINA_HOME/webapps/
$CATALINA_HOME/bin/startup.sh    # Windows: startup.bat
```

访问：`http://localhost:8080/tax-business-system/`

若部署为 `ROOT.war`，访问 `http://localhost:8080/`。

### 3.6 演示账号

| 账号 | 密码 | 角色 | 主要权限 |
| --- | --- | --- | --- |
| `admin` | `Admin@123` | 系统管理员 | 用户/角色/字典/审计、基础数据，**无审核权限** |
| `clerk1` | `Clerk@123` | 业务经办人 | 纳税人查看、申报新建/提交/撤回 |
| `reviewer1` | `Reviewer@123` | 审核人员 | 待审核、通过/退回 |
| `analyst1` | `Analyst@123` | 数据分析 | 统计、综合查询、导出 |
| `viewer1` | `Viewer@123` | 只读用户 | 工作台、只读查询 |
| `disabled1` | `Disabled@123` | 已停用 | 无法登录（用于验证停用逻辑） |

以上均为演示账号，密码以 BCrypt 摘要存储。**首次部署后应立即修改或删除演示账号。**

登录页提供测试账号快捷登录区：点击角色卡片会填写对应账号并提交原有登录表单，CSRF、账号状态与权限校验仍然生效。该区域只适合课程演示环境，正式部署应移除。

## 4. 项目结构

```text
tax-business-system/
├── db/
│   ├── schema.sql              # MySQL 8 建库/建表
│   └── seed-demo.sql           # 虚构演示数据
├── docs/
│   ├── 需求/
│   │   └── requirements-v0.1.md
│   ├── 设计/                   # 架构、ADR、开发、数据库、接口与 UI 文档
│   └── 测试/                   # 测试计划、缺陷回归与变更记录
├── src/main/java/com/example/tax/
│   ├── action/                 # Struts Action，BaseAction 统一异常与结果处理
│   ├── dao/                    # JDBC DAO，try-with-resources
│   ├── dto/                    # 查询条件、分页、表单 DTO
│   ├── exception/              # 业务/校验/权限异常
│   ├── filter/                 # EncodingFilter、AuthFilter
│   ├── model/                  # 实体
│   ├── security/               # SessionUser、CSRF、权限编码
│   ├── service/                # 业务与事务
│   └── util/                   # Db、WebUtil、CsvUtil、DateUtil
├── src/main/resources/
│   ├── struts.xml              # Struts 命名空间、Action 与 JSP Result
│   └── db.properties.example
├── src/main/webapp/
│   ├── assets/                 # 本地 Bootstrap/Chart.js/CSS/JS
│   └── WEB-INF/views/          # JSP（外部不可直接访问）
├── src/test/                   # JUnit 5 + H2
├── e2e/                        # Playwright 跨浏览器 × 三视口回归
├── scripts/run-e2e.ps1         # 隔离 MySQL/Tomcat 浏览器验证
├── scripts/verify-mysql.ps1    # 原生 MySQL 配置与集成验证
├── scripts/verify-layering.ps1 # Action 分层边界检查
├── scripts/verify-docs-consistency.ps1 # POM/测试数/文档一致性检查
├── scripts/run-mysql-performance.ps1
├── Dockerfile                  # Maven 多阶段构建 + Tomcat 9
├── compose.yaml                # Tomcat 9 + MySQL 8
├── START.bat                   # Windows 一键启动
├── scripts/start-docker.ps1    # 启动、等待、健康检查与日志提示
├── .env.docker.example         # 本地数据库密码配置模板
├── AI_LOG.md                   # 可核实的 AI 协作记录
├── 项目说明.md                 # 兼容旧链接的 README 入口
└── pom.xml
```

## 5. 架构与请求链路

```text
Browser
  → EncodingFilter（UTF-8、TraceId、安全响应头）
  → AuthFilter（登录态、URL 权限、CSRF、会话）
  → StrutsPrepareAndExecuteFilter
  → Action（参数转换、调用 Service、选择 JSP Result 或 PRG 重定向）
  → Service（权限、校验、事务、状态机）
  → DAO（JDBC PreparedStatement）
  → MySQL
  → JSP（JSTL/EL 只渲染）
```

- JSP 全部位于 `WEB-INF/views`，不能通过 URL 直接访问。
- 所有业务入口统一使用 `.action` 后缀，由 `struts.xml` 按命名空间映射。
- `BaseAction` 只允许服务端代码设置 `resultView`，全局 Struts Result 再渲染 `/WEB-INF/views/*.jsp`。
- GET 只读；所有状态变更使用 POST + CSRF + 302 重定向。
- 会话只保存用户身份与权限快照；不信任客户端传入的角色。
- 登录成功后 `changeSessionId()` 防会话固定；退出 `invalidate()`。
- 错误页只显示追踪号，不输出堆栈、SQL 或服务器路径。
- Action 仅做参数/流程编排，不直接使用 JDBC；登录、注销与业务审计统一在 Service 层写入操作日志。

## 6. 测试

```bash
mvn clean test
mvn clean package
powershell -ExecutionPolicy Bypass -File .\scripts\verify-baseline.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\verify-layering.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\verify-docs-consistency.ps1
```

历史完整 Java 测试基线为 30 个 Service/Util 用例全部通过；第 2 轮反馈修复后为 36 个用例；任务 3 新增 AUTH-07/AUTH-08 注销审计用例后为 38/38；任务 5 新增 AUTH-09/AUTH-10/AUTH-11 登录失败短时锁定用例后为 41/41；第 3 轮新增 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01 后，2026-12-30 执行 `mvn clean package`，**46/46 通过、0 失败、0 错误、0 跳过，WAR 构建成功**（证据见 `docs/测试/evidence/security/`、`docs/测试/evidence/testing/`）。测试使用 H2 内存库的 MySQL 兼容模式，每个测试重建 schema 与种子数据，覆盖登录、登录失败短时锁定与错误码、权限、纳税人状态机、申报草稿/金额校验与状态机、审核退回上限、真实零基偏移、管理员重置密码二次验证、统计、查询、审计、注销审计和 CSV 转义。`scripts/verify-layering.ps1` 检查 Action 包不直接包含 `Db.getConnection`、`PreparedStatement`、`java.sql.Connection`、`auditService.record`，实跑输出 `Layering check PASSED.`。`scripts/verify-docs-consistency.ps1` 校验 POM 固定 Struts 6.13.0 / OGNL 3.3.6、终态文档测试数与 surefire 实际结果一致、E2E 12/12、种子完整审核链、README 链接及终态文档不含错误的旧版 Struts 版本号，实跑 33 项全部通过。`scripts/verify-mysql.ps1` 还会模拟旧库删除 `reject_count` 后连续执行迁移两次，输出 `Legacy-migration: PASS`。详见 [测试计划与结果](docs/测试/test-plan.md)。

Playwright 1.66.1 在 Chromium、Firefox、WebKit、Edge（本地 `msedge` channel）与 390×844、768×900、1440×900 三个视口上形成 12 个项目，2026-12-30 最终依赖组合实跑 **12/12 通过、0 失败**。测试实际启动隔离 MySQL/Tomcat，覆盖登录、注册、权限、申报流转、审核、统计、CSV、CSRF、XSS、SQL 注入特征、错误摘要与聚焦、横向溢出和侧栏抽屉。WebKit 作为 Safari 兼容引擎验证，不等同于 macOS 真实 Safari；详见 [跨浏览器与响应式视口报告](docs/测试/cross-browser-mobile-report.md)。

原生 MySQL 验证脚本已覆盖 MySQL 8.0.46、`schema.sql`、`seed-demo.sql`、`db.properties`、`TAX_DB_*`、JVM 系统属性优先级以及真实登录/查询/统计。性能验证在 100,006 个纳税人和 500,012 张申报单上比较索引前后执行表现；2026-12-30 已在当前最终基线上重跑（AL-13）：待审核列表 P95 726.025 → 1.584 ms，全量统计中位数 3,933.281 → 13,324.216 ms；同日通过独立实验（AL-14）为 MySQL 统计查询添加 `IGNORE INDEX` 提示，全量统计中位数回落到 3,086.136 ms（接近历史基线 2,940.683 ms），待审核 0.240 ms、经办员统计 1,549.101 ms，退化已缓解但历史记录与单机边界保留。结果、证据与边界分别见 [MySQL 原生验证报告](docs/测试/mysql-native-verification.md) 和 [MySQL 性能报告](docs/测试/mysql-performance-report.md)。

依赖扫描使用 OSV 对 2026-12-30 最终组合的 21 个 Maven 运行时依赖和 3 个锁定 npm 包按精确版本重新查询。首次发现 22 个 Maven 漏洞记录；升级 Struts 6.13.0、MySQL Connector/J 8.2.0、Protobuf 3.25.5，并将 OGNL 固定到 3.3.6 后，重扫仅剩 1 条 Struts 6.13.0 公告（GHSA-c4ww-8wjx-7f4w）。该公告明确说明未使用 HTTP 方法注解的应用不受影响，源码检索确认项目未使用相关注解；仍保留该记录作为适用性边界，不能宣称“扫描零记录”。最终组合已重新通过 46 项 Java 测试、WAR 构建、基线检查、原生 MySQL 和 12 项浏览器矩阵，详见 [安全测试报告](docs/测试/security-test-report.md)。

Servlet API 边界说明：本项目源码、`web.xml`、Tomcat 和 Servlet/JSP API 均使用 `javax.*`；依赖树保持 Java EE 8 兼容，不升级到 Tomcat 10+。

## 7. 安全设计要点

- BCrypt 存储密码；登录失败统一提示，避免账号枚举；停用账号拒绝登录。
- 同一账号连续 5 次密码错误后短时锁定 10 分钟，失败与锁定写入审计且不含密码；成功登录或锁定到期后清除。该机制为应用内单账号锁定，正式部署仍需在反向代理/WAF 层配置 IP 与分布式限流。
- CSRF Token 存于 Session，POST 常量时间比较；缺失/错误返回 403。
- 所有 SQL 使用 PreparedStatement；动态查询只拼接固定的 `WHERE` 片段，值全部绑定。
- 输出统一使用 `<c:out>` 或 JSTL 转义；动态表单选项来自受控模板。
- 服务端二次权限校验：审核人不能审核自己创建的申报；分析师无录入权限；管理员默认无审核权限。
- 审计日志不记录密码、Cookie、Session ID、完整敏感表单，仅记录操作类型、对象、结果、追踪号。
- CSV 导出限制 5000 行，对公式前缀做转义。
- CSP、`X-Content-Type-Options`、`X-Frame-Options`、`Referrer-Policy` 由过滤器统一设置。
- 生产部署安全边界与检查清单（HTTPS/HSTS、强密码、数据库最小权限、禁用/移除演示账号、安全日志与备份等）见 [安全测试报告](docs/测试/security-test-report.md) §2；本地演示配置不等于已完成生产加固。

## 8. 已知限制

1. 未执行物理手机/平板真机测试；390×844 与 768×900 是浏览器视口。
2. 未在真实 Safari 上测试；Playwright WebKit 不能替代真实 Safari。
3. 未执行正式第三方渗透测试或生产环境安全认证。
4. 未接入真实税务机关、海外税务接口、真实支付、电子签章、邮件/短信或单点登录。
5. 未实现 IP/分布式登录限流、验证码或管理员解锁页面；应用内短时锁定仅为单账号数据库机制，不替代网关/WAF 限流。
6. 未在真实生产 HTTPS/HSTS、生产数据库最小权限账号或第三方渗透测试环境中验证部署配置；相关项属于部署建议而非本地已实现证据。

## 9. 文档索引

- [需求规格说明 V0.1](docs/需求/requirements-v0.1.md)
- [架构设计 V0.2](docs/设计/architecture-v0.2.md)
- [架构决策记录（ADR-001 至 ADR-007）](docs/设计/adr.md)
- [开发文档 V1.0](docs/设计/development-document-v1.0.md)
- [数据库设计](docs/设计/database-design.md)
- [路由与接口清单](docs/设计/api-route-list.md)
- [UI 参考调研](docs/设计/ui-reference-research.md)
- [UI 优化记录](docs/设计/ui-redesign-v1.1.md)
- [测试计划与结果](docs/测试/test-plan.md)
- [缺陷与回归记录](docs/测试/defects-regression.md)
- [跨浏览器与响应式视口报告](docs/测试/cross-browser-mobile-report.md)
- [MySQL 原生验证报告](docs/测试/mysql-native-verification.md)
- [MySQL 性能报告](docs/测试/mysql-performance-report.md)
- [安全测试报告](docs/测试/security-test-report.md)
- [变更记录](docs/测试/changelog.md)
- [Java EE 8 技术基线与验证](docs/设计/version-baseline.md)
- [AI 协作记录](AI_LOG.md)
- [课程八次实验 Word 文档](实验报告/)

## 10. 配对部署验证

课程登记搭档：张兴利（24110741080）。搭档项目与本人项目的双向部署证据由双方在最终提交前分别确认，本文档不代替搭档签字。

## 11. 常见问题

**启动报 `ClassNotFoundException: javax.servlet.*`**

部署到了 Tomcat 10/11。请使用 Tomcat 9.x。

**手动输入路由后返回 404**

本版业务入口使用 Struts 动作后缀，例如 `/auth/login.action`、`/dashboard.action`。不要使用旧 Servlet 的无后缀路径。

**Docker 首次启动较慢**

首次需要构建 WAR 并初始化 MySQL。再次执行 `START.bat` 会复用 Maven 缓存和数据库卷；修改 Java/JSP 后脚本会重新构建应用镜像。

**需要彻底重置 Docker 数据**

`docker compose down -v` 会删除 `tax-business-jee-mysql-data`，下一次启动重新导入演示数据。该操作不可恢复。

**页面 500，日志提示数据库连接失败**

检查 `db.properties` 是否在 `WEB-INF/classes` 下，或 JVM 参数是否正确；确认 MySQL 用户对 `tax_demo` 有权限，且 URL 的时区/SSL 参数正确。

**中文乱码**

确认数据库/表为 `utf8mb4`，连接串含 `characterEncoding=UTF-8`，Tomcat 启动参数 `-Dfile.encoding=UTF-8`。JSP 片段已声明 `pageEncoding="UTF-8"`。

**图表空白**

确认 `assets/vendor/chart.umd.min.js` 已打包；页面只在 `extraScript == 'charts.js'` 时加载。检查浏览器控制台是否有 404。

**登录后立即回到登录页**

确认浏览器允许 Cookie；应用未配置 HTTPS 时不要设置 `Secure` Cookie。反向代理场景需正确转发 `JSESSIONID`。

**浏览器弹出 `/hybridaction/zybTrackerStatisticsAction` 404**
该请求由部分浏览器扩展注入，不属于项目业务路由。当前版本对 `/hybridaction/` 前缀返回 204，避免第三方统计请求触发应用 404 页面；真实未知业务路径仍返回 404。
