# 变更记录

## 2026-12-30 — 第 3 轮评审整改（业务规则、接口一致性、安全与测试）

### 业务规则

- 纳税人状态机：`TaxpayerService.validateStatusTransition` 拒绝 `DISABLED → ACTIVE`，`setStatus` 与 `update` 均校验，提示“已停用纳税人不能直接启用，请通过复核流程处理”；允许 `ACTIVE → DISABLED`。
- 申报草稿与金额校验：`DeclarationService` 抽取 `validateNonEmptyValue`/`rangeError`，草稿对非空字段校验类型、格式与范围（不强制必填）；`computeAmount` 对非法金额抛出字段级 `ValidationException`，不再静默跳过。
- 审核退回上限：`declaration_review` 新增 `reject_count INT NOT NULL DEFAULT 0`（MySQL 与 H2 schema 同步）；`DeclarationReview`、`ReviewDao`、`ReviewService` 支持累计退回次数，同一申报累计退回最多 3 次，第 4 次返回业务错误。
- 审核累计值闭环：两份 seed 显式写入 `reject_count`；新增幂等迁移脚本并接入 Docker 旧卷启动流程，历史记录按审核时间与 ID 回填累计值。

### 接口与安全

- 新增 `ErrorCode` 枚举；`AppException`/`BusinessException` 携带错误码与 HTTP 状态；登录失败返回 401 `AUTH_INVALID_CREDENTIALS`、423 `AUTH_ACCOUNT_LOCKED`、403 `AUTH_ACCOUNT_DISABLED`/`AUTH_NO_ROLE`，原有文案保持不变；`LoginAction` 设置响应状态与 `errorCode`，空账号/密码返回 400。
- 管理员重置密码二次验证：`UserService.resetPassword` 新增 `adminPassword` 校验，错误或为空时拒绝且不写审计；`UserAction`、`admin/users.jsp` 增加管理员当前密码输入框。
- 分页统一 `offset`/`limit`：Service/DAO 直接接收零基偏移并支持非整页偏移；`WebUtil` 兼容 `page`/`size`；`Page` 保存真实偏移，`pagination.jspf` 据真实偏移生成上一页/下一页。
- JSP 输出转义加固：`search.jsp`、`admin/audit-logs.jsp` 日期回显使用 `<c:out>`；`messages.jspf` 错误键在 `href`/`data-error-link` 使用 `<c:out>`；表单模板版本历史链接使用 `<c:url>`+`<c:param>`；动态字段 `for/id/name/error id` 使用 `fn:escapeXml`。

### 测试与验证

- 新增 5 个用例：TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01（新增 `UserServiceTest`），并在 SEARCH-03 增加非整页偏移断言、在 REVIEW-06 增加种子累计值断言；测试类为 10 个，`mvn clean package` 为 46/46 通过、WAR 构建成功。
- 需求、路由接口、数据库设计、9 份终态文档同步为 46/46 与第 3 轮规则；`verify-docs-consistency.ps1` 33 项通过（`46/46`、`12/12`）。
- 验证证据：`docs/测试/evidence/round3/verification-2026-12-30.txt`（Maven 46/46、分层、基线、文档一致性 33 项、原生 MySQL 8.0.46、E2E 12/12 与敏感日志检查）；闭环证据见 `docs/测试/evidence/round3/closure-2026-12-30.txt`，其中原生 MySQL 复核模拟删除 `reject_count` 后连续执行迁移两次，确认补列、历史回填和幂等性。
- 按用户要求 PPT 暂不修改，保留原版本，待三次评语逐项复核后再处理。

## 2026-12-30 — 修复旧 Docker 数据卷 500（AL-19）

- 现象：登录页/工作台 500；应用日志为旧数据卷 `tax_app` 密码与自动生成 `.env` 不一致，且旧卷缺少 `sys_user.failed_login_count`、`locked_until` 与 `tax_declaration.idx_declaration_pending_review`。
- 无损修复现有旧卷：临时 MySQL 容器挂载原卷同步账号密码为本地 `.env` 值，并补齐两列与缺失索引；不删除数据卷。
- `scripts/start-docker.ps1`：`Ensure-LocalEnv` 在缺少 `.env` 且已有 `tax-jee-mysql` 容器时沿用其数据库密码；新增 `Ensure-DatabaseSchema` 启动后幂等补齐缺失列与索引。
- 验证：`START` 流程复跑成功；`admin/Admin@123` 登录后跳转 `/dashboard.action` 返回 200；证据见 `docs/测试/evidence/cleanup/`（日志已扫描不含密码）。

