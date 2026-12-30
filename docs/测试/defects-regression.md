# 缺陷与回归记录

- 整理日期：2026-12-30
- 依据：[测试计划与结果](test-plan.md)、[跨浏览器与响应式视口报告](cross-browser-mobile-report.md)、[MySQL 原生验证报告](mysql-native-verification.md)、[安全测试报告](security-test-report.md)、[变更记录](changelog.md)
- 原则：只记录原文档中有明确症状、修复或处理说明的事项；没有独立证据的页面行为不补写测试数据。

## 1. 回归范围

回归重点覆盖以下与历史缺陷直接相关的路径：

1. JSP 片段、中文页面和异常页面的 UTF-8 渲染。
2. 工作台与统计页的 Chart.js 资源加载。
3. 金额展示在有无 `Accept-Language` 时的一致性。
4. 侧栏当前项的可访问性属性。
5. 角色权限编辑页的权限分组展示。
6. 申报统计的数据范围。
7. GET/POST 退出登录对会话的影响，以及注销审计的分层位置。
8. 自动化测试中的有效所属期设置。
9. Compose 数据库密码配置的失败即停行为。
10. 活动申报重复判断、退回后重提的撤回规则与审核版本条件。
11. 演示数据中“提交→退回→重提→通过”的完整业务链。
12. Chromium、Firefox、WebKit、Edge 与三个视口的最终矩阵。
13. 登录失败连续 5 次后的数据库短时锁定、失败审计、成功重置与到期解除。

## 2. 缺陷、修复与回归结果

