# AI 协作记录（AI_LOG）

- 作者：吴学孟（24 软工 2 班，24110741085）
- 记录范围：2026-12-28 整改（AL-01 至 AL-11；AL-01 至 AL-10 对应初始 7 个提交，AL-11 对应反馈交付 PR #1 `511ec88` 与本次验证补证 PR）
- 课程依据：《Java EE 及高级开发课程设计》教学计划、设计方案（表 3 仓库必备文件、表 9 AI 使用分级规范）、考核内容及评分要点（“AI 使用留痕”A 档标准、表 14 合规判定）、考核大纲、`JAVA EE实验报告要求.docx`
- **我的基本立场**：AI 是我的“候选方案生成器”和“提速工具”，不是技术决策者，更不是代做者。技术边界由我按课程要求确定，方案取舍由我判断，AI 输出由我逐行审查、修改或拒绝，结论只在我完成编译、测试、页面或数据库验证后才成立。
- 合规声明：实验一至三未使用 AI 编程助手；自实验四起使用 Codex（实验四至八为 Codex 桌面版 GPT-5；2026-12-28 整改使用 Codex）。本文件只记录仓库中存在可核实证据的实质性协作（L2），不包含原始敏感提示、密码、令牌、Cookie、Session ID、私钥或私密账号；代码补全、语法查询、报错解释、注释与文档润色、单测骨架等 L1 使用不逐条登记，工具已在 README 声明。
- **与其他材料的关系**：课程对 AI 使用有两条并行要求——本文件（仓库级 `AI_LOG.md`）记录实质性协作的六要素并与提交时间、内容匹配；实验四至八的“prompt 摘要—AI 输出—人工修改—运行验证”四段证据记录在 `实验报告/` 对应报告中，实验八另含 AI 使用总结，答辩另备 AI 使用说明。本文件不重复抄录实验报告内容，只记录仓库级实质性协作。

## 1. 我的 AI 使用方法

### 1.1 五步工作法

1. **先定边界**：每次提示先写死技术栈与禁止项——Java EE 8、`javax.servlet.*`、Tomcat 9、JDK 11、MySQL 8，不接受 Jakarta EE、Tomcat 10+、Spring Boot 3、Vue。
2. **再拆任务**：把问题拆成可独立验证的小改动（一个 DAO、一个索引、一条错误回显链路、一个部署脚本），不把整个模块丢给 AI 一次性生成。
3. **审查候选**：逐行检查兼容性、SQL 注入、越权、敏感数据、证据边界；不接受“看起来对”的输出。
4. **人工修改**：自己改参数绑定、状态条件、回显流程、并发处理与部署脚本，直到能解释每一行为止。
5. **验证并留痕**：跑测试、构建、原生 MySQL、浏览器矩阵，看日志与页面；采纳或拒绝都写清原因，没验证过的不写进结论。

### 1.2 我和 AI 的分工

| 环节 | 我做什么 | AI 做什么 |
| --- | --- | --- |
| 定边界 | 依据课程文档固定技术栈、目录、安全与证据边界 | 在边界内给候选方案 |
| 拆任务 | 决定改哪里、改到什么程度、如何验收 | 生成草稿、对比实现、解释报错 |
| 审查 | 逐行判断是否越界、是否有注入/越权/隐私问题 | — |
| 修改 | 改代码、改配置、改文档表述 | — |
| 验证 | 执行命令、核对页面/日志/数据库、判定通过与否 | — |
| 决策 | 采纳/拒绝、保留什么、删除什么、如何如实记录 | 不参与最终决策 |

### 1.3 分级与留痕口径

| 级别 | 课程定义 | 本仓库处理 |
| --- | --- | --- |
| L1 自由使用 | 代码补全、语法/API 查询、报错解释、注释与文档润色、单元测试骨架 | 不逐条登记；工具与使用范围在 README“AI 工具使用声明”中说明 |
| L2 须声明 | 架构方案比选、需求拆解与用例补全、数据库/接口设计草案、核心业务规则与算法生成、重构方案 | 本文件逐条记录（AL-01 至 AL-11） |
| L3 禁止 | 整包提交 AI 项目、伪造运行结果/测试数据/缺陷记录、AI 代写答辩陈述照读、隐瞒工具使用 | 我未采用；全部结论以真实执行记录为准 |

### 1.4 评分观测点对照

| 课程评分观测点（A 档） | 本文件对应位置 |
| --- | --- |
| `AI_LOG` 条目与提交时间、内容匹配 | 第 3 节条目总览；第 4 节提交与条目逐条匹配核对表 |
| 要素完整，含提示要点与修改说明 | 第 1.1 节五步法；第 6 节 AL-01 至 AL-11 每条均含“我的提示与边界”“我的审查、修改与取舍” |
| 能指出未采纳的 AI 建议及原因 | 每条记录的“我未采纳的 AI 建议及原因”；第 7 节汇总表（17 项） |
| 实质性协作逐条记录，条数与提交匹配 | 11 条 L2 记录覆盖初始 7 个提交、PR #1 `511ec88` 与本次验证补证 PR，逐条对应见第 4 节 |
| README 声明所用 AI 工具（L1 要求） | `README.md`“AI 工具使用声明” |

## 2. 我的关键决策与取舍

