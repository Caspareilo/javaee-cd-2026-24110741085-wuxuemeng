# MySQL 原生实例验证报告

- 验证日期：2026-12-28
- 验证脚本：`scripts/verify-mysql.ps1`
- 集成测试：`src/test/java/com/example/tax/integration/MySqlIntegrationIT.java`
- 配置探针：`src/test/java/com/example/tax/support/DbConfigurationProbe.java`
- 数据库要求：MySQL 8；本轮实测版本为 MySQL 8.0.46。

## 1. 验证目标

本验证不使用 H2 兼容模式，而是启动仓库 `.work` 中的原生 MySQL 8，确认：

1. `db/schema.sql` 可在空数据目录执行；
2. `db/seed-demo.sql` 可导入完整虚构演示数据；
3. 应用可通过 `db.properties` 建立连接；
4. 应用可通过 `TAX_DB_*` 环境变量建立连接；
5. 配置优先级为 JVM 系统属性优先于环境变量，环境变量优先于 `db.properties`；
6. 真实 MySQL 上可完成登录、纳税人查询、本人申报查询和统计聚合；
7. 脚本结束后只清理本次创建的临时实例，不影响开发者自己的 MySQL 服务。

## 2. 执行结果

最近一次完整脚本执行使用临时数据目录、随机本地端口和临时数据库账号，实际结果如下：

| 验证项 | 结果 |
| --- | --- |
| MySQL 原生版本识别 | 通过，8.0.46 |
| `schema.sql` 建库建表 | 通过 |
| `seed-demo.sql` 导入 | 通过 |
| `db.properties` 连接 | 通过 |
| `TAX_DB_*` 环境变量连接 | 通过 |
| JVM 系统属性 > `TAX_DB_*` > `db.properties` | 通过，配置探针分别验证覆盖关系 |
| `MySqlIntegrationIT` | 通过 |
| 真实登录 | 通过 |
| 纳税人查询 | 通过 |
| 经办人本人申报查询 | 通过 |
| 统计聚合 | 通过 |

临时实例停止后，`verify-mysql.ps1` 仅终止命令行明确指向本次 `.work/mysql-native-*` 目录的进程并删除该临时目录，不停止开发者自行维护的其他 MySQL 实例。

## 3. 配置优先级

应用数据库配置按以下顺序解析，高优先级值覆盖低优先级值：

```text
JVM 系统属性（-Dtax.db.*）
    > TAX_DB_* 环境变量
    > db.properties
```

脚本没有把真实凭据写入仓库或文档；临时实例密码只在单次进程环境中使用。

## 4. 与自动化数据库测试的关系

- JUnit 服务/DAO 测试继续使用 H2 2.2.224 的 MySQL 兼容模式，以便快速重建数据库和隔离每个用例。
- `MySqlIntegrationIT` 与 `verify-mysql.ps1` 使用真实 MySQL，验证 H2 无法完全覆盖的初始化脚本、驱动、连接配置和实际 SQL 行为。
- `mysql-it` Maven profile 用于只选择 `*IntegrationIT.java`，不改变普通测试的 H2 基线。

## 5. 证据边界

上述结果为 2026-12-28 已完成的原生 MySQL 验证。此后按用户要求停止重复测试；在依赖安全整改中 MySQL Connector/J 从 8.0.33 升至 8.2.0，最终驱动组合尚未再次执行本脚本。因此该报告证明原生 MySQL 验证链路和此前结果真实可用，但不把旧驱动运行结果冒充最终依赖组合的复测结论。