## 2026-12-30 — 启动脚本自动 .env 与仓库清理（任务 6）

- `START.bat` 根因：本地 `.env` 不存在，`scripts/start-docker.ps1` 在上游直接报“缺少必填配置 MYSQL_PASSWORD”。
- `scripts/start-docker.ps1` 新增 `Ensure-LocalEnv`：缺少 `.env` 时按 `.env.docker.example` 自动生成；仅对空白的 `MYSQL_PASSWORD`、`MYSQL_ROOT_PASSWORD` 生成 32 位随机字母数字强密码，不回显、不提交，已有值不覆盖；保留必填校验。脚本保留 UTF-8 BOM 以兼容 Windows PowerShell 5 中文输出。
- `.env.docker.example`、README、DEPLOY、架构文档与缺陷回归 DEF-010 同步“首次启动自动生成 `.env`、可自定义覆盖”的说明。
- 清理：删除历史 `.work/mysql-native-*`、`.work/mysql-performance-*` 临时目录与残留临时 mysqld 进程；删除 `e2e/test-results`、多余的 `playwright-report`（如存在）与 `target/`；删除已合并的本地临时分支，保留远程 PR 分支、受保护资料、历史证据与 `.work/mysql8` 缓存；按用户要求不创建 `清理记录.md`。
- 清理后复测：`mvn -o clean package` 41/41 通过、WAR 构建成功；`verify-baseline.ps1`、`verify-layering.ps1` 通过；`verify-mysql.ps1` 在 MySQL 8.0.46 上通过（schema/seed/优先级/Integration 1/1）；`run-e2e.ps1` 12/12（2.8m，敏感日志检查通过）；`verify-docs-consistency.ps1` 33 项通过（41/41、12/12）。
- 证据：`docs/测试/evidence/cleanup/`（`startup-env-fix-2026-12-30.log` 已扫描不含密码，另有清理摘要、Maven/MySQL/E2E/文档一致性日志与 surefire 摘要）；清理结果在聊天汇报。

## 2026-12-30 — 登录失败短时锁定与安全部署边界（任务 5）

- `sys_user`（`db/schema.sql` 与 H2 测试 schema）新增 `failed_login_count INT NOT NULL DEFAULT 0`、`locked_until`；`User`/`UserDao` 增加字段映射、失败更新与成功重置。
- `AuthService.login` 对同一账号连续 5 次密码错误设置 10 分钟短时锁定；锁定期内拒绝登录并写失败审计，成功登录或锁定到期后清除；审计不含密码/token/cookie。
- `AuthServiceTest` 新增 AUTH-09（5 次错误锁定 + 审计）、AUTH-10（成功重置）、AUTH-11（到期解除）；AuthServiceTest 11/11，整体 `mvn -o clean package` 41/41 通过、WAR 构建成功。
- `verify-baseline.ps1`、`verify-layering.ps1` 通过；`verify-mysql.ps1` 在 MySQL 8.0.46 上复测 schema/seed/优先级/Integration 1/1 通过；`verify-docs-consistency.ps1` 33 项通过（41/41）。
- 安全测试报告新增 §2“已实现 vs 部署建议”及生产部署安全检查清单（HTTPS/HSTS、强密码、数据库最小权限、禁用演示账号、IP/分布式限流、第三方渗透等）；同步数据库设计、开发文档、架构文档、README、DEPLOY、测试计划、缺陷回归（DEF-024）、AI_LOG AL-17、按评语修改情况。
- 证据：`docs/测试/evidence/security/`（测试日志、登录锁定摘要、原生 MySQL 日志、截图）。

## 2026-12-30 — 文档一致性检查（任务 4）

