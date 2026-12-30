# 测试计划与执行结果（V1.0 历史基线与 2026-12-30 整改增量）

- 文档版本：V1.3 增量修订
- 初始测试日期：2026-10-29；整改验证日期：2026-12-28；第 2 轮反馈验证日期：2026-12-30；第 3 轮反馈验证日期：2026-12-30
- 测试负责人：项目开发者
- 结论：历史 Java 自动化基线为 30/30；第 2 轮反馈修复后为 36/36；任务 3 新增 AUTH-07/AUTH-08 注销审计用例后为 38/38 通过；任务 5 新增 AUTH-09/AUTH-10/AUTH-11 登录失败短时锁定用例后为 41/41；第 3 轮新增 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01 后，执行 `mvn clean package` 为 46/46 通过并生成 WAR，`scripts/verify-layering.ps1` 与 `scripts/verify-mysql.ps1` 均通过。原生 MySQL 8.0.46 校验和 12 项 Playwright 矩阵（Chromium/Firefox/WebKit/Edge × 三视口）均已在最终依赖组合上重新通过；大数据量性能基准已于 2026-12-30 在当前最终基线重跑（AL-13）：100,006 个纳税人、500,012 张申报单；待审核 P95 726.025 → 1.584 ms，全量统计中位数 3,933.281 → 13,324.216 ms。同日治理实验（AL-14）采用 MySQL 统计查询索引提示后：待审核中位数 0.240 ms，全量统计中位数 3,086.136 ms（接近历史基线 2,940.683 ms），经办员统计 1,549.101 ms，退化已缓解；历史退化记录与单机边界保留。OSV 重扫 24 个精确依赖后仅剩 1 条 Struts 公告，按公告适用条件确认项目未使用相关 HTTP 方法注解。

## 0. 2026-12-30 第 2 轮反馈增量证据

以下增量优先于后文 V1.0 历史描述：

| 验证 | 真实结果 | 证据 |
| --- | --- | --- |
| 分层与审计统一 | `LogoutAction` 不再直接使用 JDBC/AuditService，改调 `AuthService.logout`；Action 包无 JDBC 连接代码，业务审计均由 Service 写入 | `AuthService`、`LogoutAction`、源码检索 |
| 申报状态机边界 | 活动重复判断覆盖 `DRAFT/PENDING_REVIEW/RETURNED/APPROVED`；曾退回的申报重新提交后仍可撤回；审核更新加入 `version` 条件 | `DeclarationDao`、`DeclarationServiceTest` DECL-05/06、`ReviewServiceTest` REVIEW-05 |
| 演示数据链 | 12 张申报单、7 条审核记录、14 条审计日志；`TD20261003-000012` 包含提交→退回→重新提交→审核通过链 | `db/seed-demo.sql`、`seed-h2.sql`、数据库设计 §7 |
| 登录失败短时锁定 | `sys_user` 增加 `failed_login_count`、`locked_until`；同一账号连续 5 次密码错误锁定 10 分钟，成功登录或锁定到期后清除；锁定期内写失败审计且不含密码 | `db/schema.sql`、`schema-h2.sql`、`AuthService`、`UserDao`、`AuthServiceTest` AUTH-09/10/11、`docs/测试/evidence/security/` |
| 原生 MySQL | 最终依赖组合下 MySQL 8.0.46 的 schema、seed、旧库 `reject_count` 迁移与累计值回填、`db.properties`、`TAX_DB_*`、JVM 优先级和集成查询通过 | [MySQL 原生验证报告](mysql-native-verification.md) |
| MySQL 性能 | 2026-12-30 最终基线重跑（AL-13）：待审核 P95 726.025 → 1.584 ms；全量统计中位数 3,933.281 → 13,324.216 ms。同日治理实验（AL-14，MySQL 统计查询索引提示）：待审核中位数 0.240 ms，全量统计 3,086.136 ms（接近历史基线 2,940.683 ms），经办员统计 1,549.101 ms | [MySQL 性能报告](mysql-performance-report.md)、`docs/测试/evidence/mysql-performance/` |
| 跨浏览器 | Playwright 1.66.1，Chromium/Firefox/WebKit/Edge（`msedge`）× 390×844、768×900、1440×900，12/12 通过 | [跨浏览器与响应式视口报告](cross-browser-mobile-report.md) |
| 依赖安全 | OSV 重扫最终 24 个精确依赖（21 Maven + 3 npm）：OGNL 固定 3.3.6 后仅剩 Struts 6.13.0 公告；公告声明未使用 HTTP 方法注解的应用不受影响，源码无此类注解 | [安全测试报告](security-test-report.md) |
| 最终 Java 回归 | 2026-12-30 执行 `mvn clean package`：46/46 通过，WAR 构建成功；`verify-baseline.ps1`、`verify-layering.ps1` 与原生 MySQL schema 复测通过（第 3 轮增补 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01） | `target/surefire-reports/*.txt`、`target/tax-business-system.war`、`docs/测试/evidence/testing/`、`docs/测试/evidence/layering/` |
| 文档一致性 | 2026-12-30 执行 `scripts/verify-docs-consistency.ps1`：33 项全部 PASS（POM Struts 6.13.0/OGNL 3.3.6、surefire 46/46、E2E 12/12、两份种子完整审核链、README 链接、无错误 Struts 旧版本号、性能脚本存在） | `docs/测试/evidence/consistency/` |
| 第 3 轮业务规则 | 停用纳税人不能直接启用（TAX-04）；草稿与金额非法输入返回字段级错误（DECL-07）；同一申报最多退回 3 次且种子累计值正确（REVIEW-06）；登录失败返回 401/423/403 与错误码（AUTH-12）；管理员重置密码需二次验证当前密码（USER-01）；真实零基偏移（SEARCH-03） | `TaxpayerService`、`DeclarationService`、`ReviewService`、`AuthService`、`UserService`、`Page`、`ErrorCode`、相应测试 |

