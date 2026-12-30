# 安全测试报告

- 整理日期：2026-12-30
- 范围：本地隔离课程演示实例、源码人工检查、Maven/npm 依赖漏洞查询
- 数据边界：只使用仓库内虚构演示账号和虚构业务数据，不连接真实税务机关或外部业务目标
- 结论：已修复的 Web 安全控制具有代码与自动化证据；最终依赖组合已通过 36 项 Java 测试、WAR 构建、Java EE 8 基线检查、原生 MySQL 验证和 12 项浏览器矩阵。OSV 对 24 个精确依赖重扫后仅剩 1 条 Struts 6.13.0 公告（GHSA-c4ww-8wjx-7f4w）；公告明确说明未使用 HTTP 方法注解的应用不受影响，源码检索确认项目未使用相关注解，因此保留为依赖扫描记录与适用性边界，不能宣称“扫描零记录”。

## 1. 手工与浏览器安全验证

| 检查项 | 操作 | 实际结果 |
| --- | --- | --- |
| 会话固定防护 | 登录前后读取同一 Cookie 容器中的 `JSESSIONID` | 登录后 ID 发生变化，通过 |
| 停用账号 | 使用 `disabled1` 正确密码登录 | 登录被拒绝并提示账号状态，通过 |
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

## 2. 依赖扫描

### 2.1 扫描方法与范围

- Maven 运行时依赖：先通过 `mvn dependency:list -DincludeScope=runtime` 解析精确版本；
- npm 依赖：从 `e2e/package-lock.json` 读取锁定版本；
- 漏洞数据源：OSV 官方 `POST https://api.osv.dev/v1/querybatch`；
- 首次扫描包数：18 个 Maven 运行时依赖、3 个锁定 npm 包；
- 最终重扫包数（2026-12-30）：24 个精确依赖，其中 21 个 Maven 运行时依赖、3 个锁定 npm 包；
- `npm audit` 曾按官方 registry 单次执行，但连接被重置，因此不把该项记为通过；npm 依赖结果来自同一批 OSV 精确版本查询。

### 2.2 首次真实发现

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

### 2.3 整改

`pom.xml` 已完成以下真实版本调整：

1. `struts2-core` 从 2.5.33 升至 6.13.0。该版本仍使用 `javax.servlet` 并保持 Java 8 字节码，因此可在 Java 11/Tomcat 9 的 Java EE 8 边界内工作；同时带入修复版本的 Freemarker、Commons FileUpload/IO/Lang 等传递依赖。
2. `mysql-connector-j` 从 8.0.33 升至 8.2.0。
3. 通过 `dependencyManagement` 将 `protobuf-java` 固定至 3.25.5，解决 MySQL Connector/J 传递依赖中的旧版本 High 风险。
4. 第 2 轮通过 `dependencyManagement` 将 `ognl` 固定至 3.3.6。升级 Struts 后首次重扫曾发现解析到 OGNL 3.3.5 的 Moderate 公告 GHSA-crwc-vw2r-qr6m；固定到 3.3.6 后最终 OSV 重扫不再命中 OGNL。

最终依赖组合的验证结果：

- `mvn clean package`：38/38 项 Java 测试通过，0 失败、0 错误、0 跳过，WAR 构建成功（含 AUTH-07/AUTH-08 注销审计用例）；
- `scripts/verify-baseline.ps1`：`Java EE 8 baseline check PASSED`；
- `scripts/verify-layering.ps1`：`Layering check PASSED.`（17 个 Action 文件无直接 JDBC/AuditService 记录调用）；
- `scripts/verify-mysql.ps1`：`Native MySQL 8 verification PASSED`（MySQL 8.0.46，Integration 1/1）；
- `scripts/run-e2e.ps1`：Chromium/Firefox/WebKit/Edge × 三视口，`12 passed (1.7m)`，运行日志敏感值检查通过。

### 2.4 最终 OSV 重扫结果与剩余风险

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

## 3. 仍建议的安全工作

1. 持续跟踪 Struts 6.x 安全公告；若需升级到 7.5.0，先完成 Jakarta/Tomcat 10+ 迁移评估与全量回归，不在当前 Java EE 8 基线上直接替换。
2. 正式部署前增加登录失败频率限制、HTTPS/HSTS、密钥管理、最小权限数据库账号和第三方渗透测试。
3. 移除或轮换全部课程演示账号。
4. 若未来调整 OGNL 版本，继续按精确版本重跑 JUnit、原生 MySQL、浏览器矩阵和 OSV 查询。