- 新增 `scripts/verify-docs-consistency.ps1`（33 项检查）：POM 固定 Struts 6.13.0/OGNL 3.3.6、surefire 实际 38/38 与 9 份终态文档一致、test-plan 含 `Tests run: 38`、E2E 12/12、两份种子含 `TD20261003-000012` 完整审核链、README 链接与文件存在、终态文档无 Struts 6.1.0、`run-mysql-performance.ps1` 与 `verify-layering.ps1` 存在；不误报历史 33/33、9/9、30/30、36/36 条目。
- 首次实跑发现跨浏览器报告与 MySQL 原生验证文档缺少 38/38 终态说明，补齐后 33 项全部 PASS。
- README、测试计划同步脚本说明与证据路径 `docs/测试/evidence/consistency/`。

## 2026-12-30 — 注销审计与分层检查（任务 3）

- `AuthServiceTest` 新增 AUTH-07：`AuthService.logout(user, traceId)` 写入 LOGOUT 审计（operation_type、operator_id、result、summary），summary 不含密码/token/cookie；新增 AUTH-08：`logout(null, traceId)` 不写审计。
- 新增 `scripts/verify-layering.ps1`：扫描 `src/main/java/com/example/tax/action` 的 17 个文件，若出现 `Db.getConnection`、`PreparedStatement`、`java.sql.Connection`、`auditService.record` 则失败；实跑 PASSED。
- `mvn -o clean package`：38/38 通过，0 失败、0 错误、0 跳过，WAR 构建成功；`docs/测试/evidence/testing/` 与 `docs/测试/evidence/layering/` 保存日志和截图。
- 终态文档同步为 38/38：README、测试计划、安全测试报告、版本基线、缺陷回归、开发文档、AI_LOG AL-15、按评语修改情况；历史 30/30、33/33、36/36 时点记录保留。

## 2026-12-30 — 第 2 轮反馈整改

### 分层与业务一致性

- 注销审计下沉到 `AuthService.logout`，`LogoutAction` 移除直接 JDBC/`AuditService` 依赖，Action 只做流程编排。
- 活动申报重复判断覆盖 `DRAFT/PENDING_REVIEW/RETURNED/APPROVED`；撤回移除 `NOT EXISTS declaration_review` 限制；审核更新 SQL 增加 `version` 条件并由 `ReviewService` 传入当前版本。
- 测试期间默认值调整为已结束月份，新增 DECL-05（RETURNED 占活动名额）、DECL-06（曾退回申报重提后可撤回）、REVIEW-05（版本条件更新）等用例。
- `db/seed-demo.sql` 与 `seed-h2.sql` 将 `TD20261003-000012` 改为 APPROVED，补充审核记录 id 7、审计日志 id 11-14，形成提交→退回→重提→通过完整链；种子汇总为 12 张申报单、7 条审核记录、14 条审计日志。
- `StatisticsServiceTest` 口径更新为状态 2/3/1/5/1、通过率 83.3%，并保留金额 1,678,000.00。

### 浏览器矩阵与依赖

- `e2e/playwright.config.js` 增加本地 `msedge` channel，矩阵扩展为 Chromium、Firefox、WebKit、Edge × 390×844、768×900、1440×900，共 12 个项目。
- 通过 `dependencyManagement` 将 OGNL 固定到 3.3.6；OSV 重扫最终 24 个精确依赖（21 Maven + 3 npm）仅剩 Struts 6.13.0 的 GHSA-c4ww-8wjx-7f4w，OGNL 3.3.6 无命中。
- Struts 公告明确说明未使用 HTTP 方法注解的应用不受影响，源码检索确认未使用；不宣称依赖清零，也不在 Java EE 8/Tomcat 9 基线上直接跨到 Struts 7.5.0。

### 文档与报告

- `docs/设计/database-design.md` 新增 15 个外键约束清单，明确 `tax_declaration` 无 `reviewer_id`、审核人外键位于 `declaration_review.reviewer_id`，并更新种子计数与业务链。
- 测试计划、跨浏览器与响应式视口、MySQL 原生验证、安全测试、缺陷回归、版本基线、README、需求、架构与开发文档同步更新为最终依赖组合结果。
- `AI_LOG.md` 新增 AL-12，记录第 2 轮整改边界、纠正的历史条目对应关系与真实验证结果；未伪造历史 PR、Safari 结果或提交。

### 性能重跑与统计退化治理（AL-13 / AL-14）