证据边界：WebKit 是 Safari 兼容引擎，不等同于 macOS 真实 Safari；三个视口不等同于物理真机。性能数据来自 2026-12-30 当前最终基线的重跑（AL-13），重新生成 100,006 个纳税人、500,012 张申报单数据，并与 AL-04 历史时点结果分开记录。OSV 剩余 Struts 公告未通过升级消除（6.x 无修复版，修复版 7.5.0 需升级到 Jakarta 体系），按公告说明不适用于当前未使用 HTTP 方法注解的代码，但保留为依赖扫描记录。

## 1. 测试目标

1. 验证登录、角色权限、CSRF、会话失效等安全边界。
2. 验证申报草稿、提交、撤回、退回重提的状态机与重复申报约束。
3. 验证审核通过/退回、审核意见必填、自审拦截、并发冲突。
4. 验证统计口径、组合查询、CSV 导出与公式注入防护。
5. 验证审计日志不泄露密码、Cookie、Session ID 等敏感信息。
6. 验证 WAR 能在 Tomcat 9（`javax.servlet`）实际启动，JSP 正常编译与渲染。

## 2. 测试环境

| 项目 | 实际值 |
| --- | --- |
| 操作系统 | Windows 11 Home China 10.0.26200 |
| JDK | 11（Docker 构建与运行）；`maven.compiler.release=11` |
| Maven | 3.9.14 |
| 构建产物 | `target/tax-business-system.war`（约 5.0 MB） |
| 应用服务器 | Apache Tomcat 9.0.123 |
| 生产数据库 | MySQL 8.0.46（Docker Compose） |
| 自动化测试数据库 | H2 2.2.224，`MODE=MySQL;DATABASE_TO_LOWER=TRUE`，每个测试新建内存库 |
| 浏览器 | Playwright 1.66.1，Chromium、Firefox、WebKit、Edge（本地 `msedge` channel）× 390×844、768×900、1440×900 |
| 端口 | Tomcat 验证实例 18080（避免与本机 8080 冲突） |

说明：H2 仅用于测试和本机部署验证，生产脚本仍是 MySQL 8 语法。H2 脚本把 `JSON` 列映射为 `TEXT`，DAO 使用字符串绑定，因此业务代码无需分叉。

## 3. 测试策略

| 层级 | 方法 | 覆盖 |
| --- | --- | --- |
| 单元/服务集成 | JUnit 5 + H2 内存库，每个测试重建 schema + seed | Service、DAO、权限、事务、审计 |
| 页面/路由 | curl 携带真实会话 Cookie，检查状态码与页面标记 | 登录、权限、CSRF、PRG、404/403 |
| 浏览器 | Playwright 1.66.1，4 引擎 × 3 视口，隔离 MySQL/Tomcat | 页面渲染、图表、表单、响应式与安全回归 |
| 部署 | Tomcat 9.0.123 + WAR 实际启动 | JSP 编译、静态资源、启动日志 |
| 手工安全 | SQL 注入登录、停用账号、GET 退出、缺少 CSRF | 关键安全路径 |

