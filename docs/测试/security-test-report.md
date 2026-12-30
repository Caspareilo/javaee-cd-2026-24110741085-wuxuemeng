# 安全测试报告

- 整理日期：2026-12-30
- 范围：本地隔离课程演示实例、源码人工检查、Maven/npm 依赖漏洞查询
- 数据边界：只使用仓库内虚构演示账号和虚构业务数据，不连接真实税务机关或外部业务目标
- 结论：已修复的 Web 安全控制具有代码与自动化证据；2026-12-30 任务 5 新增单账号登录失败 5 次/10 分钟短时锁定（数据库字段 + 失败审计）后，最终依赖组合已通过 46 项 Java 测试（含第 3 轮登录错误码、管理员重置密码二次验证与 JSP 输出转义加固）、WAR 构建、Java EE 8 基线检查、原生 MySQL 验证和 12 项浏览器矩阵。OSV 对 24 个精确依赖重扫后仅剩 1 条 Struts 6.13.0 公告（GHSA-c4ww-8wjx-7f4w）；公告明确说明未使用 HTTP 方法注解的应用不受影响，源码检索确认项目未使用相关注解，因此保留为依赖扫描记录与适用性边界，不能宣称“扫描零记录”。本地演示环境的“已实现控制”与生产部署建议分界见 §2，未执行真实 Safari、物理真机或第三方渗透测试。

## 1. 手工与浏览器安全验证

| 检查项 | 操作 | 实际结果 |
| --- | --- | --- |
| 会话固定防护 | 登录前后读取同一 Cookie 容器中的 `JSESSIONID` | 登录后 ID 发生变化，通过 |
| 停用账号 | 使用 `disabled1` 正确密码登录 | 登录被拒绝并提示账号状态，通过 |
| 登录失败短时锁定 | 对同一账号连续 5 次错误密码后再尝试正确密码 | 第 6 次提示“登录失败次数过多，请稍后再试”；`failed_login_count=5` 且 `locked_until` 非空；5 条密码错误审计和 1 条账号锁定审计均不含密码，通过（AUTH-09） |
| 登录失败重置/到期 | 4 次错误后正确登录；锁定到期后正确登录 | 登录成功且 `failed_login_count=0`、`locked_until IS NULL`，通过（AUTH-10、AUTH-11） |
| URL 越权 | 只读注册用户访问 `/admin/users.action` | 返回 403，通过 |
| 审核越权 | 管理员默认无 `review:manage`；Service 再次校验 | 权限由角色权限表和 Service 双层约束 |
| 自审 | 创建人与审核人相同 | Service 拒绝，通过 |
| 会话退出 | 使用顶栏 POST 表单退出 | 需要 CSRF Token 并销毁会话，通过 |
| 注销审计分层 | 退出流程 | `LogoutAction` 调用 `AuthService.logout`，由 Service 写 LOGOUT 审计，不再在 Action 直接使用 JDBC |
| CSRF | 已登录用户不携带 Token POST `/search/export.action` | 返回 403，通过 |
| SQL 注入特征 | 综合查询关键字提交 `' OR 1=1 --` | 页面不出现 SQL 异常，查询由 PreparedStatement 执行 |
| XSS | 纳税人名称包含 `<img src=x onerror=...>` | 输出被转义，不产生 `img` 元素且脚本未执行 |
| CSV BOM | 导出受控申报查询 | 文件前 3 字节为 UTF-8 BOM，通过 |
| CSV 公式注入 | `CsvUtil` 对 `= + - @` 前缀加单引号 | 单元测试覆盖，通过 |
| 错误页 | 403、404、500 统一错误视图 | 不返回堆栈、SQL 或服务器绝对路径 |
| 运行日志 | 隔离 E2E 结束后检查 Tomcat/MySQL 日志 | 2026-12-30 12 项矩阵后敏感值检查通过 |

这些检查通过 Playwright 端到端用例和现有 JUnit 用例实现。权限和 CSRF 不是只在前端隐藏按钮，而是在 Filter 与 Service 中执行服务端校验。

## 2. 安全控制分层：已实现 vs 部署建议

### 2.1 已实现（有代码或自动化证据）

