# Java EE 8 技术基线与验证

## 固定版本

| 组件 | 固定值 | 配置位置 |
| --- | --- | --- |
| Java | JDK 11 | `pom.xml`、`Dockerfile` |
| Servlet | Servlet 4.0 / `javax.servlet` | `pom.xml`、`web.xml` |
| JSP | JSP 2.3 / `javax.servlet.jsp` | `pom.xml` |
| Tomcat | 9.0.123 | `Dockerfile`、`third_party/` |
| Maven | 3.8+，容器固定 3.9.9 | `Dockerfile` |
| MySQL | 8.0.46 | `compose.yaml` |
| Struts | 6.13.0 | `pom.xml` |
| OGNL | 3.3.6 | `pom.xml` |
| MySQL Connector/J | 8.2.0 | `pom.xml` |
| Protobuf Java | 3.25.5 | `pom.xml` |
| 打包格式 | WAR | `pom.xml` |

> 依赖扫描说明：Struts 6.13.0 在 OSV 中保留 1 条公告 GHSA-c4ww-8wjx-7f4w；公告明确说明未使用 HTTP 方法注解的应用不受影响，项目源码未使用此类注解。OGNL 3.3.6 已消除此前的 Moderate 公告。详见 [安全测试报告](../测试/security-test-report.md)。

## 验证步骤

```powershell
mvn clean test
mvn clean package
powershell -ExecutionPolicy Bypass -File .\scripts\verify-baseline.ps1
docker compose up -d --build
docker compose ps
```

成功标准：

1. 最终依赖组合重新执行 `mvn clean package` 后，`target/surefire-reports` 为 46/46 通过，0 失败、0 错误、0 跳过；`scripts/verify-layering.ps1` 与新增登录锁定、退回次数 schema 的原生 MySQL 校验通过。
2. `target/tax-business-system.war` 构建成功。
3. 基线脚本输出 `Java EE 8 baseline check PASSED`。
4. 原生 MySQL 验证脚本输出 `Native MySQL 8 verification PASSED`。
5. 浏览器矩阵在 Chromium、Firefox、WebKit、Edge × 三视口上 12/12 通过。
6. Docker 中 MySQL 8.0.46 和 Tomcat 9 均为运行或健康状态。
7. 浏览器访问 `http://localhost:18082/auth/login.action` 返回 200。

以上 1 至 5 项已在 2026-12-30 最终依赖组合上实际执行通过；Docker 运行状态属于部署验证步骤，按实际启动结果核对。

## 隔离规则

- 不使用 Jakarta EE 9+ Java Web 命名空间。
- 不部署到 Tomcat 10+。
- 不把 Spring Boot 3、Vue 3 项目目录加入课程 Git 仓库。
- 不把 JDK 17/21、Tomcat 10+ 或 MySQL 9 写入课程部署配置。