## 4. 自动化测试结果

执行命令（最终依赖组合）：

```bash
mvn clean package
```

实际结果（Surefire 报告）：

```text
Tests run: 46, Failures: 0, Errors: 0, Skipped: 0
```

历史 V1.0 基线为 30/30；第 2 轮新增 DECL-05、DECL-06、REVIEW-05 等用例后为 36 个用例；任务 3 新增 AUTH-07、AUTH-08 后为 9 个测试类、38 个用例；任务 5 新增 AUTH-09、AUTH-10、AUTH-11 登录失败短时锁定用例后为 41 个用例；第 3 轮新增 AUTH-12、DECL-07、REVIEW-06、TAX-04、USER-01 后为 10 个测试类、46 个用例全部通过。`scripts/verify-layering.ps1` 输出 `CHECK ... : 0 matches in 17 action files` 与 `Layering check PASSED.`。

| 测试类 | 用例数 | 覆盖点 |
| --- | ---: | --- |
| `AuthServiceTest` | 12 | 登录成功加载角色/权限；密码错误写审计且不含密码；停用账号拒绝；未知账号统一错误；匿名注册创建只读账号并可登录；重复账号和弱密码校验；AUTH-07 注销写 LOGOUT 审计（operator_id/result/summary，不含密码、token、cookie）；AUTH-08 未登录注销不写审计；AUTH-09 连续 5 次错误后锁定并审计；AUTH-10 成功登录重置失败次数；AUTH-11 锁定到期后允许登录并清除锁定；AUTH-12 登录失败错误码与 HTTP 状态（401/403/423） |
| `PermissionServiceTest` | 4 | VIEWER 不能保存草稿；VIEWER 不能审核；ADMIN 不含 `review:manage`；CLERK 不能管理用户 |
| `TaxpayerServiceTest` | 4 | 编号重复拒绝且数量不变；新增后可检索；停用纳税人不能新建申报；TAX-04 停用后不能直接恢复启用 |
| `DeclarationServiceTest` | 7 | 草稿快照与金额汇总；提交后进入待审核且重复期间被拒；撤回与已通过不可编辑；退回后可改并重提；RETURNED 仍占用活动名额；曾退回申报重提后仍可撤回；DECL-07 草稿金额格式、负数与范围校验 |
| `ReviewServiceTest` | 6 | 通过并写审核记录；退回意见必填；审核人不能审核自己的申报；过期版本审核被拒；`markReviewed` 条件更新必须匹配版本号；REVIEW-06 同一申报累计退回上限 3 次 |
| `UserServiceTest` | 1 | USER-01 管理员重置密码必须二次验证当前密码（空密码、错误密码拒绝且不写审计；正确密码成功） |
| `StatisticsServiceTest` | 5 | 汇总口径（12 条、状态 2/3/1/5/1、金额 1,678,000.00、通过率 83.3%）；经办人仅统计本人创建的申报；空范围与零通过率；无数据月份补零；月度左闭右开边界与金额精度 |
| `SearchServiceTest` | 4 | 组合筛选；关键字；经办人数据范围；导出权限与行数 |
| `AuditServiceTest` | 2 | 登录成功/失败均留痕，日志不含密码/Session/Cookie；筛选 |
| `CsvUtilTest` | 1 | 逗号/引号/换行转义，`= + - @` 公式注入前缀 |

### 4.1 关键用例明细