- 2026-12-30 在当前最终基线重跑 500,000 量级 MySQL 性能基准（AL-13）：100,006 个纳税人、500,012 张申报单；待审核 P95 726.025 → 1.584 ms，全量统计中位数 3,933.281 → 13,324.216 ms，AL-04 历史数据保留。
- 统计退化治理独立实验（AL-14）：候选 A（仅忽略待审核索引）全量统计仍退化至 6,946.463 ms，已拒绝；候选 B `IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)` 使全量统计 3,103.549 → 3,086.136 ms（接近历史基线 2,940.683 ms）、待审核中位数 0.240 ms、经办员统计 2,109.432 → 1,549.101 ms，已采用。
- `StatisticsDao` 仅在 MySQL 连接上输出统计索引提示（H2 不支持该语法），`scripts/run-mysql-performance.ps1` 新增 `-StatisticsIndexHint` 参数用于复现实验。

### 验证与边界

- `mvn clean package`：36/36 通过，0 失败、0 错误、0 跳过，WAR 构建成功。
- `scripts/verify-baseline.ps1`：`Java EE 8 baseline check PASSED`。
- `scripts/verify-mysql.ps1`：MySQL 8.0.46 原生验证通过，Integration 1/1。
- `scripts/run-e2e.ps1`：`12 passed (1.7m)`，运行日志敏感值检查通过。
- AL-04 的 500,000 行 MySQL 性能基准已由 AL-13（2026-12-30）在当前最终基线重跑；真实 Safari、物理真机与正式第三方渗透测试仍未执行。

## 2026-12-28 — 课程历史缺口整改

### 统计、安全与可用性

- 新增 `StatisticsDao`，以一条 `UNION ALL` SQL 在数据库完成状态计数、非撤回金额、类型金额、主体类型金额和月度趋势聚合；Service 查询次数由 5 次降为 1 次。
- 保留管理员、审核员、分析员全量统计与经办员、只读用户本人范围；状态计数含 `WITHDRAWN`，金额分布排除 `WITHDRAWN`，月度趋势保留全部状态。
- 增加可访问错误摘要、自动聚焦、字段锚点、`aria-invalid`、`aria-describedby` 和稳定错误 ID；非法整数/金额错误值可用文本输入原样回显。
- 注册流程新增 `UserDao.addRole`，`AuthService.register` 仅插入 `VIEWER` 关联，移除新用户无意义的角色删除步骤，避免扩大锁范围。
- 审核退回意见改为服务端必填校验，并在错误页保留原输入。

### 依赖与测试基础设施

- 核心依赖升级为 Struts 6.13.0、MySQL Connector/J 8.2.0，并将 `protobuf-java` 固定到 3.25.5；仍保持 Java 11、`javax.servlet`、Tomcat 9 的 Java EE 8 边界。
- 新增 Maven `mysql-it` profile、`MySqlIntegrationIT`、配置探针与 `scripts/verify-mysql.ps1`。
- 新增 Playwright 1.66.1 三浏览器 × 三视口回归和隔离 MySQL/Tomcat 执行脚本。
- 新增可重复 MySQL 性能脚本；最终仅保留待审核复合索引 `idx_declaration_pending_review (deleted, status, submitted_at, id)`，其他无收益或退化候选索引已撤销。

### 文档与报告

- 新增 MySQL 性能、MySQL 原生验证、跨浏览器与响应式视口、安全测试报告。
- README、需求、架构、数据库设计和开发文档补充统计聚合、错误摘要、原生 MySQL、性能取舍和浏览器证据，并保留物理真机、真实 Safari、正式第三方渗透及真实税务接口限制。
- AI_LOG 仅记录实际开发环节中的 Codex 使用，不记录课程规范核对、仓库整理和提交前验证。

### 验证与边界

- Playwright 九项目完整矩阵通过：9 passed，0 failed。
- 原生 MySQL 8.0.46 验证通过：schema/seed、配置文件、`TAX_DB_*`、JVM 优先级和真实集成查询。
- 性能基准：100,006 个纳税人、500,012 张申报单；待审核列表明显改善，但全量统计查询退化，报告保留真实结果。
- OSV 首次扫描发现 22 个 Maven 漏洞记录；完成依赖升级。最终依赖组合后续重新执行 `mvn clean package`，33/33 Java 测试通过并成功构建 WAR；`verify-baseline.ps1` 通过。最终组合的原生 MySQL、浏览器矩阵和 OSV 重扫仍未执行，不把旧结果冒充这三项复测（以上为 2026-12-28 时点状态；2026-12-30 复测结果见顶部新章节）。