| 决策点 | 我的判断与选择 | AI 的角色 | 结果与证据 |
| --- | --- | --- | --- |
| 技术栈 | 坚持 Java EE 8 / `javax.servlet` / Tomcat 9 / JDK 11 / MySQL 8，拒绝平台升级 | AI 曾建议 Tomcat 10、Spring Boot 3 + Vue、更高 JDK，均被我拒绝 | 全仓库无 `jakarta.*`，基线脚本通过（见 `实验报告/实验四`、`实验报告/实验七`） |
| 持久层 | 用 JDBC + `PreparedStatement`，不用 ORM；AI 草稿曾拼接 SQL，被我改掉 | 生成 DAO 草稿 | 列表查询无 SQL 拼接（见 `实验报告/实验四`、`实验报告/实验五`） |
| 统计口径 | 要求由数据库完成聚合，不接受在 Java 侧保留 5 次查询；保留真实退化数据 | 给出 `UNION ALL` 方案与性能脚本 | 5 次查询降为 1 次；性能报告如实记录退化（AL-04） |
| 索引取舍 | 只保留实测有效的待审核索引，其余候选索引撤掉 | 提出多个候选索引 | 待审核 P95 1,005.600→1.196 ms；统计退化如实记录（AL-04） |
| 表单错误 | 要求错误摘要 + 字段锚点 + 自动聚焦 + ARIA + 非法数字原样回显；不把完整表单值放进 Session | 给出摘要与回显实现草稿 | Playwright 覆盖错误摘要与回显（AL-05） |
| 并发注册 | 最小改动修复，不重建工作树、不扩大锁定范围 | 定位到 `replaceRoles` 先删后插的问题 | `UserDao.addRole`，`AuthServiceTest` 通过（AL-06） |
| 验证方式 | 不接受只用 H2，要求原生 MySQL 8 与三浏览器三视口；隔离环境、随机端口、精确清理 | 生成验证脚本与 E2E 用例 | 原生 MySQL 通过；E2E 9/9（AL-07、AL-08） |
| 依赖安全 | 只升级能验证的版本；拒绝未验证的 OGNL 升级；最终仍不得编造结果 | 查询 OSV、给出升级建议 | 最终组合 33/33 Java 测试与 WAR 通过；OSV、MySQL、浏览器专项仍未复测（AL-09、AL-11） |
| 文档证据 | 旧结果不冒充最终复测，不写“全部改善/依赖清零”，不编造未执行项 | 起草文档修订 | 证据边界写清（AL-10） |
| 最终交付复核 | 用户追问后重新按反馈审计，不把“已合并”当作“全部完成” | 指出 AI_LOG 与最终验证缺口并给出补证草案 | 新增 AL-11；最终依赖 Java 测试、WAR 与基线实测通过（AL-11） |
| 部署与报告 | 拒绝 Tomcat 10、拒绝“容器 Running=可用”、废弃早期模拟证据图 | 给出部署与排查建议 | 双向部署成功；报告只保留真实证据（见 `实验报告/实验六` 至 `实验报告/实验八`） |

## 3. 条目总览

| 编号 | 日期 | 级别 | 工具 | 主题 | 对应提交 |
| --- | --- | --- | --- | --- | --- |
| AL-01 | 2026-12-28 09:33 | L2 | Codex | 课程规范与平台要求核对 | `d63324d` |
| AL-02 | 2026-12-28 09:33 | L2 | Codex | 选择性仓库迁移与文档整理 | `d63324d` |
| AL-03 | 2026-12-28 09:33 | L2 | Codex | 默认数据库密码整改与提交前验证 | `d63324d` |
| AL-04 | 2026-12-28 10:49 | L2 | Codex | 统计查询迁移与索引性能分析 | `91ba697` |
| AL-05 | 2026-12-28 10:49 | L2 | Codex | 表单错误摘要、字段回显与可访问性 | `242251b` |
| AL-06 | 2026-12-28 10:50 | L2 | Codex | 并发注册死锁定位与修复 | `59e4ddd` |
| AL-07 | 2026-12-28 10:50 | L2 | Codex | 原生 MySQL 8 验证脚本与集成测试 | `b49f599` |
| AL-08 | 2026-12-28 10:50 | L2 | Codex | 跨浏览器与响应式 E2E 矩阵 | `b49f599` |
| AL-09 | 2026-12-28 10:50 | L2 | Codex | 依赖漏洞查询与版本整改 | `ff44f24` |
| AL-10 | 2026-12-28 10:50 | L2 | Codex | V1.1 验证证据文档化与边界标注 | `3960cec` |
| AL-11 | 2026-12-28 15:58 | L2 | Codex | 反馈交付复核、最终 Java 回归与 AI_LOG 补证 | PR #1 `511ec88`；本次验证补证 PR |

## 4. 提交、PR 与条目匹配核对