| 编号 | 前置 | 操作 | 预期 | 实际 |
| --- | --- | --- | --- | --- |
| AUTH-01 | 种子数据 | `admin/Admin@123` 登录 | 成功，加载角色与 14 个权限 | 通过 |
| AUTH-02 | 种子数据 | 错误密码登录 | 失败；审计记录存在且不含明文密码 | 通过 |
| AUTH-03 | `disabled1` | 正确密码登录 | 拒绝，提示账号已停用 | 通过 |
| AUTH-04 | 不存在账号 | 登录 | 与密码错误相同文案，避免账号枚举 | 通过 |
| AUTH-05 | 无 | 自助注册并登录 | 创建 VIEWER，拥有 dashboard:view，无 declaration:create | 通过 |
| AUTH-06 | 已存在账号/弱密码 | 再次注册 | 拒绝重复账号与弱密码（12345678） | 通过 |
| AUTH-07 | CLERK 登录 | 调用 `logout(user, trace-logout-07)` | 写入 LOGOUT 审计：operator_id=2、result=SUCCESS、summary=退出登录，不含密码/token/cookie | 通过 |
| AUTH-08 | 未登录（null 用户） | 调用 `logout(null, trace-logout-null)` | 审计总数不变，无 LOGOUT 记录 | 通过 |
| AUTH-09 | 种子 CLERK 账号 | 连续 5 次错误密码后再用正确密码登录 | 第 6 次提示“登录失败次数过多，请稍后再试”；`failed_login_count=5` 且 `locked_until` 非空；5 条密码错误审计 + 1 条账号锁定审计，均不含密码 | 通过 |
| AUTH-10 | 4 次错误密码 | 使用正确密码登录 | 登录成功；`failed_login_count=0` 且 `locked_until IS NULL` | 通过 |
| AUTH-11 | 连续 5 次错误后锁定到期 | 将 `locked_until` 置为过去时间后用正确密码登录 | 登录成功并清除失败次数与锁定时间 | 通过 |
| AUTH-12 | 不存在账号 / 停用账号 / 连续失败锁定 | 分别调用 `AuthService.login` | 分别抛出 401 `AUTH_INVALID_CREDENTIALS`、403 `AUTH_ACCOUNT_DISABLED`、423 `AUTH_ACCOUNT_LOCKED` | 通过 |
| PERM-01 | VIEWER 登录 | 保存草稿 | `AccessDeniedException` | 通过 |
| PERM-02 | VIEWER 登录 | 审核通过 | 拒绝 | 通过 |
| PERM-03 | ADMIN 登录 | 审核 | 拒绝（管理员无审核权限） | 通过 |
| PERM-04 | CLERK 登录 | 管理用户 | 拒绝 | 通过 |
| TAX-01 | 已有编号 | 新建同编号纳税人 | 拒绝，总数仍为 6 | 通过 |
| TAX-02 | 无 | 新建后按名称搜索 | 命中 1 条 | 通过 |
| TAX-03 | 停用纳税人 3 | 新建申报 | 拒绝，`taxpayerId` 有字段错误 | 通过 |
| TAX-04 | 纳税人 3 已停用 | 直接改回 ACTIVE | 拒绝“不能直接启用”，状态保持 DISABLED | 通过 |
| DECL-01 | CLERK | 保存草稿 | 状态 DRAFT；名称/类型/V1 快照；金额 120000.00 | 通过 |
| DECL-02 | 已提交同期间 | 再次提交 | 拒绝“不能重复提交” | 通过 |
| DECL-03 | 已提交/已通过 | 撤回、编辑 | 待审核可撤回；已通过不可编辑/撤回 | 通过 |
| DECL-04 | 已退回申报 | 修改并重提 | 状态回到待审核，version 增加 | 通过 |
| DECL-05 | 同主体、同类型、同期间已有 RETURNED 申报 | 新建草稿并提交 | 仍判定为活动重复，拒绝“不能重复提交” | 通过 |
| DECL-06 | 种子中曾退回的申报 | 重提为待审核后撤回 | 撤回成功，状态 WITHDRAWN | 通过 |
| DECL-07 | CLERK | 草稿保存 `-100.00`、`100.123`、超范围金额 | 拒绝并返回 `sales_amount` 字段错误 | 通过 |
| REVIEW-01 | 待审核申报 | 通过 | 状态 APPROVED，审核记录 1 条 | 通过 |
| REVIEW-02 | 待审核申报 | 退回且意见为空 | 校验失败 | 通过 |
| REVIEW-03 | 审核人=创建人 | 审核 | 拒绝自审 | 通过 |
| REVIEW-04 | 旧 version | 审核 | 条件更新 0 行，拒绝 | 通过 |
| REVIEW-05 | 待审核申报 id=2，version=1 | 以错误版本号/正确版本号调用 `markReviewed` | 错误版本 0 行；正确版本 1 行 | 通过 |
| REVIEW-06 | 种子申报 id=12、id=2 | 校验预置累计值；id=2 连续退回并重提 3 次后再退回 | id=12 的 RETURN/APPROVE 累计均为 1；id=2 第 4 次退回被拒绝，累计 3 条 RETURN 且 `reject_count=3`；状态保持 PENDING_REVIEW | 通过 |
| STAT-01 | 种子数据 | 统计 | 12 条；2/3/1/5/1；金额 1,678,000.00；通过率 83.3% | 通过 |
| STAT-02 | 插入 admin 创建的申报 | 分别以 admin、clerk 统计 | admin 13 条；clerk 仍 12 条（看不到他人数据） | 通过 |
| SEARCH-01 | 种子数据 | 组合筛选 | 返回符合条件集合 | 通过 |
| SEARCH-02 | 关键字 | 查询 | 命中预期 | 通过 |
| SEARCH-03 | CLERK | 查询与非整页偏移 | 仅本人数据，12 条；`offset=1, limit=3` 精确返回完整序列第 2–4 条 | 通过 |
| SEARCH-04 | ANALYST | 导出 | 有权限，返回当前筛选 2 行 | 通过 |
| AUDIT-01 | 登录成功/失败 | 查日志 | 均有记录；无密码、Session ID、Cookie | 通过 |
| AUDIT-02 | 种子日志 | 按类型/结果筛选 | 结果正确 | 通过 |
| SEARCH-05 | 特殊字符 | CSV 转义 | 引号加倍、公式前缀 `'` | 通过 |
| USER-01 | 管理员 admin | 重置密码时分别提交空/错误/正确的管理员当前密码 | 空与错误被拒且不写审计；正确时更新密码并写 1 条审计 | 通过 |