| 缺陷编号 | 现象与发现依据 | 修复 | 回归项与结果 |
| --- | --- | --- | --- |
| DEF-001 | `footer.jspf`、`sidebar.jspf` 等静态包含片段未声明 `pageEncoding`，部署后出现中文二次编码。见测试计划 §5.4、变更记录 V1.0。 | 在 5 个公共 JSP 片段首行加入 UTF-8 页面编码声明。 | 重新部署后核对 UTF-8 字节并通过页面中文渲染检查；测试计划记录为已修复。 |
| DEF-002 | 仪表盘和统计页引用 `charts.js`，但未加载本地 Chart.js，图表空白。见测试计划 §5.4、变更记录 V1.0。 | 由 `footer.jspf` 在 `extraScript == 'charts.js'` 时加载本地 `chart.umd.min.js`。 | 重新部署后检查工作台和统计图表恢复；测试计划记录为已修复。 |
| DEF-003 | 侧边栏当前项未标记当前页面。见测试计划 §5.4、变更记录 V1.0。 | 当前菜单增加 `aria-current="page"`，非当前项为 `false`。 | 已做页面标记检查；项目没有为该属性单列自动化测试。 |
| DEF-004 | 角色权限编辑页缺少权限分组名称。见变更记录 V1.0“修复”。 | 补充 `sys_permission.group_name` 字段及 DAO 映射。 | 权限 Service 测试与数据库脚本继续通过；原始记录未提供独立的页面 DOM 断言。 |
| DEF-005 | 请求未携带 `Accept-Language` 时，`fmt:formatNumber` 退回原始数值并丢失千分位。见测试计划 §5.4。 | 在 `head.jspf` 固定 `<fmt:setLocale value="zh_CN"/>`。 | 测试计划记录：无 `Accept-Language` 与带 `zh-CN` 请求均输出 `1,678,000.00`，通过。 |
| DEF-006 | 统计未按角色数据范围过滤，经办人/只读用户可能看到非本人创建的申报。见变更记录 V1.0“修复”。 | `StatisticsService` 按用户数据范围过滤；经办人/只读用户仅统计本人创建数据。 | `STAT-02` 验证 admin 为 13 条、clerk 保持 12 条，通过；自动化统计测试通过。 |
| DEF-007 | GET 退出请求会直接销毁会话，违反 GET 不产生状态变更的约定。见变更记录 V1.0“修复”。 | GET 退出只重定向，POST 携带 CSRF 后才使会话失效。 | 测试计划 §5.3：GET 后会话仍有效；携带 Token 的 POST 后会话失效，结果通过。 |
| DEF-008 | 测试数据选用了晚于运行日期的所属期，触发业务校验导致测试失败。见变更记录 V1.0“修复”。 | 将测试期间调整为已结束月份。 | V1.0 历史基线 30 项全部通过；第 2 轮 36/36；任务 5 增补后 41/41；第 3 轮增补后最终 46/46 通过。 |
| DEF-009 | 部分浏览器扩展请求 `/hybridaction/zybTrackerStatisticsAction` 时触发业务 404 页面。见变更记录 V1.4。 | `AuthFilter` 对该前缀返回 HTTP 204，其他未知路径仍返回 404。 | 变更记录确认已调整；原始测试计划没有为扩展注入请求保留自动化用例。 |
| DEF-010 | 仓库旧 Compose、环境变量示例和部署说明包含可直接使用的数据库密码默认值。见本轮安全检查与文件修改记录。 | Compose 改用 `${MYSQL_PASSWORD:?...}`、`${MYSQL_ROOT_PASSWORD:?...}`；示例值留空；启动脚本在缺少变量时退出。任务 6 起本地缺少 `.env` 时启动脚本按模板自动生成，并为留空的密码项写入随机强密码（不回显、不提交）。 | 使用不含密码的示例配置运行 `docker compose config` 返回退出码 1；提供临时非空变量后配置成功展开，确认挂载根目录 `db/schema.sql` 与 `db/seed-demo.sql`。未启动数据库容器。任务 6 删除本地 `.env` 后执行 `START.bat` 流程：自动生成忽略的 `.env`，容器重建启动，登录页返回 200。 |
| DEF-011 | 并发注册流程在新用户尚未持有角色关联时仍调用删除旧角色关系，扩大锁定范围并出现数据库死锁风险。 | `UserDao` 新增 `addRole`；`AuthService.register` 只插入固定的 `VIEWER` 关系，不再做无意义的 `replaceRoles` 删除。 | `AuthServiceTest` 通过；注册路径不再触发角色删除语句。 |
| DEF-012 | 申报 INTEGER/AMOUNT 字段提交非法文本后，浏览器数字输入框无法原样保留非法值，错误页回显为空。 | 字段已有服务端错误时将对应输入 `type` 回退为 `text`，保留提交文本并显示摘要/内联错误。 | Playwright 提交 `not-a-number` 后断言输入值和错误摘要均保留，通过。 |
| DEF-013 | 表单只有顶部消息和字段内联错误，缺少统一摘要、自动聚焦、字段跳转和完整 ARIA 关联。 | 增加可聚焦错误摘要、`data-error-link`、稳定错误 ID、`aria-invalid`、`aria-describedby`；JS 首次进入错误页聚焦摘要，点击链接聚焦字段。 | 第 1 轮九个项目覆盖摘要自动聚焦、锚点跳转、申报/审核错误和字段 ARIA 关联，9/9 通过；第 2 轮矩阵扩展为 12 项目后 12/12 通过。 |
| DEF-014 | 审核退回意见为空时前端或路径行为不一致，错误页无法稳定保留已填内容。 | `ReviewService` 以 `ValidationException` 执行服务端必填校验；Action 通过 flash 错误保留意见并回显摘要。 | Playwright 空意见退回显示 `returnComment` 摘要错误；填写意见后审核流程成功。 |
| DEF-015 | Playwright 旧测试点击纳税人保存时误匹配顶栏“退出”，WebKit 登录后立即读取 Cookie 存在竞态；会话固定步骤直接 GET 退出不符合真实 POST 流程。 | 限定保存按钮表单作用域；登录后等待 `dashboard.action` 再读取 Cookie；改用顶栏 POST 退出表单。 | 第 1 轮修复后九项目矩阵 9/9 通过；第 2 轮最终依赖组合 12/12 通过，运行日志敏感值检查通过。 |
| DEF-016 | 数据库统计迁移和待审核索引优化后，全量统计查询因优化器选择新索引而退化。 | 保留 `idx_declaration_pending_review` 解决待审核列表；2026-12-30 经独立实验采用 MySQL 统计查询索引提示 `IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)`（候选 A 仅忽略待审核索引仍退化，已拒绝）。 | AL-04 历史实测（2026-12-28）：待审核 P95 1,005.600 → 1.196 ms，全量统计中位数 2,940.683 → 8,393.996 ms。2026-12-30 重跑（AL-13）：待审核 P95 726.025 → 1.584 ms，全量统计中位数 3,933.281 → 13,324.216 ms。同日治理实验（AL-14，候选 B）：待审核中位数 0.240 ms、P95 0.897 ms；全量统计中位数 3,103.549 → 3,086.136 ms（接近历史基线 2,940.683 ms）；经办员统计 2,109.432 → 1,549.101 ms；已缓解，残余边界见性能报告 §8。 |
| DEF-017 | OSV 首次依赖查询发现 22 个 Maven 漏洞记录，涉及 Struts、Commons、MySQL Connector/J、Protobuf 等，其中 4 个 Critical、14 个 High、4 个 Moderate；升级 Struts 后首轮重扫又发现 OGNL 3.3.5 的 Moderate 公告 GHSA-crwc-vw2r-qr6m。 | Struts 升至 6.13.0，Connector/J 升至 8.2.0，Protobuf 固定到 3.25.5，OGNL 通过 `dependencyManagement` 固定到 3.3.6。 | 2026-12-30 最终依赖组合：`mvn clean package` 46/46（第 3 轮增补后）、WAR 与基线通过；原生 MySQL 通过；12 项浏览器矩阵通过；OSV 重扫 24 个依赖仅剩 Struts 6.13.0 的 GHSA-c4ww-8wjx-7f4w。公告说明未使用 HTTP 方法注解的应用不受影响，源码检索未使用相关注解；保留 1 条扫描记录，不宣称零漏洞。 |
| DEF-018 | 注销审计写在 `LogoutAction` 中，Action 直接接触 JDBC/AuditService，破坏“Action 只编排、Service 处理业务与审计”的分层边界。 | 新增 `AuthService.logout(SessionUser, traceId)` 统一写 LOGOUT 审计；`LogoutAction` 改调 Service，移除直接 JDBC/AuditService 依赖。 | 源码检索 Action 包不再包含 JDBC 连接代码；登录/退出及会话轮换由最终 Playwright 矩阵覆盖通过。 |
| DEF-019 | 活动重复判断未包含 `RETURNED`，同主体、同类型、同期间已有退回申报时仍可提交新申报，绕过活动名额约束。 | `DeclarationDao.existsActiveDuplicate` 覆盖 `DRAFT/PENDING_REVIEW/RETURNED/APPROVED`。 | 新增 `DECL-05`：同期间已有 RETURNED 申报时提交被拒；第 3 轮增补后最终 46/46 通过。 |
| DEF-020 | 撤回 SQL 以 `NOT EXISTS declaration_review` 限制，导致曾退回并重新提交的申报因存在历史审核记录而无法撤回。 | `DeclarationDao.withdraw` 移除审核记录存在性限制，仅按状态、创建人和删除标记约束。 | 新增 `DECL-06`：曾退回申报重提为待审核后可成功撤回；第 3 轮增补后最终 46/46 通过。 |
| DEF-021 | `DeclarationDao.markReviewed` 更新条件缺少版本号，Service 传入的版本守卫无法在 SQL 层生效。 | `markReviewed` 增加 `version` 参数和 `AND version = ?`；`ReviewService` 传入当前 `declaration.getVersion()`。 | 新增 `REVIEW-05`：错误版本更新 0 行、正确版本更新 1 行；原有旧版本审核拒绝测试继续通过。 |
| DEF-022 | 演示数据中申报单 12 缺少“退回→重提→通过”的审核与审计链，统计状态分布和通过率无法体现完整业务闭环。 | `db/seed-demo.sql` 与 `seed-h2.sql` 将 `TD20261003-000012` 调整为 APPROVED，补充审核记录 id 7、审计日志 id 11-14，形成提交→退回→重提→通过完整链。 | 种子为 12 张申报单、7 条审核记录、14 条审计日志；`STAT-01` 更新为状态 2/3/1/5/1、通过率 83.3%；第 3 轮增补后最终 46/46 通过。 |
| DEF-023 | 浏览器矩阵只有 Chromium、Firefox、WebKit 三引擎九项目，缺少 Edge，且最终依赖组合未形成 12 项完整复测结论。 | `e2e/playwright.config.js` 增加本地 `msedge` channel，形成 4 引擎 × 3 视口 12 项目；在最终依赖组合上重跑。 | 2026-12-30 最终依赖组合：`12 passed (1.7m)`、0 失败；运行日志敏感值检查通过。WebKit 仍明确不是真实 Safari。 |
| DEF-024 | 登录接口此前没有失败频率限制或短时锁定，P1 安全要求未落实，存在暴力破解风险。 | `sys_user` 增加 `failed_login_count`、`locked_until`；`AuthService.login` 对同一账号连续 5 次密码错误锁定 10 分钟并写失败审计，成功登录或到期清除；`UserDao` 增加更新/重置方法。 | 新增 AUTH-09/10/11：连续 5 次错误后锁定并审计（不含密码）、4 次错误后成功登录重置、锁定到期后登录成功并清除；MySQL schema 复测通过。仅单账号数据库机制，IP/分布式限流仍属部署建议。 |

