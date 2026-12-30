# MySQL 统计聚合与索引性能报告

- 验证日期：2026-12-30（当前最终基线重跑）
- 数据库：MySQL 8.0.46，`REPEATABLE-READ`
- 环境：Windows 11、InnoDB、128 MiB buffer pool、本地隔离实例
- 原始数据：[mysql-performance-summary.json](mysql-performance-summary.json)
- 本轮证据：[运行日志](evidence/mysql-performance/run-2026-12-30.log)、[EXPLAIN ANALYZE 摘录](evidence/mysql-performance/explain-statistics.txt)、截图 `evidence/mysql-performance/01-powershell-run.png`、`02-summary-json.png`、`03-performance-report.png`
- 统计退化治理实验证据：[治理前后对比](evidence/mysql-performance/04-statistics-before-after.png)、`statistics-before.json`、`statistics-after.json`、`statistics-rejected-a.json`、`statistics-before-explain.txt`、`statistics-after-explain.txt`、`statistics-rejected-a-explain.txt`、`statistics-before-after.csv`
- 结论：统计已迁移为一条数据库聚合 SQL；唯一新增并保留的索引显著改善待审核列表，但使全量统计查询变慢。2026-12-30 已在当前最终基线（Struts 6.13.0、OGNL 3.3.6、Connector/J 8.2.0、Protobuf 3.25.5）上重跑 500,000 量级基准，并随后通过独立实验用统计查询索引提示缓解退化（见 §8）；残余风险与边界仍保留。

## 1. 数据规模

| 对象 | 行数 |
| --- | ---: |
| 用户 | 6 |
| 纳税人 | 100,006 |
| 申报单 | 500,012 |

数据规模与 AL-04 历史实测一致；本轮为重新生成数据后的独立重跑，不是复用旧 JSON。

## 2. 测试方法

`scripts/run-mysql-performance.ps1` 在临时 MySQL 8.0.46 实例中导入上述数据，分别执行：

1. 不包含候选索引的基线阶段；
2. 创建并分析索引后的阶段；
3. 每阶段执行 15 个样本，报告中位数与 P95（统计查询 9 个样本）；
4. 统计查询执行 1 次预热，其余查询执行 3 次预热；
5. 保存 9 个代表查询的 `EXPLAIN ANALYZE` 输出和索引清单。

