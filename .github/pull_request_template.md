## 变更目标

- 关联需求 / 缺陷 / ADR：
- 本次范围：
- 明确不在本次范围：

## 实现与取舍

- 核心改动：
- 采用方案及理由：
- 未采用的备选方案及原因：

## 验证证据

- [ ] `mvn clean test`
- [ ] `mvn clean package`
- [ ] `powershell -ExecutionPolicy Bypass -File .\scripts\verify-baseline.ps1`
- [ ] 涉及数据库时执行 `scripts/verify-mysql.ps1` 或说明未执行原因
- [ ] 涉及页面 / 浏览器行为时执行对应 Playwright 用例或说明未执行原因
- [ ] 文档相对链接与代码路径检查通过
- [ ] 未提交密码、Cookie、Token、私钥或真实业务数据

验证命令与关键输出：

## 风险与后续事项

- 已知限制：
- 后续任务：