## V1.4 - 2026-11-10

### 课程技术基线统一

- 本地注册的 `/hello` Servlet 已加入传统项目，用于实验一生命周期和中文响应验证。
- Struts 控制层固定为 2.5.33，Servlet/JSP API 固定为 Java EE 8 的 `javax.servlet` 体系。
- Docker 构建与运行 JDK 固定为 Eclipse Temurin 11，Tomcat 固定为 9.0.123，MySQL 固定为 8.0.46。
- 新增 `scripts/verify-baseline.ps1`，自动检查 WAR 打包、JDK、Tomcat、MySQL、`javax.servlet` 和运行依赖。
- 新增 `docs/设计/version-baseline.md`，记录最终版本基线与验证命令。
- 课程仓库只发布传统 Java EE 8 项目，不再发布 Spring Boot 3 / Vue 3 实现。
- AuthFilter 对浏览器扩展注入的 `/hybridaction/` 统计请求返回 204，避免误触发业务 404 页面。

### 验证

- `mvn clean test`：30 个测试全部通过。
- `mvn clean package`：WAR 构建成功。
- 本地 Tomcat 9.0.123 部署后，`/hello?name=吴学孟` 返回 HTTP 200。

## V1.3 — 2026-11-03

### 登录页自助注册

- 登录页新增“注册账号”页签，与“账号登录”“角色说明”在桌面和移动端保持同一行等宽对齐。
- 移除登录按钮下方的重复注册提示，注册入口只保留在页签栏。
- 新增 `RegisterAction`、`/auth/register.action` 和公开注册白名单。
- 注册采用服务端账号格式、密码强度、确认密码和重复账号校验。
- 注册事务创建用户并固定分配 `VIEWER` 只读角色，禁止客户端指定高权限角色。
- 注册成功后返回登录页并预填新账号。

### 验证

- 后端测试增至 30 个，全部通过。
- 登录页桌面与手机尺寸视觉检查通过，无横向溢出。
- 重新生成登录、注册、工作台、申报、审核、纳税人、统计和查询等最新运行截图。
- README 第一行使用大号加粗标题突出部署文档入口，并直接展示最新登录与工作台截图。

## V1.2 — 2026-11-02

### Struts 迁移

- Web 入口由 14 个 `HttpServlet` 迁移为 14 个 Struts Action，保留 Service/DAO/JSP 分层。
- 新增 `BaseAction`、`struts.xml`，按 `/auth`、`/declarations`、`/admin/users` 等命名空间配置 Action 和 JSP Result。
- 业务入口统一为 `.action`，同步更新 JSP 链接、表单、分页与内部 PRG 重定向。
- 保持 Servlet 4.0 / JSP 2.3 / JDBC / MySQL 传统技术栈，固定使用 `javax.servlet`，不升级 Struts 7 或 Tomcat 10+。
- 禁止动态方法调用和静态方法访问，并防止客户端参数覆盖 Struts 路由 `operation`。

### Docker 一键启动

- 新增 `Dockerfile`、`compose.yaml`、`.env.docker.example`。
- 新增 `START.bat`、`docker-start.bat`、`docker-stop.bat`、`docker-logs.bat` 与 PowerShell 启动脚本。
- Docker 默认入口为 <http://localhost:18082>。
- MySQL 首次启动自动导入 schema 与演示数据，数据库使用命名卷持久化。
- Docker 构建使用 Maven cache mount；应用使用 Tomcat 9.0.123，健康检查覆盖 Struts 登录页。

### 验证

- `mvn test`：28 个测试全部通过。
- Docker MySQL 8 实库初始化成功，Tomcat 9 / Struts 登录与五个角色入口正常。
- 管理员、经办人、审核员、分析师、只读用户共 23 个页面场景返回 200；CSV 导出正常。
- 容器重启后登录页恢复；客户端 `operation` 参数无法覆盖服务端 Struts 路由。
- Maven 运行依赖中不存在 Jakarta Servlet/JSP API，源码与容器均使用 `javax.servlet`。

