# MySQL 原生实例验证报告

- 验证日期：2026-12-30
- 验证脚本：`scripts/verify-mysql.ps1`
- 集成测试：`src/test/java/com/example/tax/integration/MySqlIntegrationIT.java`
- 配置探针：`src/test/java/com/example/tax/support/DbConfigurationProbe.java`
- 数据库要求：MySQL 8；本轮实测版本为 MySQL 8.0.46。
- 依赖组合：Struts 6.13.0、OGNL 3.3.6、MySQL Connector/J 8.2.0、Protobuf Java 3.25.5。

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

最近一次完整脚本执行于 2026-12-30，使用临时数据目录、随机本地端口和临时数据库账号。实际输出：

```text
Native MySQL 8 verification PASSED.
Version: 8.0.46 | Schema/seed: PASS | db.properties: PASS | TAX_DB_*: PASS | JVM > environment > file: PASS | Integration: 1/1
```

| 验证项 | 结果 |
| --- | --- |
| MySQL 原生版本识别 | 通过，8.0.46 |
| `schema.sql` 建库建表 | 通过 |
| `seed-demo.sql` 导入 | 通过 |
| `db.properties` 连接 | 通过 |
| `TAX_DB_*` 环境变量连接 | 通过 |
| JVM 系统属性 > `TAX_DB_*` > `db.properties` | 通过，配置探针分别验证覆盖关系 |
| `MySqlIntegrationIT` | 通过，1/1 |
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

- JUnit 服务/DAO 测试继续使用 H2 2.2.224 的 MySQL 兼容模式，以便快速重建数据库和隔离每个用例；当前 H2 服务/DAO 回归为 10 个测试类 46/46 通过（2026-12-30 增补 AUTH-07/AUTH-08 后为 38/38；任务 5 增补登录锁定字段及 AUTH-09/10/11 后为 41/41；第 3 轮新增退回次数 `reject_count` 字段及 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01 后为 46/46）。`verify-mysql.ps1` 除验证 schema/seed 外，还会模拟旧库缺少 `reject_count`，连续执行迁移脚本两次并校验历史累计值回填，最终输出 `Legacy-migration: PASS`。
- `MySqlIntegrationIT` 与 `verify-mysql.ps1` 使用真实 MySQL，验证 H2 无法完全覆盖的初始化脚本、驱动、连接配置和实际 SQL 行为。
- `mysql-it` Maven profile 用于只选择 `*IntegrationIT.java`，不改变普通测试的 H2 基线。

## 5. 证据边界

本次结果为 2026-12-30 最终依赖组合下的原生 MySQL 验证，不再保留此前“最终驱动组合未重跑”的旧边界。该验证证明单机隔离 MySQL 8 上的初始化、配置优先级、驱动兼容性与代表性业务查询真实可用；不等同于生产高可用、高并发或跨版本 MySQL 兼容性认证。