## 5. V1.0 历史 Tomcat 9 部署验证

> 本节保留 V1.0 历史部署记录，作为 WAR 在 Tomcat 9 启动和页面链路的证据；最终依赖组合的验证结果见 §0、§6 及各专项报告。

### 5.1 部署步骤（实际执行）

1. 下载 `apache-tomcat-9.0.123.zip`，`unzip -tq` 校验无错误，解压到独立目录。
2. `mvn clean package` 生成 WAR。
3. 将 WAR 部署为 `webapps/ROOT.war`，使用 H2 文件库作为验证数据库（系统属性注入，未改代码）。
4. 修改验证实例端口为 18080，启动 Tomcat。
5. 日志出现 `Server startup in [2516] milliseconds`，无 `SEVERE`。

### 5.2 页面与权限结果

| 请求（admin） | 状态码 | 结果 |
| --- | ---: | --- |
| `/auth/login` | 200 | 登录页正常，CSRF 隐藏域存在 |
| `POST /auth/login` | 302 | 跳转 `/dashboard`，下发新 `JSESSIONID`（HttpOnly） |
| `/dashboard` | 200 | KPI、趋势图、状态环图、类型金额图正常渲染 |
| `/declarations` | 200 | 列表、状态徽标、分页正常 |
| `/declarations/create` | 200 | 动态字段按模板渲染 |
| `/search/declarations` | 200 | 组合筛选表单正常 |
| `/statistics/overview` | 200 | 4 张图表与状态明细正常 |
| `/taxpayers` | 200 | 列表正常 |
| `/declaration-types` | 200 | 列表正常 |
| `/form-templates` | 200 | 列表正常 |
| `/admin/users` | 200 | 用户列表正常 |
| `/admin/roles` | 200 | 权限分组勾选正常 |
| `/admin/audit-logs` | 200 | 日志列表正常 |
| `/admin/dictionaries` | 200 | 字典列表正常 |
| `/profile` | 200 | 个人资料正常 |
| `/reviews/pending` | 403 | 管理员无审核权限，符合设计 |

| 角色 | 路由 | 状态码 | 结论 |
| --- | --- | ---: | --- |
| CLERK | `/admin/users` | 403 | 无用户管理权限 |
| CLERK | `/reviews/pending` | 403 | 无审核权限 |
| CLERK | `/declarations/create` | 200 | 可录入 |
| CLERK | `/statistics/overview` | 403 | 无统计权限 |
| REVIEWER | `/reviews/pending` | 200 | 可审核 |
| REVIEWER | `/admin/users` | 403 | 无系统管理权限 |
| ANALYST | `/statistics/overview` | 200 | 可看统计 |
| ANALYST | `/search/export` | 200 | 可导出 |
| ANALYST | `/declarations/create` | 403 | 不可录入 |

### 5.3 安全与状态流转验证

| 检查 | 操作 | 实际结果 |
| --- | --- | --- |
| CSRF 缺失 | 已登录 POST `/declarations/save`，不带 token | 403，未写入数据 |
| GET 退出 | GET `/auth/logout` | 302 `/dashboard`；随后 `/dashboard` 仍 200，会话未失效 |
| POST 退出 | 携带 token POST `/auth/logout` | 302 登录页，会话失效 |
| SQL 注入登录 | 用户名 `' OR 1=1 --` | 200 登录页，提示“账号或密码错误” |
| 停用账号 | `disabled1/Disabled@123` | 200，提示“账号已停用” |
| 未知路由 | `/declarations/nope` | 404 错误页 |
| 审核通过 | reviewer1 审核待审核单 | 302，状态变为已通过，待审核列表移除 |
| 审核意见中文 | 提交“资料齐全，金额核对无误。” | 详情时间线正确显示，无乱码 |
| 草稿保存 | clerk1 提交动态字段 | 302 详情页，金额与字段回显正确 |
| 提交申报 | 对草稿 POST `/declarations/submit` | 302，状态“待审核”，出现撤回按钮 |