## 3. 状态汇总

| 状态 | 说明 |
| --- | --- |
| 已修复且有明确回归证据 | DEF-001、DEF-002、DEF-005 至 DEF-015 中具有对应代码/测试记录的条目；DEF-018 至 DEF-024 |
| 已修复但仅有人工或历史记录 | DEF-003、DEF-004、DEF-009 |
| 已整改且最终依赖组合复测通过，保留适用性边界 | DEF-017；最终组合 46/46（第 3 轮增补后）、WAR、基线、原生 MySQL、12 项浏览器矩阵均通过；OSV 仅剩 1 条 Struts 公告，公告适用条件与源码检索结果已记录 |
| 已知性能取舍已缓解 | DEF-016；待审核查询明显改善，统计退化经查询提示缓解（AL-14），仍保留真实历史退化记录与单机边界 |

## 4. 仍未关闭的课程历史缺口

以下事项属于原测试计划明确列出的未执行项或已知限制，不作为“已修复缺陷”：

- 未执行物理手机/平板真机、真实 Safari 和正式第三方渗透测试；WebKit 与 Edge 本机 channel 不等同于真实 Safari 或跨平台真机认证。
- 登录失败锁定仅为应用内单账号数据库机制（5 次/10 分钟）；未实现 IP/分布式限流、验证码或管理员解锁页面，正式部署需按安全测试报告 §2.2 补充网关/WAF 限流。
- 统计已迁移到数据库聚合；新增待审核索引曾使全量统计退化，现通过 MySQL 统计查询索引提示缓解（AL-14），尚未做汇总表/缓存等结构性优化。
- OSV 最终重扫仍保留 1 条 Struts 6.13.0 公告 GHSA-c4ww-8wjx-7f4w；按公告说明未使用 HTTP 方法注解的应用不受影响且源码未使用，但不能宣称“扫描零记录”，7.5.0 修复版需另行评估 Jakarta 迁移。
- 未接入真实税务机关、海外/真实税务接口、支付、电子签章、邮件或短信服务。
- 大数据量 MySQL 性能基准已按 AL-04 历史时点与 2026-12-30 重跑（AL-13）分开记录；重跑仍在单机隔离 MySQL 上完成，不等同于生产容量测试。