| 控制项 | 实现 | 证据/边界 |
| --- | --- | --- |
| 密码存储 | BCrypt cost 10，仅存 `password_hash` | 种子、注册与改密流程；不落明文 |
| 登录失败短时锁定 | `sys_user.failed_login_count`、`locked_until`；连续 5 次密码错误锁定 10 分钟；锁定期内拒绝登录并写失败审计；成功登录或到期清除 | `AuthService`、`UserDao`、`schema.sql`、`schema-h2.sql`；AUTH-09/10/11 通过；仅单账号数据库机制 |
| 账号枚举与停用 | 未知账号/错误密码统一“账号或密码错误”；停用账号拒绝并审计 | AUTH-02/03/04 |
| 会话固定防护 | 登录成功后 `changeSessionId()`；退出使用 POST + CSRF 后 `invalidate()` | E2E 会话/退出用例；GET 退出不变更状态 |
| 权限控制 | `AuthFilter` URL 粗过滤 + Service 业务校验；自审拒绝；ADMIN 默认无 `review:manage` | PERM-01~04、REVIEW 用例与 E2E |
| CSRF | Session Token，POST 常量时间比较，缺失/错误 403 | E2E 与自动化检查 |
| SQL 注入 | PreparedStatement 绑定参数，动态条件使用固定片段 | Search/DAO 用例与 E2E 注入特征 |
| XSS/响应头 | JSTL/`<c:out>` 转义；CSP、`X-Content-Type-Options`、`X-Frame-Options`、`Referrer-Policy` | E2E XSS 与 `EncodingFilter` |
| 审计脱敏 | 记录操作类型、对象、结果、追踪号；不写密码、Cookie、Session ID、CSRF Token、完整敏感表单 | `AuditServiceTest`、AUTH-07/09 |
| CSV 导出 | UTF-8 BOM；`= + - @` 前缀加单引号；限制 5000 行 | `CsvUtilTest`、E2E |
| 错误脱敏 | 403/404/500 统一视图，不返回堆栈、SQL、绝对路径 | 错误页检查 |

### 2.2 部署建议（未在本地隔离实例中验证为生产配置）

以下项目是正式部署前应完成的加固清单，**不是本仓库本地演示环境已经实现的证据**：

- [ ] **HTTPS 与 HSTS**：仅在反向代理/Tomcat 终止 TLS，启用 HTTPS，对正式域名返回 `Strict-Transport-Security`；会话 Cookie 设置 `Secure`、`HttpOnly`、`SameSite`。
- [ ] **强密码与账号生命周期**：强制高熵口令与定期轮换；首次登录改密；禁用默认/演示账号；删除登录页测试账号快捷登录区（`admin`、`clerk1`、`reviewer1`、`analyst1`、`viewer1`、`disabled1` 不得保留默认口令）。
- [ ] **数据库最小权限**：应用使用独立账号，仅授予业务库 `SELECT, INSERT, UPDATE, DELETE`；不使用 root，不授予 DDL/全局权限；限制来源地址；启用数据库 TLS 并按密钥管理轮换密码。
- [ ] **应用层限流补充**：当前仅单账号 5 次/10 分钟短时锁定；生产应在反向代理/WAF 增加 IP、设备与分布式速率限制、告警与封禁策略，并评估验证码/MFA；本应用未实现验证码、管理员解锁页面或分布式令牌桶。
- [ ] **删除演示数据与测试入口**：清理虚构演示账号和演示业务数据，关闭或移除仅用于课程演示的快捷登录/初始化入口；`db/seed-demo.sql` 不导入生产库。
- [ ] **安全日志与监控**：集中收集登录失败、锁定、权限拒绝、审计日志；设置告警与保留策略；日志中不得写入密码、Cookie、Session ID、令牌或完整敏感表单。
- [ ] **网络与主机加固**：数据库不对公网暴露；Tomcat 管理端口/管理应用不对外；最小化容器与主机权限；及时修补 JDK/Tomcat/MySQL/Struts 安全公告。
- [ ] **备份与恢复**：加密备份数据库并定期演练恢复；验证备份访问控制与保留周期。
- [ ] **上线前安全测试**：执行第三方渗透测试、漏洞扫描与配置核查；本仓库未执行正式第三方渗透测试，不能把自动化用例和 OSV 查询表述为渗透认证。

## 3. 依赖扫描

### 3.1 扫描方法与范围

- Maven 运行时依赖：先通过 `mvn dependency:list -DincludeScope=runtime` 解析精确版本；
- npm 依赖：从 `e2e/package-lock.json` 读取锁定版本；
- 漏洞数据源：OSV 官方 `POST https://api.osv.dev/v1/querybatch`；
- 首次扫描包数：18 个 Maven 运行时依赖、3 个锁定 npm 包；
- 最终重扫包数（2026-12-30）：24 个精确依赖，其中 21 个 Maven 运行时依赖、3 个锁定 npm 包；
- `npm audit` 曾按官方 registry 单次执行，但连接被重置，因此不把该项记为通过；npm 依赖结果来自同一批 OSV 精确版本查询。

### 3.2 首次真实发现

首次 OSV 查询发现 22 个漏洞记录，集中在 8 个 Maven 依赖；3 个 npm 包未返回漏洞记录。按 OSV/GHSA 数据库严重度汇总为：

| 严重度 | 数量 |
| --- | ---: |
| Critical | 4 |
| High | 14 |
| Moderate | 4 |
| 合计 | 22 |

主要受影响组件包括：

- Apache Struts 2.5.33：13 项，其中含 Critical 与 High；
- Freemarker 2.3.31；
- OGNL 3.1.29；
- Commons FileUpload 1.4；
- Commons IO 2.6；
- Commons Lang 3.8.1；
- MySQL Connector/J 8.0.33；
- Protobuf Java 3.21.9。

### 3.3 整改

