# 安全测试报告

- 整理日期：2026-12-28
- 范围：本地隔离课程演示实例、源码人工检查、Maven/npm 依赖漏洞查询
- 数据边界：只使用仓库内虚构演示账号和虚构业务数据，不连接真实税务机关或外部业务目标
- 结论：已修复的 Web 安全控制具有代码与自动化证据；依赖扫描发现的高/严重风险已完成版本整改，最终依赖组合已重新通过 33 项 Java 测试、WAR 构建和基线检查，但尚未重新执行漏洞查询，不能宣称“零漏洞”。

## 1. 手工与浏览器安全验证

| 检查项 | 操作 | 实际结果 |
| --- | --- | --- |
| 会话固定防护 | 登录前后读取同一 Cookie 容器中的 `JSESSIONID` | 登录后 ID 发生变化，通过 |
| 停用账号 | 使用 `disabled1` 正确密码登录 | 登录被拒绝并提示账号状态，通过 |
| URL 越权 | 只读注册用户访问 `/admin/users.action` | 返回 403，通过 |
| 审核越权 | 管理员默认无 `review:manage`；Service 再次校验 | 权限由角色权限表和 Service 双层约束 |
| 自审 | 创建人与审核人相同 | Service 拒绝，通过 |
| 会话退出 | 使用顶栏 POST 表单退出 | 需要 CSRF Token 并销毁会话，通过 |
| CSRF | 已登录用户不携带 Token POST `/search/export.action` | 返回 403，通过 |
| SQL 注入特征 | 综合查询关键字提交 `' OR 1=1 --` | 页面不出现 SQL 异常，查询由 PreparedStatement 执行 |
| XSS | 纳税人名称包含 `<img src=x onerror=...>` | 输出被转义，不产生 `img` 元素且脚本未执行 |
| CSV BOM | 导出受控申报查询 | 文件前 3 字节为 UTF-8 BOM，通过 |
| CSV 公式注入 | `CsvUtil` 对 `= + - @` 前缀加单引号 | 单元测试覆盖，通过 |
| 错误页 | 403、404、500 统一错误视图 | 不返回堆栈、SQL 或服务器绝对路径 |
| 运行日志 | 隔离 E2E 结束后检查 Tomcat/MySQL 日志 | 未出现脚本使用的演示凭据或临时数据库密码，通过 |

这些检查通过 Playwright 端到端用例和现有 JUnit 用例实现。权限和 CSRF 不是只在前端隐藏按钮，而是在 Filter 与 Service 中执行服务端校验。

## 2. 依赖扫描

### 2.1 扫描方法与范围

- Maven 运行时依赖：先通过 `mvn dependency:list -DincludeScope=runtime` 解析精确版本；
- npm 依赖：从 `e2e/package-lock.json` 读取锁定版本；
- 漏洞数据源：OSV 官方 `POST https://api.osv.dev/v1/querybatch`；
- 首次扫描包数：18 个 Maven 运行时依赖、3 个锁定 npm 包；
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

最终依赖组合已进一步执行 `mvn clean package`：33/33 测试通过并成功生成 WAR；`scripts/verify-baseline.ps1` 通过，说明升级后的 Java 代码、测试和打包链路可用。

### 2.4 剩余风险与证据边界

- 首次扫描后的第二轮 OSV 查询与最终修复后的完整依赖查询未执行，因为用户要求停止继续测试和扫描。
- Struts 6.13.0 当前解析到 OGNL 3.3.5；首次漏洞数据将 OGNL 3.3.x 的相应问题列为 Moderate，修复版本为 3.4.13。本轮未继续升级 OGNL，也未声称该 Moderate 项已消除。
- 不能根据“已升至较新版本”推断最终依赖集合为零漏洞；提交说明必须保留这一限制。
- 未执行正式第三方渗透测试，未对公网环境、真实身份、真实税务接口或高并发基础设施进行评估。

## 3. 仍建议的安全工作

1. 在允许继续测试的环境中重新解析最终依赖并执行完整 OSV 查询；
2. 对最终依赖组合重跑 MySQL 原生验证和九项目浏览器矩阵（Java 测试已完成）；
3. 评估 OGNL 3.4.13 与 Struts 6.13.0 的兼容性后再决定升级；
4. 正式部署前增加登录失败频率限制、HTTPS/HSTS、密钥管理、最小权限数据库账号和第三方渗透测试；
5. 移除或轮换全部课程演示账号。