## 5. 本轮执行结果（2026-12-30 最终状态）

| 验证 | 结果 |
| --- | --- |
| 历史完整 `mvn clean test` | 30/30 通过（V1.0 基线） |
| 最终依赖组合 Java 回归 | `mvn clean package`：46/46 通过，0 失败、0 错误、0 跳过；WAR 构建成功；`verify-layering.ps1` 通过；第 3 轮增补 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01 |
| 最终依赖组合基线 | `scripts/verify-baseline.ps1`：`Java EE 8 baseline check PASSED` |
| Playwright | Chromium/Firefox/WebKit/Edge × 三视口，`12 passed (1.7m)`，0 失败 |
| 原生 MySQL | 最终依赖组合下 MySQL 8.0.46；schema、seed、配置文件、环境变量、JVM 优先级及真实查询通过，Integration 1/1 |
| MySQL 性能 | 2026-12-30 当前最终基线重跑（AL-13）：100,006 个纳税人、500,012 张申报单；待审核 P95 726.025 → 1.584 ms；全量统计中位数 3,933.281 → 13,324.216 ms；证据 `docs/测试/evidence/mysql-performance/` |
| 依赖漏洞扫描 | 最终 24 个精确依赖（21 Maven + 3 npm）：仅 1 条 Struts 6.13.0 公告；OGNL 3.3.6 无命中 |
| 运行日志敏感值 | 最终 12 项矩阵结束后检查通过 |
| Compose 配置 | 缺密码拒绝配置、临时占位值展开与挂载路径检查为历史已执行项；本轮未重复启动容器 |
| 最终依赖组合专项复测 | Java、WAR、基线、原生 MySQL、12 项浏览器矩阵与 OSV 重扫均已完成；保留真实 Safari/真机/第三方渗透与 Struts 适用性边界 |

构建使用 `maven.compiler.release=11`；Docker/Compose 配置固定 JDK/Temurin 11、Tomcat 9.0.123 与 MySQL 8.0.46。未以本轮结果冒充未执行的真实 Safari、物理真机或 Docker 实库运行记录。