本轮执行命令（2026-12-30 09:40:51–09:45:58）：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run-mysql-performance.ps1
```

该测试是单机隔离环境中的数据库查询基准，不等同于生产容量测试，也不包含网络、浏览器渲染和完整 JVM 请求耗时。

## 3. 统计迁移结果

`StatisticsDao` 使用一条 `UNION ALL` 查询返回状态计数、非撤回金额、类型金额、主体类型金额和月度趋势，数据库负责 `COUNT`、`SUM` 与分组聚合。

- 应用层统计查询次数：5 次降为 1 次；
- 管理员、审核员、分析员继续统计全量数据；
- 经办员和只读用户继续只统计本人创建的申报；
- 状态计数包含 `WITHDRAWN`，金额列排除 `WITHDRAWN`，月度趋势保留全部状态。

`StatisticsServiceTest` 覆盖空范围、无数据月份、除零通过率、月度左闭边界和 `BigDecimal` 精度边界。

## 4. 查询结果（2026-12-30 重跑）

单位为毫秒。基线阶段使用执行计划自然选择的原索引；索引阶段包含新增的待审核索引。

| 查询 | 基线中位数 | 索引后中位数 | 基线 P95 | 索引后 P95 |
| --- | ---: | ---: | ---: | ---: |
| 登录角色查询 | 0.096 | 0.260 | 0.203 | 0.565 |
| 纳税人搜索 | 0.098 | 0.133 | 0.198 | 0.251 |
| 经办员申报列表 | 0.223 | 0.433 | 0.459 | 1.124 |
| 状态筛选 | 0.205 | 0.394 | 0.509 | 1.180 |
| 待审核列表 | 612.089 | 0.515 | 726.025 | 1.584 |
| 重复申报检查 | 0.142 | 0.263 | 0.225 | 0.889 |
| 全量统计聚合 | 3,933.281 | 13,324.216 | 5,338.990 | 15,947.957 |
| 经办员统计聚合 | 2,820.338 | 3,404.565 | 4,053.960 | 4,211.473 |
| CSV 范围查询 | 16.258 | 14.797 | 18.561 | 15.825 |

待审核列表中位数下降约 99.92%（612.089 → 0.515 ms），P95 从 726.025 ms 降至 1.584 ms。部分小查询存在不足 1 ms 的波动，不作为显著退化结论。

## 5. 索引取舍

唯一新增并保留的索引为：

```sql
idx_declaration_pending_review (deleted, status, submitted_at, id)
```

它同时覆盖待审核列表的过滤顺序与排序键。其他候选索引因没有改善目标查询或在统计、筛选场景导致扫描成本上升而未保留，也没有写入最终 schema。

新增索引使全量统计聚合的中位数由 3,933.281 ms 上升至 13,324.216 ms，经办员统计由 2,820.338 ms 上升至 3,404.565 ms。`EXPLAIN ANALYZE`（见 `evidence/mysql-performance/explain-statistics.txt`）显示优化器在统计查询中选择了新索引扫描 `deleted=0` 前缀（`Index lookup on tax_declaration using idx_declaration_pending_review (deleted=0)`），而非全表或原状态索引。本课程保留该索引以解决实际待审核列表的全表排序问题；随后在 §8 用统计查询专用索引提示缓解该退化，未删除索引、未改写任务 1 的原始测量数据。

## 6. 与 AL-04（2026-12-28）历史实测的关系

AL-04 是历史时点记录，保留在 `AI_LOG.md` AL-04 与变更记录中，数字不篡改。两轮数据在相同数据规模与相同脚本下都得到同一结论方向：

| 指标 | AL-04（2026-12-28） | 本轮重跑（2026-12-30） |
| --- | ---: | ---: |
| 待审核中位数（基线 → 索引后） | 765.405 → 0.287 ms | 612.089 → 0.515 ms |
| 待审核 P95（基线 → 索引后） | 1,005.600 → 1.196 ms | 726.025 → 1.584 ms |
| 全量统计中位数（基线 → 索引后） | 2,940.683 → 8,393.996 ms | 3,933.281 → 13,324.216 ms |
| 经办员统计中位数（基线 → 索引后） | 1,965.495 → 2,195.310 ms | 2,820.338 → 3,404.565 ms |

两轮绝对毫秒数受本机负载与磁盘状态影响而不同；待审核索引改善、全量统计因优化器选择新索引而退化的结论在两轮中一致。

## 7. 限制

- 未在公网、生产数据或不同磁盘配置上复测；
- 128 MiB buffer pool 与单机测试结果只代表本轮环境；
- 未将本报表述为正式容量压测或 SLA 承诺；
- 统计查询退化（DEF-016）已通过 §8 的查询提示缓解，属于单机隔离实测范围内的缓解，不等同于生产容量结论。

## 8. 统计查询退化治理（2026-12-30）

在任务 1 重跑发现全量统计退化后，按“先独立实验、满足验收条件才改生产 SQL”的顺序验证了两个候选方案；所有实验仍使用 `scripts/run-mysql-performance.ps1` 在真实 MySQL 8.0.46 上重新生成 100,006 个纳税人、500,012 张申报单，仅对索引阶段的 `statistics_global` / `statistics_clerk` 添加 `IGNORE INDEX` 提示。

| 方案 | 提示 | statistics_global 中位数（基线 → 索引阶段） | 判定 |
| --- | --- | ---: | --- |
| 治理前（任务 1 重跑） | 无 | 3,933.281 → 13,324.216 ms | 退化 |
| 候选 A | `IGNORE INDEX (idx_declaration_pending_review)` | 3,235.225 → 6,946.463 ms | 拒绝：仍退化（优化器转而使用 `idx_declaration_taxpayer_period`） |
| 候选 B（采用） | `IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)` | 3,103.549 → 3,086.136 ms | 接受 |

候选 B 同轮实测（中位数 / P95，ms）：

| 查询 | 基线 | 索引阶段（含提示） |
| --- | ---: | ---: |
| 待审核列表 | 785.791 / 906.406 | 0.240 / 0.897 |
| 全量统计聚合 | 3,103.549 / 3,198.755 | 3,086.136 / 3,235.748 |
| 经办员统计聚合 | 2,109.432 / 2,427.402 | 1,549.101 / 1,624.610 |

验收对照：待审核列表未明显退化（中位数 0.240 ms，P95 0.897 ms）；全量统计中位数 3,086.136 ms 已回落到历史基线 2,940.683 ms 附近（约 +4.9%）；经办员统计未退化（1,549.101 ms，低于同轮基线与任务 1 索引后的 3,404.565 ms）；`StatisticsServiceTest` 5/5 通过；实验当时 `mvn clean package` 36/36 通过（任务 3 增补后 38/38；任务 5 增补登录锁定用例后 41/41；第 3 轮增补业务规则用例后最终 46/46）。

实现：`StatisticsDao` 对四条聚合分支在 MySQL 连接上追加 `IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)`；H2 测试库不支持该语法，因此仅在数据库产品名为 MySQL 时输出。`scripts/run-mysql-performance.ps1` 新增 `-StatisticsIndexHint` 参数（默认 `none` 保持原行为），便于复现实验。

边界：候选 B 的索引阶段基线中位数（3,103.549 ms）与本机前一轮（3,933.281 ms）存在波动；本轮只证明固定 hint 在单机隔离数据集上把全量统计带到接近历史基线的水平，未做汇总表/缓存等结构性优化，也不构成生产 SLA 结论。证据见 `docs/测试/evidence/mysql-performance/` 中的治理文件。