### 5.4 部署中发现并修复的问题

1. **静态包含文件中文乱码**：`footer.jspf`、`sidebar.jspf` 等片段未声明 `pageEncoding`，Jasper 按默认编码读取导致二次编码。已在 5 个 JSP 片段首行加入 `<%@ page pageEncoding="UTF-8" %>`，重新部署后校验字节为单次 UTF-8。
2. **图表空白**：页面引用了 `charts.js`，但未加载 `chart.umd.min.js`。已在 footer 中按 `extraScript == 'charts.js'` 条件加载本地 Chart.js 4.4.3，仪表盘与统计页图表恢复。
3. **HTML 可访问性**：侧边栏当前项补充 `aria-current="page"`（非当前项为 `false`），与调研中的导航约定一致。
4. **金额千分位不稳定**：`fmt:formatNumber` 依赖请求的格式化区域，客户端未发送 `Accept-Language` 时会退回原始 `toString()`（如 `1678000.00`）。已在 `head.jspf` 固定 `<fmt:setLocale value="zh_CN"/>`，复测无 `Accept-Language` 与带 `zh-CN` 请求均输出 `1,678,000.00`。

## 6. 未执行项与限制

| 项目 | 状态 | 原因/后续 |
| --- | --- | --- |
| MySQL 8 实库建表与查询 | 已执行 | 2026-12-30 最终依赖组合在原生 MySQL 8.0.46 上完成 schema、seed、配置优先级和真实集成查询 |
| MySQL 执行计划/性能 | 已执行 | 2026-12-30 当前最终基线重跑 500,000 量级申报数据（AL-13），完成索引前后对比及 `EXPLAIN ANALYZE` |
| 多浏览器自动化 | 已执行 | 2026-12-30 最终依赖组合：Chromium、Firefox、WebKit、Edge × 三视口共 12/12 通过 |
| 真实 Safari 与物理真机 | 未执行 | Playwright WebKit 不等同于真实 Safari；视口不等同于物理设备 |
| 正式第三方渗透测试 | 未执行 | 已做自动化安全边界、人工复核与依赖扫描，不构成第三方认证 |
| 最终依赖组合 Java 回归 | 已执行 | Struts 6.13.0、OGNL 3.3.6、Connector/J 8.2.0、Protobuf 3.25.5 下 `mvn clean package` 46/46 通过，WAR、基线检查、`verify-layering.ps1` 与原生 MySQL schema 复测通过；第 3 轮新增 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01 |
| IP/分布式登录限流、验证码、管理员解锁页面 | 未实现 | 当前仅实现单账号数据库短时锁定（5 次/10 分钟），不替代反向代理/WAF 的 IP 与分布式限流；正式部署检查清单见安全测试报告 |
| 最终依赖组合的原生 MySQL / 浏览器 / OSV 复测 | 已执行 | MySQL 8.0.46 通过；12 项浏览器矩阵通过；OSV 24 个依赖仅剩 1 条 Struts 公告，已记录适用性边界 |
| 邮件/短信/真实税局接口 | 不涉及 | 课程项目不接外部系统 |

## 7. 退出标准

- [x] 最终 Java 自动化测试通过（46/46，10 个测试类）；Action 分层检查通过
- [x] WAR 在 Tomcat 9 启动，核心页面 200
- [x] 角色越权返回 403
- [x] CSRF 缺失被拒绝
- [x] 申报状态机与审核规则有测试覆盖
- [x] 审计日志不含敏感信息
- [x] MySQL 原生实例验证
- [x] 跨浏览器与响应式视口自动化 12/12（Chromium/Firefox/WebKit/Edge × 三视口）
- [x] 错误摘要、字段锚点和 ARIA 自动化覆盖
- [x] 最终依赖组合的原生 MySQL、12 项浏览器矩阵与 OSV 重扫（OSV 剩余 1 条 Struts 公告，已记录适用性边界）
- [ ] 真实 Safari、物理真机与正式第三方渗透测试（不纳入本轮自动化完成声明）