`pom.xml` 已完成以下真实版本调整：

1. `struts2-core` 从 2.5.33 升至 6.13.0。该版本仍使用 `javax.servlet` 并保持 Java 8 字节码，因此可在 Java 11/Tomcat 9 的 Java EE 8 边界内工作；同时带入修复版本的 Freemarker、Commons FileUpload/IO/Lang 等传递依赖。
2. `mysql-connector-j` 从 8.0.33 升至 8.2.0。
3. 通过 `dependencyManagement` 将 `protobuf-java` 固定至 3.25.5，解决 MySQL Connector/J 传递依赖中的旧版本 High 风险。
4. 第 2 轮通过 `dependencyManagement` 将 `ognl` 固定至 3.3.6。升级 Struts 后首次重扫曾发现解析到 OGNL 3.3.5 的 Moderate 公告 GHSA-crwc-vw2r-qr6m；固定到 3.3.6 后最终 OSV 重扫不再命中 OGNL。

最终依赖组合的验证结果：

- `mvn clean package`：46/46 项 Java 测试通过，0 失败、0 错误、0 跳过，WAR 构建成功（含 AUTH-07/AUTH-08 注销审计、AUTH-09/10/11 登录失败短时锁定、AUTH-12 登录错误码/HTTP 状态、USER-01 管理员重置密码二次验证）；
- `scripts/verify-baseline.ps1`：`Java EE 8 baseline check PASSED`；
- `scripts/verify-layering.ps1`：`Layering check PASSED.`（17 个 Action 文件无直接 JDBC/AuditService 记录调用）；
- `scripts/verify-mysql.ps1`：任务 5 增加登录锁定字段后复测 `Native MySQL 8 verification PASSED`（MySQL 8.0.46，schema/seed/配置优先级通过，Integration 1/1）；
- `scripts/run-e2e.ps1`：Chromium/Firefox/WebKit/Edge × 三视口，历史复测 `12 passed (1.7m)`；任务 5 登录锁定字段与流程变更后再次复测 `12 passed (3.5m)`，`Cross-browser E2E matrix PASSED.`、`Runtime log sensitive-value check PASSED.`。
- 任务 5 证据：`docs/测试/evidence/security/mvn-41-tests-2026-12-30.log`、`login-lockout-summary-2026-12-30.txt`、`verify-mysql-2026-12-30.log`、`e2e-after-lockout-2026-12-30.log`、`docs-consistency-2026-12-30.txt`、`01-login-lockout-41-tests.png`。

### 3.4 最终 OSV 重扫结果与剩余风险

2026-12-30 对最终依赖组合重扫 24 个精确依赖，结果：

```text
Queried: 24 (Maven 21, npm 3)
Packages with vulnerabilities: 1
Maven org.apache.struts:struts2-core@6.13.0 => GHSA-c4ww-8wjx-7f4w
```

- 公告：`GHSA-c4ww-8wjx-7f4w`（Critical），标题为 “Apache Struts: HTTP method restriction on action's default method not enforced”。
- 影响范围：OSV 记录为 6.2.0 至 6.13.0、7.0.0 至 7.4.0；修复版本为 7.5.0，6.x 维护线不包含该修复。
- 适用性判断：公告正文说明，使用 `@HttpPost` 等方法级 HTTP 方法注解且未在 action 映射中显式命名方法时，限制可能不生效；**不使用这些注解的应用不受影响**。对 `src/main/java`、`src/main/resources` 检索未发现 `@HttpPost`、`@HttpGet`、`@HttpPut`、`@HttpDelete`、`@HttpPatch`、`AllowedMethods` 等用法。
- 技术基线边界：7.5.0 属于 Jakarta 体系，升级会跳出当前 Java EE 8 / `javax.servlet` / Tomcat 9 基线；在保持课程技术栈的前提下，本轮不静默跨大版本升级，保留该公告作为依赖扫描记录和后续迁移评估项。
- 不能根据“已升至较新版本”推断最终依赖集合为零漏洞；也不能把上述适用性分析表述为正式安全认证。
- 未执行正式第三方渗透测试，未对公网环境、真实身份、真实税务接口或高并发基础设施进行评估。

## 4. 仍建议的安全工作

1. 持续跟踪 Struts 6.x 安全公告；若需升级到 7.5.0，先完成 Jakarta/Tomcat 10+ 迁移评估与全量回归，不在当前 Java EE 8 基线上直接替换。
2. 正式部署前按 §2.2 清单完成 HTTPS/HSTS、会话 Cookie Secure、强密码与演示账号移除、数据库最小权限、密钥管理和第三方渗透测试；应用内已实现单账号登录失败短时锁定，仍需在网关/WAF 层补充 IP/分布式限流。
3. 移除或轮换全部课程演示账号、删除登录页测试账号快捷入口，且不将 `db/seed-demo.sql` 导入生产库。
4. 若未来调整 OGNL 版本，继续按精确版本重跑 JUnit、原生 MySQL、浏览器矩阵和 OSV 查询。