| 提交 | 提交时间 | 说明 | 对应条目 |
| --- | --- | --- | --- |
| `d63324d` | 2026-12-28 09:33 | refactor(course): align repository with course deliverables | AL-01 / AL-02 / AL-03 |
| `91ba697` | 2026-12-28 10:49 | perf(statistics): aggregate dashboard metrics in MySQL | AL-04 |
| `242251b` | 2026-12-28 10:49 | fix(forms): add accessible error summaries and safe re-rendering | AL-05 |
| `59e4ddd` | 2026-12-28 10:50 | fix(auth): avoid role cleanup during registration | AL-06 |
| `b49f599` | 2026-12-28 10:50 | test(mysql): add native MySQL and browser verification | AL-07 / AL-08 |
| `ff44f24` | 2026-12-28 10:50 | fix(security): upgrade vulnerable runtime dependencies | AL-09 |
| `3960cec` | 2026-12-28 10:50 | docs(course): document v1.1 verification evidence | AL-10 |
| PR #1 / `511ec88` | 2026-12-28 15:26 | docs(course): address delivery feedback (#1) | AL-11 |
| 本次验证补证 PR | 2026-12-28 15:58 | 补记 AL-11，并以最终依赖组合实跑 33/33 Java 测试、WAR 与基线 | AL-11 |

## 5. 每条记录包含的要素

1. 时间（与提交时间对应）
2. AI 工具
3. 使用级别
4. 对应提交
5. **我的目标与判断**（我为什么要做、我定的标准）
6. **我的提示与边界**（我给 AI 的约束与问题拆解）
7. **AI 给出了什么**（候选输出）
8. **我的审查、修改与取舍**（我采纳、修改、拒绝了什么）
9. **我未采纳的 AI 建议及原因**
10. **我的验证与结论**（我执行的验证与证据边界）
11. **我的产出与证据**

## 6. 详细记录

### AL-01 课程规范与平台要求核对

- **时间**：2026-12-28 09:33
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`d63324d`
- **我的目标与判断**：课程对仓库目录、文档和留痕有明确要求，我要先对齐标准再动文件，避免后面返工；AI 适合帮我提取清单，但哪些材料能进仓库必须由我判断。
- **我的提示与边界**：我让 AI 读取 `课程设计/` 中四份课程文档，列出固定目录、节点交付物、评分观测点与平台要求；并明确原始 Word 和空操作步骤文件只留在本地、不提交。
- **AI 给出了什么**：提取出最低固定结构、六个考核节点、评分观测点和平台仓库命名/操作检查清单。
- **我的审查、修改与取舍**：我逐条对照课程文档确认清单，决定采用课程固定目录作为最低标准；我决定四份原始 Word 和空操作步骤文件保留本地、不纳入提交。
- **我未采纳的 AI 建议及原因**：不把课程原始 Word、空操作步骤文件纳入仓库（课程仓库只提交交付物，原始资料留在本地）；清单之外的输出一律不采纳。
- **我的验证与结论**：仓库根目录与 `docs/` 分类结构核对通过，固定结构文件齐全。
- **我的产出与证据**：确认最低固定结构为 `README.md`、`AI_LOG.md`、`.gitignore`、`docs/需求/`、`docs/设计/`、`docs/测试/`、`db/`、`src/`；证据：`d63324d`、`README.md`“课程交付导航”、`docs/` 目录。

### AL-02 选择性仓库迁移与文档整理

- **时间**：2026-12-28 09:33
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`d63324d`
- **我的目标与判断**：我要把已跟踪的传统 Java EE 项目提升为课程仓库主体，同时不重写 Git 历史、不覆盖本地文件；只做路径与文档整理，不新增功能。
- **我的提示与边界**：我给出可追踪移动范围（`src/`、`db/`、`docs/`、构建与部署配置），要求合并 README、保留实验报告和 `third_party/`，排除课程原始资料、另一技术栈版本、截图和 IDE/构建文件；明确不得重写历史。
- **AI 给出了什么**：迁移路径与文档归类方案；需求规格、架构与 ADR、缺陷回归记录及 README 课程导航草稿。
- **我的审查、修改与取舍**：我按课程要求和仓库现状逐项确定纳入/排除清单，只让 AI 做路径与文档结构整理，不允许新增系统功能；最终提交只包含已跟踪的 Java EE 项目文件。
- **我未采纳的 AI 建议及原因**：未采纳重写 Git 历史或整库重建的方案（我要保留提交历史与本地文件）；未把 `税务业务管理-Spring Boot 3.5 +vue3版本/`、`课程设计/`、`_backups/` 等无关或课程原始资料纳入提交（课程仓库只保留传统 Java EE 8 项目）。
- **我的验证与结论**：迁移后我用 `git status` / `git ls-files` 核对文件范围，并检查文档相对链接。
- **我的产出与证据**：已跟踪文件迁到根目录并按需求、设计、测试归类；新增需求规格、架构与 ADR、缺陷回归记录；合并 README 并建立课程导航；证据：`d63324d`、`.gitignore`、`README.md`。

### AL-03 默认数据库密码整改与提交前验证