## V1.1 — 2026-11-01

### UI 改造

- 按 Ant Design Pro Analysis Dashboard 参考图重构统一后台布局：白色顶栏、浅色侧栏、浅灰内容区和白色业务面板。
- Dashboard 调整为四列核心指标、可切换数量/金额趋势、真实类型金额排名、最近申报与状态环图。
- 统一业务列表、筛选区、表单、详情摘要、流程时间线、分页、状态标签和错误页的视觉规范。
- 侧栏支持分组展开/收起；移动端支持遮罩抽屉和 Esc 关闭。
- 登录页按参考 JSP 的左右分栏与页签风格重构，并增加五个角色的测试账号一键登录区。
- 新增本地登录插画与 favicon，不引入额外第三方资源。
- 增加 UI 改造记录与真实前后对比截图，见 `docs/设计/ui-redesign-v1.1.md` 和 `docs/设计/ui-before-after/`。

## V1.0 — 2026-10-29

### 新增

- 完成传统 Java EE 版税务业务管理系统九大模块：
  - 工作台（KPI、趋势、状态分布、类型金额、最近申报）
  - 用户 / 角色 / 权限管理
  - 纳税人档案
  - 申报类型
  - 表单模板、动态字段、预览、版本管理
  - 申报草稿 / 提交 / 撤回 / 退回重提
  - 审核通过 / 退回 / 审核历史
  - 统计分析（6/12 个月趋势、状态、类型、主体类型）
  - 综合查询、CSV 导出、操作审计、数据字典、个人中心
- 建立 `db/schema.sql`（13 张表）与 `db/seed-demo.sql`（虚构演示数据）。
- 建立 JUnit 5 + H2（MySQL 模式）测试体系，共 9 个测试类、28 个用例。
- 增加登录、权限、CSRF、会话轮换、BCrypt、审计脱敏等安全控制。
- 增加 CSV 导出公式注入防护与 5000 行上限。
- 增加 Tomcat 9 部署验证与 11 张界面截图（`docs/设计/screenshots/`）。
- 增加开发文档、UI 调研、数据库设计、路由清单、测试计划、README。

### 修复

- 修复 JSP 静态包含片段（`footer.jspf`、`sidebar.jspf`、`topbar.jspf`、`messages.jspf`、`pagination.jspf`）未声明 `pageEncoding` 导致的中文二次编码乱码。
- 修复仪表盘与统计页未加载 `chart.umd.min.js` 导致图表空白。
- 为侧边栏当前菜单补充 `aria-current` 属性。
- 修正角色权限编辑页缺少权限分组名称的问题（`sys_permission.group_name` 及 DAO 映射）。
- 修正 `CsvUtil.escape` 可见性，便于单元测试直接验证转义规则。
- 修复 `fmt:formatNumber` 在请求缺少 `Accept-Language` 时退回原始数值、丢失千分位的问题：在 `head.jspf` 固定格式化区域为 `zh_CN`。
- 统计按数据范围过滤：经办人/只读用户只统计本人创建的申报，分析师/审核员/管理员统计全量，并新增 STAT-02 覆盖。
- 退出登录的 GET 请求改为仅重定向，不销毁会话，确保 GET 不产生状态变更。
- 测试用例期间范围调整为已结束月份，避免“期间结束日期晚于今天”的校验失败。

### 验证

- `mvn clean test`：28 个测试全部通过，0 失败、0 错误、0 跳过。
- `mvn clean package`：生成 `target/tax-business-system.war`。
- Tomcat 9.0.123 实际部署：登录、工作台、申报、审核、统计、查询、系统管理页面均返回预期状态码；越权 403；CSRF 缺失 403；SQL 注入登录失败。
- 使用 Chromium headless 完成 1440px 视口截图，图表与中文渲染正常。

### 已知限制

- 本地非 Docker 模式需要自行提供 MySQL 8 账号；Docker 模式自动初始化 MySQL 8.0.46。
- 未做多浏览器、移动端真机、性能压测与专业渗透测试。
- 未接入真实税务接口、邮件或短信服务。
- 错误摘要暂未实现 GOV.UK 式的字段锚点跳转与自动聚焦，仅提供顶部提示与字段内联错误。
