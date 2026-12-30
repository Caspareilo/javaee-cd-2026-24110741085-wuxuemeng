# 跨浏览器与响应式视口测试报告

- 验证日期：2026-12-30
- 自动化工具：Playwright 1.66.1、Node.js
- 驱动项目：Chromium、Firefox、WebKit、Edge（本地 `msedge` channel）
- 视口：390×844、768×900、1440×900
- 执行入口：`scripts/run-e2e.ps1`
- 测试入口：`e2e/playwright.config.js`、`e2e/tests/business-flows.spec.js`
- 结果：4 个浏览器引擎 × 3 个视口，共 **12/12 个项目通过，0 失败**。
- 同轮终态 Java 自动化回归：`mvn clean package` **46/46 通过**、0 失败、0 错误、0 跳过；`scripts/verify-layering.ps1` 通过（第 3 轮增补 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01 后，详见测试计划与 `docs/测试/evidence/testing/`）。
- 任务 5 登录锁定 schema/流程变更后复测：`12 passed (3.5m)`，`Cross-browser E2E matrix PASSED.`，`Runtime log sensitive-value check PASSED.`；证据 `docs/测试/evidence/security/e2e-after-lockout-2026-12-30.log`。

## 1. 测试环境

`run-e2e.ps1` 每次创建独立临时目录，启动隔离的 MySQL 8.0.46 和 Tomcat 9.0.123 实例，导入 `db/schema.sql`、`db/seed-demo.sql`，部署现有 WAR 后执行浏览器测试。实例端口随机分配，不依赖开发者本机数据库或固定 Tomcat 端口。

本次结果运行于第 2 轮反馈修复后的最终依赖组合：Struts 6.13.0、OGNL 3.3.6、MySQL Connector/J 8.2.0、Protobuf Java 3.25.5。

浏览器矩阵由 4 个引擎和 3 个视口组成，共 12 个项目：

| 浏览器引擎 | 390×844 | 768×900 | 1440×900 |
| --- | --- | --- | --- |
| Chromium | 通过 | 通过 | 通过 |
| Firefox | 通过 | 通过 | 通过 |
| WebKit | 通过 | 通过 | 通过 |
| Edge（`msedge` channel） | 通过 | 通过 | 通过 |

2026-12-30 的完整执行输出为：

```text
Running 12 tests using 3 workers
12 passed (1.7m)
Cross-browser E2E matrix PASSED.
Runtime log sensitive-value check PASSED.
```

测试结束后脚本执行运行日志敏感值检查，结果通过。

## 2. 覆盖内容

每个项目执行同一套端到端业务与安全场景，覆盖：

1. 登录、工作台、退出与会话 ID 轮换；
2. 自助注册固定分配只读角色、只读用户访问管理页返回 403；
3. 纳税人新增、列表展示及恶意 XSS 内容不会形成可执行元素；
4. 申报新建、草稿保存、提交、撤回、审核通过、审核退回和重复申报；
5. 空值、非法数字、停用纳税人和退回意见必填；
6. 错误摘要自动聚焦、摘要链接跳转到对应字段、字段值与错误重新渲染；
7. 审核详情、统计、综合查询和 CSV 导出；
8. SQL 注入特征字符串不会造成数据库错误页；
9. 缺少 CSRF Token 的导出请求返回 403；
10. CSV 文件包含 UTF-8 BOM；
11. 390×844 和 768×900 下的侧栏抽屉、Esc 关闭以及页面横向溢出检查；
12. 退回重提后的申报可继续撤回，以及审核版本冲突保护。

## 3. 缺陷与修正

- 纳税人保存按钮旧定位器同时匹配顶栏“退出”按钮，改为限定在纳税人保存表单内。
- 重复失败发生在 WebKit 登录后读取 Cookie 时。测试改为等待进入工作台后再读取会话，消除了运行竞态。
- 会话固定检查改用顶栏 POST 退出表单，验证真实 Logout Action 和 CSRF 流程。
- 金额/整数输入包含非法文本时，浏览器原有数字输入框可能清空值。表单在字段已有错误时将对应控件改为文本输入回显，保证错误页可原样显示非法值。
- 综合业务流程超时从较短值调整为 240 秒，避免 Firefox 和 WebKit 在慢速测试主机上因固定超时误判。
- 第 2 轮在 `playwright.config.js` 增加本地 `msedge` channel 项目，使矩阵从 3 引擎扩展到 4 引擎；最终 12 个项目全部通过。

## 4. 证据边界

- Playwright WebKit 是自动化引擎，不等同于 macOS 上的真实 Safari。
- Edge 通过 Windows 本机 `msedge` channel 执行，不等同于其他平台或其他版本的 Microsoft Edge。
- 390×844、768×900、1440×900 是浏览器视口模拟，不等同于物理手机或平板。
- 本轮未执行物理真机测试和真实 Safari 测试，因此不把自动化矩阵描述为真机兼容性认证。
- 12/12 是 2026-12-30 最终依赖组合上的完整矩阵结果，不再沿用此前依赖升级前的 9/9 旧结果作为最终结论。