- **时间**：2026-12-28 09:33
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`d63324d`
- **我的目标与判断**：我发现仓库中存在可直接使用的默认数据库密码，决定在提交前整改，并验证构建、测试、文档链接和 Compose 挂载都真实可用。
- **我的提示与边界**：我要求密码只能由本地 `.env` 提供，不输出、不提交敏感值；检查暂存区、相对链接和课程必备文件；验证失败必须如实报告，不能拿历史结果充数。
- **AI 给出了什么**：定位 Compose、`.env.docker.example`、启动脚本和部署文档中的默认密码；起草必填变量写法与缺项提示。
- **我的审查、修改与取舍**：我确认 Compose 对 `MYSQL_PASSWORD`、`MYSQL_ROOT_PASSWORD` 使用 `${VAR:?}` 必填表达，示例文件密码留空，`scripts/start-docker.ps1` 增加缺项退出提示；我决定保留公开的虚构演示账号，并要求验证只用本轮实测输出。
- **我未采纳的 AI 建议及原因**：未采纳保留默认口令或提供可直接使用默认密码的方案（仓库不得包含可用凭据）；未采纳把历史页面或 Docker 实库结果当作本轮验证结果（验证必须用本轮实测）。
- **我的验证与结论**：根目录 `mvn clean test`、`mvn clean package` 和基线脚本通过；Compose 缺密码时按预期失败（退出码 1），使用临时非空占位值时配置可展开，确认初始化脚本挂载到 `db/`（未启动数据库容器）。
- **我的产出与证据**：`compose.yaml`、`.env.docker.example`、`scripts/start-docker.ps1`、`DEPLOY.md`/`README.md` 的凭据说明更新；证据：`d63324d`、`docs/测试/defects-regression.md` DEF-010、`scripts/verify-baseline.ps1`。

### AL-04 统计查询迁移与索引性能分析

- **时间**：2026-12-28 10:49
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`91ba697`
- **我的目标与判断**：我不满意工作台与统计页在 Java 侧分 5 次查询再分组汇总，要求把状态计数、金额、类型金额、主体类型金额和月度趋势全部交给 MySQL 聚合，同时保持原有权限范围、状态口径、月度趋势和金额精度不变。
- **我的提示与边界**：我要求对照旧 `StatisticsService` 逻辑逐项核对；用一条多分支 `UNION ALL` 把 5 次查询收敛为 1 次；补空数据范围、缺失月份、除零通过率、月度左闭边界和 `BigDecimal` 精度测试；在 H2/MySQL 兼容脚本和 schema 增加待审核复合索引，并写隔离 MySQL 性能脚本、用 `EXPLAIN ANALYZE` 验证；明确禁止把退化的统计查询写成“全部改善”。
- **AI 给出了什么**：`StatisticsDao` 四分支 `UNION ALL` 实现、`StatisticsService` 可注入 `Clock` 改造、`StatisticsServiceTest` 5 个用例、`scripts/run-mysql-performance.ps1`、性能摘要与报告、`idx_declaration_pending_review`。
- **我的审查、修改与取舍**：我确认数据范围规则不变（管理员/审核员/分析员全量；经办员/只读本人）；多个候选索引经实测后，我决定只保留 `idx_declaration_pending_review (deleted, status, submitted_at, id)`，其余全部撤掉；我接受并保留“统计查询退化”的真实结论，要求写进报告。
- **我未采纳的 AI 建议及原因**：① 其余候选索引（部分未改善目标查询、部分提高统计或筛选成本）→ 撤掉；② 在 Java 层保留多次查询或部分分组汇总 → 不接受，按我的要求统一由数据库聚合；③ “所有查询均改善”的表述 → 不接受，报告如实记录退化。
- **我的验证与结论**：MySQL 8.0.46、100,006 个纳税人、500,012 张申报单；待审核列表 P95 从 1,005.600 ms 降至 1.196 ms；全量统计中位数从 2,940.683 ms 升至 8,393.996 ms；`StatisticsServiceTest` 边界用例已产出（依赖安全升级后我要求停止测试，未再完整重跑该类）。
- **我的产出与证据**：`src/main/java/com/example/tax/dao/StatisticsDao.java`、`src/main/java/com/example/tax/service/StatisticsService.java`、`src/test/java/com/example/tax/service/StatisticsServiceTest.java`、`scripts/run-mysql-performance.ps1`、`docs/测试/mysql-performance-report.md` 与 `docs/测试/mysql-performance-summary.json`；证据：`91ba697`、性能报告与摘要。

### AL-05 表单错误摘要、字段回显与可访问性

- **时间**：2026-12-28 10:49
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`242251b`
- **我的目标与判断**：我要让服务端校验错误在刷新/重定向后仍然可理解、可操作、可访问，动态申报字段的非法输入不能在浏览器中丢失；同时不能把完整敏感表单值塞进 Session。
- **我的提示与边界**：我要求统一错误摘要、字段锚点和自动聚焦；申报/审核错误跨重定向保留；非法服务端数字必须原样回显；为纳税人、申报、审核、用户、角色、申报类型、模板基础字段及 `fields[i].*` 动态字段补 `aria-invalid`、`aria-describedby` 与稳定错误 ID。
- **AI 给出了什么**：`messages.jspf` 可聚焦摘要与字段链接、`app.js` 聚焦逻辑、CSS、`WebUtil.flashFormErrors/consumeFormErrors`、`DeclarationAction`/`ReviewAction`/`ReviewService` 与相关 JSP 改造、出错时数字控件回退为文本输入。
- **我的审查、修改与取舍**：我要求跨重定向只保存字段错误摘要，表单值从已保存草稿回读，不把完整表单值放入 Session；审核退回意见改为服务端 `ValidationException` 并保留原输入；自动化发现提交 `not-a-number` 后数字输入框清空非法文本，我要求把出错控件回退为文本输入以保留原值。
- **我未采纳的 AI 建议及原因**：① 把完整表单值暂存 Session 以跨重定向回显 → 不接受（敏感表单数据不应进入 Session），改为只存字段错误、值从已保存草稿回读；② 仅依赖前端校验或仅顶部提示 → 不接受（刷新丢失、缺少可访问关联），改为服务端校验 + 可聚焦摘要 + ARIA 关联。
- **我的验证与结论**：Playwright 覆盖摘要自动聚焦、摘要链接聚焦字段、非法数字原样回显、空退回意见、重复申报和停用纳税人；九项目矩阵记录为 9/9 通过（依赖升级前的已记录结果，最终依赖组合未重跑）。
- **我的产出与证据**：`messages.jspf`、`app.js`、`app.css`、`WebUtil`、`DeclarationAction`、`ReviewAction`、`ReviewService`、`ReviewServiceTest` 及 7 个表单/详情 JSP；证据：`242251b`、`docs/测试/defects-regression.md` DEF-012 至 DEF-015、跨浏览器报告。

### AL-06 并发注册死锁定位与修复

- **时间**：2026-12-28 10:50
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`59e4ddd`
- **我的目标与判断**：我定位到并发注册时新用户角色关联流程存在数据库锁竞争，要求用最小改动修复，且不能清空或重建当前工作树中的其他整改。
- **我的提示与边界**：我让 AI 检查 `AuthService.register` 与 `UserDao` 的角色关联写入流程，限定只做必要增量修改。
- **AI 给出了什么**：新注册用户已固定为 `VIEWER`，不需要先删除并不存在的旧角色关系；建议在 `UserDao` 增加单一 `addRole`，注册流程只插入 `VIEWER` 关系。
- **我的审查、修改与取舍**：我确认旧流程 `replaceRoles` 的 `DELETE` 会扩大事务锁定范围，决定采用 `UserDao.addRole` 的最小增量修改，保留工作树中其他整改不动。
- **我未采纳的 AI 建议及原因**：① 保留旧流程 `replaceRoles`（先 `DELETE` 再 `INSERT`）→ 不接受（新用户没有角色关系，删除语句扩大锁定范围并带来死锁风险）；② 清空或重建工作树以排除干扰 → 不接受（我要求最小改动、不破坏其他整改）。
- **我的验证与结论**：我本轮的执行记录确认 `AuthServiceTest` 通过，并完成 Maven 打包；当前 `target/surefire-reports` 显示 `AuthServiceTest` 6/6 通过。
- **我的产出与证据**：`UserDao.addRole` 与 `AuthService.register` 增量修复、`AuthServiceTest` 注册与并发用例（AUTH-05、AUTH-06）；证据：`59e4ddd`、`docs/测试/defects-regression.md` DEF-011。

### AL-07 原生 MySQL 8 验证脚本与集成测试

- **时间**：2026-12-28 10:50
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`b49f599`
- **我的目标与判断**：我不接受只用 H2 兼容模式验证，要求用原生 MySQL 8 验证 `schema.sql`、`seed-demo.sql`、配置优先级和真实集成查询，确认部署链路不是“只在我机器上能跑”。
- **我的提示与边界**：我要求启动隔离的 MySQL 8.0.46 临时实例；验证 `db.properties`、`TAX_DB_*` 环境变量与 JVM 系统属性优先级；写 `MySqlIntegrationIT` 与 `DbConfigurationProbe`；脚本结束后只清理本次临时实例，不影响我自己的 MySQL 服务，凭据不落仓库或文档。
- **AI 给出了什么**：`scripts/verify-mysql.ps1`（随机端口、随机临时账号、临时数据目录、`mysql-it` profile）、`DbConfigurationProbe`、`MySqlIntegrationIT` 与 `docs/测试/mysql-native-verification.md`。
- **我的审查、修改与取舍**：我确认临时数据库密码只存在于单次进程环境；清理逻辑只终止命令行明确指向本次 `.work/mysql-native-*` 的进程并删除该临时目录；我要求失败时如实报告。
- **我未采纳的 AI 建议及原因**：① 用 H2 兼容模式替代原生 MySQL 验证 → 不接受（H2 无法完全覆盖真实初始化脚本、驱动与连接配置）；② 把测试凭据写入仓库或文档 → 不接受（凭据只用于单次进程环境）；③ 固定端口或依赖本机 MySQL 服务 → 不接受（改为随机本地端口与临时数据目录）。
- **我的验证与结论**：MySQL 8.0.46 上 `schema.sql` 建库建表、`seed-demo.sql` 导入、`db.properties`、`TAX_DB_*`、JVM > 环境变量 > 文件优先级及 `MySqlIntegrationIT` 均通过（依赖升级前结果；Connector/J 升至 8.2.0 后未再次执行该脚本）。
- **我的产出与证据**：`scripts/verify-mysql.ps1`、`DbConfigurationProbe`、`MySqlIntegrationIT`、`docs/测试/mysql-native-verification.md`；证据：`b49f599`、原生验证报告。

### AL-08 跨浏览器与响应式 E2E 矩阵

- **时间**：2026-12-28 10:50
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`b49f599`
- **我的目标与判断**：我要建立可重复的 Chromium、Firefox、WebKit 三引擎 × 三视口回归，定位真实浏览器差异；同时明确 WebKit 不是真实 Safari、视口不是物理手机，不能夸大结论。
- **我的提示与边界**：我要求用例覆盖登录、注册、权限、纳税人、申报流转、审核、统计、查询、CSV、CSRF、XSS、SQL 注入特征、错误摘要和响应式布局；`scripts/run-e2e.ps1` 每次创建随机端口的隔离 MySQL/Tomcat 临时目录并精确清理；先定位单个失败再回归，不因偶发失败反复全量运行。
- **AI 给出了什么**：`e2e/playwright.config.js`（9 项目）、`e2e/tests/business-flows.spec.js`、`e2e/package.json`/`package-lock.json`、`scripts/run-e2e.ps1` 与跨浏览器报告。
- **我的审查、修改与取舍**：纳税人保存按钮定位限定到保存表单，避免误匹配顶栏“退出”；WebKit 登录后的 Cookie 读取改为先等待进入工作台；会话固定检查改用顶栏 POST 退出表单；增加运行日志敏感值检查；综合业务流程超时调整为 240 秒。
- **我未采纳的 AI 建议及原因**：① 把 WebKit 结果表述为真实 Safari、把视口表述为物理手机 → 不接受（证据边界不成立，报告明确声明）；② 因偶发失败反复全量运行 → 不接受（先定位单项目失败再回归）；③ 用直接 GET 退出做会话固定检查 → 不接受（不符合真实 POST 退出流程，改为顶栏表单提交）。
- **我的验证与结论**：Chromium、Firefox、WebKit × 390×844、768×900、1440×900，9/9 通过（0 失败）；隔离实例及浏览器进程无残留；运行日志敏感值检查通过（依赖升级前结果；最终依赖组合未再次执行浏览器矩阵）。
- **我的产出与证据**：`e2e/` 配置与用例、`scripts/run-e2e.ps1`、`docs/测试/cross-browser-mobile-report.md`；证据：`b49f599`、跨浏览器报告、`e2e/test-results/.last-run.json`。

### AL-09 依赖漏洞查询与版本整改

- **时间**：2026-12-28 10:50
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`ff44f24`
- **我的目标与判断**：我要拿到可核实的依赖漏洞结果，并整改能通过兼容版本解决的高/严重风险；不接受“看起来没问题”或编造的结果。
- **我的提示与边界**：我要求优先使用已有缓存结果，长时间运行不出结果时改用可靠快速方式；按精确版本查询；并明确后续我要求停止测试时不得继续执行或编造结果。
- **AI 给出了什么**：解析 18 个 Maven 运行时依赖的精确版本与 3 个 npm 锁定包；通过 OSV 官方批量接口查询并获取严重度与修复版本；首次发现 22 个 Maven 漏洞记录（4 Critical、14 High、4 Moderate）；建议 Struts 升至 6.13.0、MySQL Connector/J 升至 8.2.0、Protobuf Java 固定到 3.25.5。
- **我的审查、修改与取舍**：我决定只升级能确认兼容且能编译验证的版本；修改 `pom.xml`，通过 `dependencyManagement` 固定 `protobuf-java` 3.25.5；我要求报告保留剩余风险与未复测边界。
- **我未采纳的 AI 建议及原因**：① 升级 OGNL 到 3.4.13 → 不接受（与 Struts 6.13.0 的兼容性未验证，且我已要求停止继续测试）；② 把 `npm audit` 连接被重置记为通过 → 不接受（未真实完成，不记为通过，npm 结果来自 OSV）；③ 宣称“依赖清零” → 不接受（最终依赖组合未重新扫描，保留剩余风险）；④ 继续执行 OSV、JUnit、原生 MySQL 或浏览器矩阵 → 按我的要求停止，不编造结果。
- **我的验证与结论**：`mvn -q -DskipTests compile` 通过；当前 `mvn dependency:tree` 实测 `protobuf-java` 解析为 3.25.5；本条目执行时只完成编译，当时未再次执行 OSV、JUnit、原生 MySQL 或浏览器矩阵，不宣称依赖清零。后续对最终组合补做的 Java 回归见 AL-11。
- **我的产出与证据**：`pom.xml` 依赖整改；`docs/测试/security-test-report.md`；证据：`ff44f24`、安全测试报告。

### AL-10 V1.1 验证证据文档化与边界标注

- **时间**：2026-12-28 10:50
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交**：`3960cec`
- **我的目标与判断**：我要把本轮验证证据同步到 README 与 `docs/`，让每条结论都能按提交时间线核对；同时把“历史结果”和“最终依赖组合未复测”的边界写清楚。
- **我的提示与边界**：我要求更新 `README.md`、`AI_LOG.md`、`changelog.md`、测试/性能/安全报告及需求、架构、数据库、开发文档；不把旧结果冒充最终复测，不写“全部改善”或“依赖清零”，不编造未执行项。
- **AI 给出了什么**：12 个文档文件的修订（+455/−126）；新增跨浏览器、MySQL 原生、安全三份报告；更新缺陷回归 DEF-011 至 DEF-017、测试计划增量证据与架构/数据库设计说明。
- **我的审查、修改与取舍**：我逐条确认每个结论对应的证据边界；保留 30/30 历史基线并注明本轮新增测试代码；按本轮真实结果重写 `AI_LOG.md` 为可核实条目。
- **我未采纳的 AI 建议及原因**：① 把依赖升级前的 9/9 与原生 MySQL 结果写成最终依赖组合复测结论 → 不接受（时间线不符，报告保留边界说明）；② 隐去待审核索引导致的统计查询退化或写成“全部改善” → 不接受（与实测不符）；③ 把未执行的物理真机、真实 Safari 或第三方渗透测试写成已完成 → 不接受（不编造未执行项）。
- **我的验证与结论**：README“课程交付导航”12 项链接全部存在且被 Git 跟踪；`git show --stat 3960cec` 为 12 个文件；`target/surefire-reports` 为 33/33 通过；`e2e/test-results/.last-run.json` 为 passed。
- **我的产出与证据**：README、AI_LOG、changelog、测试计划、缺陷回归、三份新增报告及需求/设计文档同步更新；证据：`3960cec`、`README.md`、`docs/测试/` 与 `docs/设计/` 相关文件。

### AL-11 反馈交付复核、最终 Java 回归与 AI_LOG 补证

- **时间**：2026-12-28 15:58
- **AI 工具**：Codex
- **使用级别**：L2 须声明
- **对应提交 / PR**：PR #1 合并提交 `511ec88`；本次验证补证随对应 PR 交付。
- **我的目标与判断**：用户追问是否确已满足要求后，我要求按原反馈重新审计，不接受“已经合并”作为充分证据；同时检查本次 AI 整改是否写入 `AI_LOG.md`，并在最终依赖组合上真实重跑 Java 验证。
- **我的提示与边界**：逐项核对范围外表述、纯文本架构图、ADR、数据库索引说明、AI 文件路径、性能脚本、Struts/JUnit 版本和 PR 记录；真实执行 `mvn clean package` 与 Java EE 8 基线检查；未重跑的原生 MySQL、浏览器矩阵和 OSV 必须继续标为未复测，禁止把 33 项 Java 结果扩大解释为完整回归。
- **AI 给出了什么**：指出 `AI_LOG.md` 尚未记录 PR #1/`511ec88`，且“最终依赖组合仅编译”的证据状态已被本次实跑更新；建议新增 AL-11，并同步 README、测试计划、安全报告、缺陷回归、变更记录、开发文档和版本基线。
- **我的审查、修改与取舍**：接受基于真实命令输出的补证，保留 33/33 的准确范围；将 OSV、原生 MySQL 和九项目浏览器矩阵继续单列为未复测；新增 `.github/pull_request_template.md` 后通过真实 PR #1 合并，并在合并后同步 `main`、删除已合并分支与无关工具目录。
- **我未采纳的 AI 建议及原因**：① 把本轮 `mvn clean package` 33/33 写成“最终依赖组合完整回归” → 不接受（没有重跑 MySQL、浏览器和 OSV）；② 只补文字不重新执行命令 → 不接受（不能把历史 33/33 冒充最终组合）；③ 为满足 PR 要求而伪造历史记录或重写提交 → 不接受（新增真实 PR 和模板，历史保持可追溯）。
- **我的验证与结论**：`mvn clean package` 实测 33/33 通过，0 失败、0 错误、0 跳过，成功生成 `target/tax-business-system.war`；`scripts/verify-baseline.ps1` 输出 `Java EE 8 baseline check PASSED`；PR #1 已合并为 `511ec88`，本地与远端 `main` 一致、工作树干净。原生 MySQL、九项目浏览器矩阵和最终 OSV 重扫仍未按最终依赖组合执行。
- **我的产出与证据**：README、AI_LOG、测试计划、安全测试报告、缺陷回归记录、变更记录、开发文档与版本基线；证据：最终组合 Maven 输出、`target/surefire-reports/*.txt`、WAR、基线脚本、PR #1 与合并提交 `511ec88`。

## 7. 我未采纳的 AI 建议汇总

| 编号 | AI 建议 / 输出 | 我未采纳的原因 | 我的处置 / 替代方案 |
| --- | --- | --- | --- |
| AL-02 | 重写 Git 历史或整库重建 | 我要保留提交历史与本地文件 | 使用可追踪移动并选择性纳入已跟踪文件 |
| AL-03 | 保留默认数据库口令或提供可用默认密码 | 仓库不得包含可用凭据 | Compose 必填变量、示例留空、启动脚本缺项退出 |
| AL-04 | 其余候选索引 | 未改善目标查询或提高统计/筛选成本 | 仅保留 `idx_declaration_pending_review` |
| AL-04 | Java 侧保留多次查询/部分分组 | 我要求由数据库完成聚合 | `StatisticsDao` 单条 `UNION ALL` |
| AL-04 | “所有查询均改善”的结论 | 与实测不符 | 报告如实记录统计查询退化 |
| AL-05 | 完整表单值暂存 Session 以回显 | 敏感表单数据不应进入 Session | 只存字段错误，值从已保存草稿回读 |
| AL-05 | 仅前端校验或仅顶部提示 | 刷新丢失、缺少可访问关联 | 服务端校验 + 可聚焦摘要 + ARIA 关联 |
| AL-06 | 保留 `replaceRoles` 先删后插 | 新用户无旧关系，扩大锁定范围 | 单一 `addRole` 只插入 `VIEWER` 关联 |
| AL-07 | 用 H2 替代原生 MySQL 验证 | 无法覆盖真实初始化/驱动/连接配置 | 原生 MySQL 8.0.46 隔离实例验证 |
| AL-07 | 测试凭据写入仓库或文档 | 凭据泄露风险 | 随机临时密码仅用于单次进程环境 |
| AL-08 | 把 WebKit 写成真实 Safari、视口写成物理手机 | 证据边界不成立 | 报告明确声明模拟边界 |
| AL-08 | 用直接 GET 退出做会话检查 | 不符合真实 POST 退出流程 | 改用顶栏 POST 退出表单 |
| AL-09 | 升级 OGNL 到 3.4.13 | 与 Struts 6.13.0 兼容性未验证，且我已要求停止测试 | 保留现状并记录剩余风险 |
| AL-09 | 把 `npm audit` 连接重置记为通过 | 未真实完成 | 不记为通过，npm 结果来自 OSV |
| AL-09 | 宣称依赖清零 | 最终组合未重新扫描 | 报告保留剩余风险与未复测边界 |
| AL-10 | 旧结果冒充最终复测或写“全部改善” | 时间线与实测不符 | 保留历史结果说明与最终未复测边界 |
| AL-11 | 把最终依赖组合的 33 项 Java 测试扩写为“完整回归” | 原生 MySQL、浏览器矩阵与 OSV 未重跑 | 分开记录已通过的 Java/WAR/基线结果与仍缺的三项专项复测 |

## 8. 我的验证状态与证据边界

| 验证项 | 状态 | 证据 |
| --- | --- | --- |
| 历史 Java 自动化基线 | 30/30 通过（依赖升级前） | `docs/测试/test-plan.md` |
| 最终依赖组合 Java 测试 | 33/33 通过（9 个测试类，0 失败、0 错误、0 跳过） | 2026-12-28 15:58 `mvn clean package`；`target/surefire-reports/*.txt` |
| 最终依赖组合 WAR 与基线 | WAR 构建成功；Java EE 8 baseline check PASSED | `target/tax-business-system.war`；`scripts/verify-baseline.ps1` |
| Playwright 三浏览器 × 三视口 | 9/9 通过（依赖升级前） | `docs/测试/cross-browser-mobile-report.md`；`e2e/test-results/.last-run.json` |
| 原生 MySQL 8 验证 | 通过（依赖升级前） | `docs/测试/mysql-native-verification.md` |
| MySQL 性能基准 | 已执行并记录取舍 | `docs/测试/mysql-performance-report.md`；`mysql-performance-summary.json` |
| 依赖扫描 | 首轮 22 条记录；最终组合未重扫 | `docs/测试/security-test-report.md` |
| 最终依赖组合专项复测 | Java、WAR、基线已通过；OSV、原生 MySQL、九项目浏览器矩阵未重跑 | 不宣称依赖清零，不把升级前结果冒充最终专项复测 |

实验四至八的 AI 使用证据（prompt 摘要—AI 输出—人工修改—运行验证）见 `实验报告/` 对应报告，不在本文件重复抄录；答辩用 AI 使用说明另行准备。

## 9. 源码与脚本路径索引

为避免 `AI_LOG.md` 中的模块简称脱离仓库位置，主要产出按下表追溯到完整路径：

| 记录中的对象 | 仓库相对路径 |
| --- | --- |
| `StatisticsDao` | `src/main/java/com/example/tax/dao/StatisticsDao.java` |
| `StatisticsService` | `src/main/java/com/example/tax/service/StatisticsService.java` |
| `StatisticsServiceTest` | `src/test/java/com/example/tax/service/StatisticsServiceTest.java` |
| `AuthService` | `src/main/java/com/example/tax/service/AuthService.java` |
| `AuthServiceTest` | `src/test/java/com/example/tax/service/AuthServiceTest.java` |
| `DeclarationAction` | `src/main/java/com/example/tax/action/DeclarationAction.java` |
| `ReviewAction` | `src/main/java/com/example/tax/action/ReviewAction.java` |
| `ReviewService` | `src/main/java/com/example/tax/service/ReviewService.java` |
| `ReviewServiceTest` | `src/test/java/com/example/tax/service/ReviewServiceTest.java` |
| `WebUtil` | `src/main/java/com/example/tax/util/WebUtil.java` |
| `messages.jspf` | `src/main/webapp/WEB-INF/views/common/messages.jspf` |
| `app.js` | `src/main/webapp/assets/js/app.js` |
| `app.css` | `src/main/webapp/assets/css/app.css` |
| `DbConfigurationProbe` | `src/test/java/com/example/tax/support/DbConfigurationProbe.java` |
| `MySqlIntegrationIT` | `src/test/java/com/example/tax/integration/MySqlIntegrationIT.java` |
| MySQL 原生验证脚本 | `scripts/verify-mysql.ps1` |
| MySQL 性能脚本 | `scripts/run-mysql-performance.ps1` |
| 浏览器隔离验证脚本 | `scripts/run-e2e.ps1` |
| Struts 路由 | `src/main/resources/struts.xml` |
| 数据库结构 / 演示数据 | `db/schema.sql`、`db/seed-demo.sql` |

## 10. 合规声明

- 本文件不包含明文密码、数据库凭据、Cookie、Session ID、令牌、私钥、代理地址或原始敏感提示；文中出现的演示账号与虚构数据均来自 README 公开的课程演示配置。
- 我未发生 L3 禁止行为：未整包提交 AI 生成项目，未伪造运行结果、测试数据或缺陷记录，未由 AI 代写答辩陈述照读，未隐瞒工具使用。
- 所有“通过/已修复/已优化”结论均对应我执行的提交、命令输出、测试报告或页面证据；无法复现或未执行的项已在第 8 节明确标注边界。
