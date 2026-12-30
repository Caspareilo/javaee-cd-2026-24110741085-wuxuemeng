# AI 协作记录（AI_LOG）

- 作者：吴学孟（24 软工 2 班，24110741085）
- 记录范围：2026-12-28 整改（AL-01 至 AL-11；AL-01 至 AL-10 对应初始 7 个提交，AL-11 对应反馈交付 PR #1 `511ec88` 与验证补证 PR #2 `d024734`）；2026-12-30 第 2 轮反馈整改（AL-12，基于 `main` 的 `d024734` 新建 `fix/feedback-round2` 分支，PR #3 已合并为 `b9dd1df`）；2026-12-30 后续审计整改（AL-13 至 AL-19，分别经 PR #5 至 PR #11 合并到 `main`）；2026-12-30 第 3 轮评审整改（AL-20 提交 `5153331`，AL-21 闭环补丁 `486e30b` 与记录提交 `b913e1f`，经 PR #12 合并为 `6969e3a`；PPT 按用户要求暂缓）
- 课程依据：《Java EE 及高级开发课程设计》教学计划、设计方案（表 3 仓库必备文件、表 9 AI 使用分级规范）、考核内容及评分要点（“AI 使用留痕”A 档标准、表 14 合规判定）、考核大纲、`JAVA EE实验报告要求.docx`
- **我的基本立场**：AI 是我的“候选方案生成器”和“提速工具”，不是技术决策者，更不是代做者。技术边界由我按课程要求确定，方案取舍由我判断，AI 输出由我逐行审查、修改或拒绝，结论只在我完成编译、测试、页面或数据库验证后才成立。
- 合规声明：实验一至三未使用 AI 编程助手；自实验四起使用 Codex（实验四至八为 Codex 桌面版 GPT-5；2026-12-28 整改使用 Codex；2026-12-30 第 2 轮反馈整改使用 Freecode 编程代理）。本文件只记录仓库中存在可核实证据的实质性协作（L2），不包含原始敏感提示、密码、令牌、Cookie、Session ID、私钥或私密账号；代码补全、语法查询、报错解释、注释与文档润色、单测骨架等 L1 使用不逐条登记，工具已在 README 声明。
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
| L2 须声明 | 架构方案比选、需求拆解与用例补全、数据库/接口设计草案、核心业务规则与算法生成、重构方案 | 本文件逐条记录（AL-01 至 AL-21） |
| L3 禁止 | 整包提交 AI 项目、伪造运行结果/测试数据/缺陷记录、AI 代写答辩陈述照读、隐瞒工具使用 | 我未采用；全部结论以真实执行记录为准 |

### 1.4 评分观测点对照

| 课程评分观测点（A 档） | 本文件对应位置 |
| --- | --- |
| `AI_LOG` 条目与提交时间、内容匹配 | 第 3 节条目总览；第 4 节提交与条目逐条匹配核对表 |
| 要素完整，含提示要点与修改说明 | 第 1.1 节五步法；第 6 节 AL-01 至 AL-21 每条均含“我的提示与边界”“我的审查、修改与取舍” |
| 能指出未采纳的 AI 建议及原因 | 每条记录的“我未采纳的 AI 建议及原因”；第 7 节汇总表（按条目汇总） |
| 实质性协作逐条记录，条数与提交匹配 | 21 条 L2 记录（AL-01 至 AL-21）覆盖初始 7 个提交、PR #1 `511ec88`、PR #2 `d024734`、PR #3 `b9dd1df`、后续 PR #4 至 PR #11，以及第 3 轮提交 `5153331`、闭环补丁 `486e30b`、记录提交 `b913e1f` 和 PR #12 合并提交 `6969e3a`，逐条对应见第 4 节 |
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
| 验证方式 | 不接受只用 H2，要求原生 MySQL 8 与跨浏览器三视口；隔离环境、随机端口、精确清理 | 生成验证脚本与 E2E 用例 | 历史时点：原生 MySQL 通过；E2E 9/9（AL-07、AL-08，依赖升级前结果）；第 2 轮扩为四引擎 12/12（AL-12） |
| 依赖安全 | 只升级能验证的版本；拒绝未验证的 OGNL 升级；最终仍不得编造结果 | 查询 OSV、给出升级建议 | AL-09/AL-11 时点：最终组合 33/33 Java 与 WAR 通过，OSV/MySQL/浏览器专项未复测；已由 AL-12 于 2026-12-30 更新为 36/36、原生 MySQL 通过、12 项 E2E 通过，OSV 剩 1 条 Struts 适用性公告；后续 AL-15/AL-17 增至 41/41（见第 8 节） |
| 文档证据 | 旧结果不冒充最终复测，不写“全部改善/依赖清零”，不编造未执行项 | 起草文档修订 | 证据边界写清（AL-10） |
| 最终交付复核 | 用户追问后重新按反馈审计，不把“已合并”当作“全部完成” | 指出 AI_LOG 与最终验证缺口并给出补证草案 | 新增 AL-11；最终依赖 Java 测试、WAR 与基线实测通过（AL-11） |
| 部署与报告 | 拒绝 Tomcat 10、拒绝“容器 Running=可用”、废弃早期模拟证据图 | 给出部署与排查建议 | 双向部署成功；报告只保留真实证据（见 `实验报告/实验六` 至 `实验报告/实验八`） |
| 第 2 轮反馈整改 | 按反馈逐项核实并真实修复；反馈与仓库不符处按源码记录，不重造历史、不伪造 PR/Safari | 定位分层、申报边界、种子链、Edge 矩阵与依赖问题并提交差异 | 注销审计下沉 Service；DECL-05/06、REVIEW-05；种子 7 审核/14 日志；12/12 浏览器；OSV 剩 1 条 Struts 适用性公告（AL-12） |
| 第 2 轮最终验证 | 依赖变更后必须重跑 Java、构建、基线、原生 MySQL、浏览器矩阵和 OSV | 执行命令并同步报告，保留真实边界 | 36/36、基线通过、MySQL 8.0.46 通过、E2E 12 passed、OSV 24 依赖 1 条记录（AL-12） |
| 第 3 轮评审整改 | 按评语补齐纳税人状态机、金额与草稿强校验、退回上限、分页 offset/limit、登录错误码与管理员重置密码二次验证、JSP 转义；PPT 暂不动 | 定位真实服务/DAO/异常体系/JSP，补充规则与回归用例并同步文档 | 新增 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01；46/46 通过；文档一致性 33 项通过（AL-20） |
| 第 3 轮闭环复核 | 不把“新库测试通过”等同于旧卷升级和非整页 offset 正确；迁移必须保留旧数据并可重复执行 | 对旧表删列后连续执行迁移两次，以非整页偏移查询原序列并核对累计种子值 | `486e30b`；H2 46/46；原生 MySQL `Legacy-migration: PASS`、Integration 1/1（AL-21） |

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
| AL-11 | 2026-12-28 15:58 | L2 | Codex | 反馈交付复核、最终 Java 回归与 AI_LOG 补证 | PR #1 `511ec88`；PR #2 |
| AL-12 | 2026-12-30 | L2 | Freecode | 第 2 轮反馈整改、最终依赖复测与证据对齐 | `e3aa066`、`d30469a`；PR #3 `b9dd1df` |
| AL-13 | 2026-12-30 | L2 | Freecode | 500,000 行 MySQL 性能基准在当前最终基线重跑 | 分支 `perf/mysql-benchmark-rerun`；PR #5 合并 `aa826c9` |
| AL-14 | 2026-12-30 | L2 | Freecode | 统计查询退化治理的独立索引提示实验 | `19f8bbf`、`31ac074`；PR #6 |
| AL-15 | 2026-12-30 | L2 | Freecode | 注销审计用例与 Action 分层边界检查 | `3cb7197`；PR #7 |
| AL-16 | 2026-12-30 | L2 | Freecode | 文档一致性与真实测试数量校验脚本 | `df4726d`、`e4a4156`；PR #8 |
| AL-17 | 2026-12-30 | L2 | Freecode | 登录失败短时锁定与生产部署安全边界 | `4abc561`；PR #9 |
| AL-18 | 2026-12-30 | L2 | Freecode | 启动脚本自动准备本地 .env 与仓库清理 | `5dbdd10`；PR #10 |
| AL-19 | 2026-12-30 | L2 | Freecode | 修复旧 Docker 数据卷导致的登录/工作台 500 | `6a5f679`；PR #11 |
| AL-20 | 2026-12-30 | L2 | Freecode | 第 3 轮评审整改：业务规则、接口一致性、安全与测试 | `5153331` |
| AL-21 | 2026-12-30 | L2 | Codex | 第 3 轮闭环：旧库迁移、种子累计值与真实零基分页 | `486e30b` |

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
| PR #2 / `d024734` | 2026-12-28 15:58 | docs(verification): record final Java regression (#2) | AL-11 |
| `fix/feedback-round2` 本轮提交 | 2026-12-30 | fix(feedback-round2): harden declaration rules, audit layering and verification；docs(feedback): add evaluation response matrix | AL-12 |
| PR #3 | 2026-12-30 | Merge pull request #3 from Caspareilo/fix/feedback-round2（`b9dd1df`） | AL-12 |
| `b729faf` / PR #4 | 2026-12-30 | docs(feedback): record PR 3 merge status；Merge pull request #4 from Caspareilo/docs/record-pr3（`c1c2c72`） | AL-12 |
| `a818509` | 2026-12-30 | perf(mysql): rerun 500k benchmark on final baseline | AL-13 |
| PR #5 | 2026-12-30 | Merge pull request #5 from Caspareilo/perf/mysql-benchmark-rerun（`aa826c9`） | AL-13 |
| `19f8bbf` | 2026-12-30 | perf(statistics): reduce full aggregate regression | AL-14 |
| `31ac074` | 2026-12-30 | docs(evidence): track performance benchmark logs | AL-14 |
| PR #6 | 2026-12-30 | Merge pull request #6 from Caspareilo/perf/statistics-index-regression（`5cd8a81`） | AL-14 |
| `3cb7197` | 2026-12-30 | test(audit): cover logout audit and action layering | AL-15 |
| PR #7 | 2026-12-30 | Merge pull request #7 from Caspareilo/test/audit-layering（`e92d393`） | AL-15 |
| `df4726d` | 2026-12-30 | docs: add consistency verification script | AL-16 |
| `e4a4156` | 2026-12-30 | docs: avoid quoting wrong Struts version in consistency notes | AL-16 |
| PR #8 | 2026-12-30 | Merge pull request #8 from Caspareilo/chore/docs-consistency（`6508db9`） | AL-16 |
| `4abc561` | 2026-12-30 | security(auth): add short login lockout and deployment security checklist | AL-17 |
| PR #9 | 2026-12-30 | Merge pull request #9 from Caspareilo/security/login-lockout-hardening（`bf04203`） | AL-17 |
| `5dbdd10` | 2026-12-30 | chore(cleanup): auto-generate local env for START.bat and clean repo artifacts | AL-18 |
| PR #10 | 2026-12-30 | Merge pull request #10 from Caspareilo/chore/repo-cleanup（`8c173d3`） | AL-18 |
| `6a5f679` | 2026-12-30 | fix(startup): repair legacy volume credentials and schema compatibility | AL-19 |
| PR #11 | 2026-12-30 | Merge pull request #11 from Caspareilo/fix/startup-legacy-volume-compat（`1f572da`） | AL-19 |
| `5153331` | 2026-12-30 | fix(feedback-round3): enforce business rules, error codes and JSP escaping | AL-20 |
| `486e30b` | 2026-12-30 | fix(feedback-round3): close migration and pagination gaps | AL-21 |
| `b913e1f` / PR #12 | 2026-12-30 | docs(feedback-round3): record closure evidence and stable checks；Merge pull request #12（`6969e3a`） | AL-21 |

> 说明：本轮在 `fix/feedback-round2` 分支形成真实提交 `e3aa066`、`d30469a`，经 PR #3 合并为 `b9dd1df`；历史提交 `91ba697` 对应 AL-04，不记为 AL-11。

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

> 时间线说明：AL-01 至 AL-11 保留 2026-12-28 当时的判断与证据边界；其中“最终依赖组合未复测”等表述是当时状态，已由 2026-12-30 的 AL-12 实测更新。不得把历史条目中的未复测表述当作当前终态，也不得把 AL-12 结果倒填为历史提交。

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
- **对应提交 / PR**：PR #1 合并提交 `511ec88`；验证补证 PR #2。
- **我的目标与判断**：用户追问是否确已满足要求后，我要求按原反馈重新审计，不接受“已经合并”作为充分证据；同时检查本次 AI 整改是否写入 `AI_LOG.md`，并在最终依赖组合上真实重跑 Java 验证。
- **我的提示与边界**：逐项核对范围外表述、纯文本架构图、ADR、数据库索引说明、AI 文件路径、性能脚本、Struts/JUnit 版本和 PR 记录；真实执行 `mvn clean package` 与 Java EE 8 基线检查；未重跑的原生 MySQL、浏览器矩阵和 OSV 必须继续标为未复测，禁止把 33 项 Java 结果扩大解释为完整回归。
- **AI 给出了什么**：指出 `AI_LOG.md` 尚未记录 PR #1/`511ec88`，且“最终依赖组合仅编译”的证据状态已被本次实跑更新；建议新增 AL-11，并同步 README、测试计划、安全报告、缺陷回归、变更记录、开发文档和版本基线。
- **我的审查、修改与取舍**：接受基于真实命令输出的补证，保留 33/33 的准确范围；将 OSV、原生 MySQL 和九项目浏览器矩阵继续单列为未复测；新增 `.github/pull_request_template.md` 后通过真实 PR #1 合并，并在合并后同步 `main`、删除已合并分支与无关工具目录。
- **我未采纳的 AI 建议及原因**：① 把本轮 `mvn clean package` 33/33 写成“最终依赖组合完整回归” → 不接受（没有重跑 MySQL、浏览器和 OSV）；② 只补文字不重新执行命令 → 不接受（不能把历史 33/33 冒充最终组合）；③ 为满足 PR 要求而伪造历史记录或重写提交 → 不接受（新增真实 PR 和模板，历史保持可追溯）。
- **我的验证与结论**：`mvn clean package` 实测 33/33 通过，0 失败、0 错误、0 跳过，成功生成 `target/tax-business-system.war`；`scripts/verify-baseline.ps1` 输出 `Java EE 8 baseline check PASSED`；PR #1 已合并为 `511ec88`，本地与远端 `main` 一致、工作树干净。原生 MySQL、九项目浏览器矩阵和最终 OSV 重扫仍未按最终依赖组合执行。
- **我的产出与证据**：README、AI_LOG、测试计划、安全测试报告、缺陷回归记录、变更记录、开发文档与版本基线；证据：最终组合 Maven 输出、`target/surefire-reports/*.txt`、WAR、基线脚本、PR #1 与合并提交 `511ec88`。

### AL-12 第 2 轮反馈整改、最终依赖复测与证据对齐

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交**：`e3aa066`、`d30469a`；PR #3 已创建并合并为 `b9dd1df`。
- **我的目标与判断**：按第 2 版反馈逐项核对并真实修复到可复核终态；不以旧结果、历史 PR 或 WebKit 自动化冒充最终复测、真实 Safari、物理真机或已完成 PR。
- **我的提示与边界**：保持 Java EE 8 / `javax.servlet` / Tomcat 9 / JDK 11 / MySQL 8；只做真实修复；反馈与仓库不符处按源码、脚本和 schema 如实记录；依赖变更后必须重跑 Java、WAR 构建、基线、原生 MySQL、浏览器矩阵和 OSV；不伪造测试、提交、PR 或 Safari 证据。
- **AI 给出了什么**：定位并修复注销审计分层、活动重复判断、退回重提后的撤回限制和审核版本条件；新增 DECL-05、DECL-06、REVIEW-05；补齐种子“提交→退回→重提→通过”链并更新统计口径；为 E2E 增加本地 `msedge` channel 形成 12 项目；通过 `dependencyManagement` 将 OGNL 固定到 3.3.6；重新查询 OSV 并同步数据库、测试、安全和 AI 记录文档。核对确认：`scripts/run-mysql-performance.ps1` 已存在、`pom.xml` 已是 Struts 6.13.0、`schema-h2.sql` 已有 `idx_declaration_pending_review`、数据库设计原无第 2.4 节、`tax_declaration` 无 `reviewer_id`（审核人外键在 `declaration_review.reviewer_id`）、历史性能优化提交 `91ba697` 对应 AL-04。
- **我的审查、修改与取舍**：接受基于源码与真实命令的修复和补证；注销审计下沉到 `AuthService.logout`，Action 仅编排；活动重复覆盖 `DRAFT/PENDING_REVIEW/RETURNED/APPROVED`；撤回仅在状态、创建人和删除标记上约束；审核更新必须在 SQL 中匹配 `version`；种子改为 12 申报/7 审核/14 日志并让 `STAT-01` 对齐；E2E 以最终依赖组合重跑；OGNL 3.3.6 经编译、测试、基线、原生 MySQL、E2E 与 OSV 验证；Struts 公告按公告适用条件与源码检索保留边界；不按过时反馈添加不存在的列或章节。
- **我未采纳的 AI 建议及原因**：① 按反馈直接把 Struts 描述为旧版本、补造数据库设计“第 2.4 节”或给 `tax_declaration` 添加 `reviewer_id` → 不接受（与仓库事实不符，改为如实核对并在数据库设计列出 15 个外键与真实审核人外键位置）；② 把 WebKit 写成真实 Safari、把 Edge 本机 channel 或三视口写成真机认证 → 不接受（证据边界不成立）；③ 直接在 Java EE 8/Tomcat 9 上升级 Struts 7.5.0 以消掉 Critical 公告 → 不接受（跳出 `javax.servlet` 基线，且公告明确不适用于未使用 HTTP 方法注解的应用；保留适用性说明与后续迁移评估）；④ 把 OSV 剩余 1 条记录写成“依赖清零”或把历史性能提交改写为 AL-11 → 不接受（保留真实扫描记录与 `91ba697` 对应 AL-04）。
- **我的验证与结论**：2026-12-30 最终依赖组合下：`mvn clean package` 36/36 通过（0 失败、0 错误、0 跳过），WAR 构建成功；`scripts/verify-baseline.ps1` 输出 `Java EE 8 baseline check PASSED`；`scripts/verify-mysql.ps1` 在 MySQL 8.0.46 输出 `Native MySQL 8 verification PASSED`，Schema/seed、`db.properties`、`TAX_DB_*`、JVM 优先级均 PASS，Integration 1/1；`scripts/run-e2e.ps1` 输出 `12 passed (1.7m)`，`Cross-browser E2E matrix PASSED.`，`Runtime log sensitive-value check PASSED.`；OSV 查询 24 个依赖（21 Maven + 3 npm）仅命中 `org.apache.struts:struts2-core@6.13.0 => GHSA-c4ww-8wjx-7f4w`，OGNL 3.3.6 无命中。AL-04 的 500,000 行性能基准本轮未重跑；真实 Safari、物理真机与正式第三方渗透测试未执行；不宣称“扫描零记录”。
- **我的产出与证据**：代码与测试（`AuthService`、`LogoutAction`、`DeclarationDao`、`ReviewService`、`DeclarationServiceTest`、`ReviewServiceTest`、`StatisticsServiceTest`、`pom.xml`）、种子（`db/seed-demo.sql`、`seed-h2.sql`）、浏览器矩阵（`e2e/playwright.config.js`）及文档（README、数据库设计、测试计划、跨浏览器/MySQL/安全/缺陷/变更记录、版本基线、架构/需求/开发文档、按评语修改情况）；证据：最终命令输出、`target/surefire-reports/*.txt`、`target/tax-business-system.war`、OSV 结果文件、`git log` 中 `fix/feedback-round2` 提交、PR #3 与合并提交 `b9dd1df`。

### AL-13 500,000 行 MySQL 性能基准在当前最终基线重跑

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`a818509`（分支 `perf/mysql-benchmark-rerun`）；PR #5 已创建并合并到 `main`，合并提交见 §4 与 `按评语修改情况.md`。
- **我的目标与判断**：把 AL-04 的历史性能数据升级为当前最终基线（Struts 6.13.0、OGNL 3.3.6、Connector/J 8.2.0、Protobuf 3.25.5）上的真实重跑结果，消除“大数据量基准本轮未重跑”的旧终态表述；AL-04 历史数字保持不变。
- **我的提示与边界**：保持 Java EE 8 / JDK 11 / Tomcat 9 / Struts 6.13.0 / OGNL 3.3.6 / MySQL 8.0.46 / JSP / JDBC 技术栈不变；只运行真实脚本并保留原始日志、JSON 与截图；不篡改 AL-04 历史记录；不把单机隔离基准表述为生产压测。
- **AI 给出了什么**：在 `perf/mysql-benchmark-rerun` 分支执行 `scripts/run-mysql-performance.ps1`，重新生成 100,006 个纳税人、500,012 张申报单数据，输出新的 `docs/测试/mysql-performance-summary.json`，保存运行日志、EXPLAIN 摘录与截图，并同步性能报告、测试计划、缺陷回归、数据库设计、README 与按评语修改情况文档。
- **我的审查、修改与取舍**：接受重跑真实输出；待审核索引改善、全量统计与经办员统计退化均如实保留；拒绝把新数字覆盖 AL-04 历史条目或写成“所有查询改善”；拒绝把结果表述为生产容量/SLA 结论。
- **我未采纳的 AI 建议及原因**：不删除 AL-04 历史时点数据；不修改 `scripts/run-mysql-performance.ps1` 的采样口径；不伪造终端截图或手工调整 JSON 数字。
- **我的验证与结论**：2026-12-30 09:40:51–09:45:58 执行 `powershell -ExecutionPolicy Bypass -File .\scripts\run-mysql-performance.ps1`，输出 `MySQL performance test PASSED`。新一轮结果：待审核列表中位数 612.089 → 0.515 ms，P95 726.025 → 1.584 ms；全量统计聚合中位数 3,933.281 → 13,324.216 ms（P95 5,338.990 → 15,947.957 ms）；经办员统计中位数 2,820.338 → 3,404.565 ms；数据规模 6 用户 / 100,006 纳税人 / 500,012 申报单。结论方向与 AL-04 一致：待审核索引显著改善，全量统计因优化器选择 `idx_declaration_pending_review` 的 `deleted=0` 前缀而退化。
- **我的产出与证据**：`docs/测试/mysql-performance-summary.json`、`docs/测试/mysql-performance-report.md`、`docs/测试/evidence/mysql-performance/run-2026-12-30.log`、`explain-statistics.txt`、截图 `01-powershell-run.png`、`02-summary-json.png`、`03-performance-report.png`；同步 README、测试计划、缺陷回归 DEF-016、数据库设计（§5 索引与典型查询）、变更记录与按评语修改情况。


### AL-14 统计查询退化治理：独立索引提示实验

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`19f8bbf`、`31ac074`（分支 `perf/statistics-index-regression`）；PR #6 已创建并合并到 `main`（合并提交见后续同步）。
- **我的目标与判断**：AL-13 重跑显示全量统计因优化器选择 `idx_declaration_pending_review` 的 `deleted=0` 前缀而退化（3,933.281 → 13,324.216 ms）。要求先用同一真实 MySQL 基准脚本做独立实验，满足“待审核不明显退化、全量统计不高于或接近历史基线 2,940.683 ms、经办员统计不退化、`StatisticsServiceTest` 语义通过”后才允许改生产 SQL；否则不改生产 SQL 并记录失败实验。
- **我的提示与边界**：保持 Java EE 8 / JDK 11 / Tomcat 9 / Struts 6.13.0 / OGNL 3.3.6 / MySQL 8.0.46 技术栈不变；不修改任务 1 原始测量 JSON，不编造数据；新实验重新生成 100,006 个纳税人、500,012 张申报单；不把单机结果表述为生产 SLA。
- **AI 给出了什么**：扩展 `scripts/run-mysql-performance.ps1` 增加 `-StatisticsIndexHint`（`none` / `ignore-pending-review` / `ignore-pending-review-and-taxpayer-period`），仅在索引阶段对 `statistics_*` 查询加提示，保存三组真实结果与 `EXPLAIN ANALYZE`；在候选 B 通过验收后修改 `StatisticsDao`，仅对 MySQL 连接追加 `IGNORE INDEX (idx_declaration_pending_review, idx_declaration_taxpayer_period)`，H2 测试库省略该语法；同步性能报告 §8、DEF-016、数据库设计、README、测试计划、变更记录与 `按评语修改情况.md`。
- **我的审查、修改与取舍**：候选 A（仅忽略待审核索引）全量统计中位数 3,235.225 → 6,946.463 ms，仍退化，拒绝且不进入生产 SQL；候选 B（忽略待审核索引与纳税人期间索引）全量统计 3,103.549 → 3,086.136 ms、待审核中位数 0.240 ms / P95 0.897 ms、经办员统计 2,109.432 → 1,549.101 ms，接受并采用。保留任务 1 原始退化测量与 AL-04 历史数字，不写成“所有查询都改善”。
- **我未采纳的 AI 建议及原因**：不删除 `idx_declaration_pending_review`（待审核列表仍依赖它）；不修改任务 1 的 `mysql-performance-summary.json`；不把 H2 测试通过当作 MySQL 性能证明；不虚构生产容量结论或汇总表缓存收益。
- **我的验证与结论**：2026-12-30 10:00:38 左右候选 B 基准运行输出 `MySQL performance test PASSED`；`mvn -o clean package` 36/36 通过（0 失败、0 错误、0 跳过）并生成 WAR；`scripts/verify-mysql.ps1` 输出 `Native MySQL 8 verification PASSED.`、Version 8.0.46、Integration 1/1。结论：在单机隔离 500,000 量级数据集上退化已缓解，残余风险为缺少汇总表/缓存等结构性优化及生产容量验证。
- **我的产出与证据**：`src/main/java/com/example/tax/dao/StatisticsDao.java`、`scripts/run-mysql-performance.ps1`、`docs/测试/mysql-performance-report.md` §8、`docs/测试/evidence/mysql-performance/` 中 `statistics-before.json`、`statistics-after.json`、`statistics-rejected-a.json`、`statistics-before-after.csv`、三份 `explain.txt`、`statistics-after.log`、`statistics-rejected-a.log`、`04-statistics-before-after.png`。


### AL-15 注销审计用例与 Action 分层边界检查

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`3cb7197`（分支 `test/audit-layering`）；PR #7 已创建并合并到 `main`；PR #6 合并提交 `5cd8a81`。
- **我的目标与判断**：补上注销审计的行为测试与 Action 包分层守卫，防止 Action 绕过 Service 直接使用 JDBC 或 `AuditService.record`。要求真实验证：新增 AUTH-07 验证 `AuthService.logout` 写入 LOGOUT 审计且不含密码/token/cookie，AUTH-08 验证未登录注销不写审计；新增 `scripts/verify-layering.ps1` 对 4 类禁用调用做静态检查。
- **我的提示与边界**：不改 Java EE 8 / JDK 11 / Tomcat 9 / Struts 6.13.0 / OGNL 3.3.6 / MySQL 8.0.46 基线；测试使用现有 H2 测试库；不修改生产安全语义，不伪造测试或截图。
- **AI 给出了什么**：在 `AuthServiceTest` 新增 AUTH-07（校验 `sys_operation_log` 中 LOGOUT、operator_id=2、result=SUCCESS、trace_id、summary=“退出登录”，并断言 summary 不含 password/token/cookie/明文密码）与 AUTH-08（`logout(null, traceId)` 前后审计总数不变且无 LOGOUT 记录）；新增 `scripts/verify-layering.ps1` 扫描 `src/main/java/com/example/tax/action` 的 17 个 Java 文件，匹配 `Db.getConnection`、`PreparedStatement`、`java.sql.Connection`、`auditService.record`；同步 README、测试计划（AuthServiceTest 6→8、关键用例表）、安全测试报告、版本基线、缺陷回归、开发文档、变更记录与 `按评语修改情况.md`。
- **我的审查、修改与取舍**：接受新增测试与脚本；仅更新终态测试数量为 38/38，保留历史 AL-04/AL-09/AL-11/AL-12 等条目中的 33/33、30/30、36/36 时点记录不改写；不使用放宽断言或跳过测试换取通过。
- **我未采纳的 AI 建议及原因**：不把脚本扩展为全仓库模糊匹配导致误报；不把 H2 测试结果表述为原生 MySQL 复测；不删除历史 36/36 记录。
- **我的验证与结论**：2026-12-30 执行 `mvn -o clean package` 输出 `Tests run: 38, Failures: 0, Errors: 0, Skipped: 0`、`BUILD SUCCESS` 并生成 WAR（`AuthServiceTest` 8/8）；`powershell -ExecutionPolicy Bypass -File .\\scripts\\verify-layering.ps1` 输出 4 行 `CHECK ... : 0 matches in 17 action files` 与 `Layering check PASSED.`；`scripts/verify-baseline.ps1` 输出 `Java EE 8 baseline check PASSED.`。
- **我的产出与证据**：`src/test/java/com/example/tax/service/AuthServiceTest.java`（AUTH-07/AUTH-08）、`scripts/verify-layering.ps1`、`docs/测试/evidence/testing/mvn-38-tests-2026-12-30.log`、`docs/测试/evidence/testing/01-mvn-38-tests.png`、`docs/测试/evidence/layering/layering-2026-12-30.log`、`docs/测试/evidence/layering/01-layering-check.png`。


### AL-16 文档一致性与真实测试数量校验脚本

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`df4726d`、`e4a4156`（分支 `chore/docs-consistency`）；PR #8 已创建并合并到 `main`。
- **我的目标与判断**：把文档中容易漂移的事实做成可重复检查脚本：POM 的 Struts/OGNL 版本、终态文档的 Java 测试数量与 surefire 实际结果一致、E2E 12/12、两份种子文件的完整审核链、README 链接存在、终态文档不出现错误的 Struts 6.1.0、性能脚本存在；同时不得误报 AI_LOG/changelog 中历史 33/33、9/9、30/30、36/36 时点记录。
- **我的提示与边界**：保持现有技术栈与文档事实不变；脚本只做静态与 surefire 结果校验，不替代真实测试执行；不修改历史条目中的旧时点数字；不将检查通过表述为浏览器或 MySQL 重跑。
- **AI 给出了什么**：新增 `scripts/verify-docs-consistency.ps1`（33 项检查），读取 `target/surefire-reports/TEST-*.xml` 汇总实际测试总数与失败数，检查 9 份终态文档包含当前的 `38/38` 标记、test-plan 含 `Tests run: 38, Failures: 0, Errors: 0, Skipped: 0`、E2E `12/12`、两份种子含 `TD20261003-000012` 提交→退回→重提→通过链、README 的 DEPLOY/adr/api-route-list 链接与文件存在、无 `6.1.0`、`run-mysql-performance.ps1` 与 `verify-layering.ps1` 存在；补齐跨浏览器与 MySQL 原生验证文档中的 38/38 终态说明；同步 README、测试计划、变更记录、AI_LOG AL-16、按评语修改情况。
- **我的审查、修改与取舍**：接受脚本检查项；首次实跑发现跨浏览器报告与 MySQL 原生验证文档缺少 38/38 终态标记，补写真实说明后重跑 33 项全部 PASS；不在脚本中扫描 AI_LOG/changelog 的历史段落，避免把 33/33、9/9 等历史时点误判为错误。
- **我未采纳的 AI 建议及原因**：不做跨全仓库的无差别数字扫描；不在文档中写“零漏洞”“真实 Safari 已测”等不实结论；不删除历史 36/36 记录。
- **我的验证与结论**：`powershell -ExecutionPolicy Bypass -File .\\scripts\\verify-docs-consistency.ps1` 输出多行 `CHECK ... : PASS`，最终 `Docs consistency check PASSED. Checks: 33 | Java tests: 38/38 | E2E: 12/12`。
- **我的产出与证据**：`scripts/verify-docs-consistency.ps1`、`docs/测试/evidence/consistency/docs-consistency-2026-12-30.txt`、`docs/测试/evidence/consistency/01-docs-consistency.png`。


### AL-17 登录失败短时锁定与生产部署安全边界

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`4abc561`（分支 `security/login-lockout-hardening`）；PR #9 已创建并合并到 `main`。
- **我的目标与判断**：在不改变 Java EE 8 / `javax.servlet` / JDK 11 / Tomcat 9 / Struts 6.13.0 / JDBC 技术栈的前提下，把登录失败频率限制从 P1 未实现落实为本地可验证的单账号短时锁定；同时把安全报告中“已实现控制”与“生产部署建议”分开，明确 HTTPS/HSTS、强密码、数据库最小权限、禁用演示账号等不属于本地已实现证据，也不伪造真实 Safari、物理真机或第三方渗透测试。
- **我的提示与边界**：不引入 Redis、Spring Security 或新框架；不把密码、Token、Cookie 写入审计或证据；不宣称已实现 IP/分布式限流、验证码或管理员解锁页面；保持历史测试数量与缺陷记录可追溯，并让终态文档与 surefire 实际 41/41 对齐。
- **AI 给出了什么**：`sys_user`（MySQL 与 H2）增加 `failed_login_count INT NOT NULL DEFAULT 0`、`locked_until` 字段；`User`/ `UserDao` 增加映射、失败更新与成功重置；`AuthService.login` 对同一账号连续 5 次密码错误设置 10 分钟锁定并写失败审计，锁定期拒绝登录，成功或到期清除；`AuthServiceTest` 新增 AUTH-09/10/11；安全测试报告新增 §2“已实现 vs 部署建议”与生产部署检查清单，数据库设计、开发文档、架构文档、README、DEPLOY、测试计划、缺陷回归与变更记录同步；生成 41/41 测试、原生 MySQL 复测与安全证据。
- **我的审查、修改与取舍**：保留未知账号与密码错误统一文案；锁定检查位于密码校验之前；锁定期失败审计仅含用户名与“账号已锁定”，不含密码；成功登录调用重置后再更新最近登录时间；修复测试 lambda 对循环变量的捕获编译错误后重跑；确认原生 MySQL 8.0.46 schema/seed/优先级/集成测试在新增字段后通过；文档一致性脚本在 41/41 下 33 项全部通过。
- **我未采纳的 AI 建议及原因**：未引入 Redis/Spring Security 或外部限流组件，避免超出课程技术栈与本地可验证范围；未把“单账号锁定”描述为完整防暴力破解认证；未声称已执行生产 HTTPS/HSTS 部署、真实 Safari、物理真机或第三方渗透测试；未改写历史 30/30、36/36、38/38 时点记录。
- **我的验证与结论**：`mvn -o clean package` 输出 `Tests run: 41, Failures: 0, Errors: 0, Skipped: 0`、`BUILD SUCCESS`（AuthServiceTest 11/11，新增 AUTH-09/10/11）；`verify-baseline.ps1` 输出 `Java EE 8 baseline check PASSED.`；`verify-layering.ps1` 输出 `Layering check PASSED.`（17 个 Action 文件 4 项检查均 0 matches）；`verify-mysql.ps1` 输出 `Native MySQL 8 verification PASSED.`（8.0.46，schema/seed 通过，Integration 1/1）；`verify-docs-consistency.ps1` 输出 `Docs consistency check PASSED. Checks: 33 | Java tests: 41/41 | E2E: 12/12`；`run-e2e.ps1` 在登录锁定变更后复测 `12 passed (3.5m)`、`Cross-browser E2E matrix PASSED.`、`Runtime log sensitive-value check PASSED.`。
- **我的产出与证据**：`AuthService.java`、`UserDao.java`、`User.java`、`db/schema.sql`、`src/test/resources/schema-h2.sql`、`AuthServiceTest.java`、`docs/测试/security-test-report.md`、`DEPLOY.md`、`docs/测试/evidence/security/`（`mvn-41-tests-2026-12-30.log`、`login-lockout-summary-2026-12-30.txt`、`verify-mysql-2026-12-30.log`、`e2e-after-lockout-2026-12-30.log`、`docs-consistency-2026-12-30.txt`、`01-login-lockout-41-tests.png`）。


### AL-18 启动脚本自动准备本地 .env 与仓库清理

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`5dbdd10`（分支 `chore/repo-cleanup`）；PR #10 已创建并合并到 `main`。
- **我的目标与判断**：修复 `START.bat` 因本地缺少 `.env` 直接报“缺少必填配置 MYSQL_PASSWORD”的问题，同时保持两项数据库密码必填、不提供可用的仓库默认密码、不把密码写入仓库或文档；按用户要求任务 6 不创建 `清理记录.md`，清理结果直接在聊天中报告。清理前先审计引用与占用进程，只删除已确认的临时目录、合并分支和 Maven 构建产物，保留受保护资料、历史证据与 `.work/mysql8` 缓存。
- **我的提示与边界**：不把用户聊天中提到的密码写入仓库或脚本；不把真实密码打印到终端、日志或证据；不删除 `实验报告/`、`docs/`、`AI_LOG.md`、`按评语修改情况.md`、`DEPLOY.md`、历史证据与 `.env` 忽略规则；不删除远程 PR 分支；不重写历史或强推；清理后必须重跑全部验证。
- **AI 给出了什么**：`scripts/start-docker.ps1` 新增 `New-RandomPassword`（RNGCryptoServiceProvider 随机字母数字 32 位）与 `Ensure-LocalEnv`：本地缺少 `.env` 时按 `.env.docker.example` 生成，仅为空白的 `MYSQL_PASSWORD`、`MYSQL_ROOT_PASSWORD` 填入随机强密码并以无 BOM UTF-8 写入；已有非空值不覆盖，生成时不回显密码；保留后续必填校验。同步更新 `.env.docker.example`、README、DEPLOY、架构文档、缺陷回归 DEF-010 说明。清理阶段终止仅指向 `.work/mysql-native-*` 的遗留 mysqld 进程，删除历史 MySQL 临时目录、`e2e/test-results`、多余本地分支，并保留远程分支、受保护目录、历史证据与 `.work/mysql8`。
- **我的审查、修改与取舍**：启动脚本改为保留 UTF-8 BOM（Windows PowerShell 5 中文兼容）；实际删除本地 `.env` 后执行 `scripts/start-docker.ps1 -NoBrowser` 验证自动生成与 Docker Compose 启动，登录页 200 且输出“系统已启动”；验证日志经扫描不含密码明文。未采纳把聊天中提供的数据库密码写入仓库或生成证据的做法；未把随机密码写入文档或提交；未发布 `清理记录.md`（按用户要求改为聊天汇报）；未删除受保护课程资料、历史证据、远程分支或 `.work/mysql8`。
- **我的验证与结论**：删除本地 `.env` 后执行 `scripts/start-docker.ps1 -NoBrowser`，自动生成含随机密码的 `.env`，Compose 重建并启动 MySQL 8 与 Tomcat 9，登录页返回 200 且输出“系统已启动：http://localhost:18082”，日志扫描 `containsPasswordWord=False`；清理后 `mvn -o clean package` 输出 `Tests run: 41, Failures: 0, Errors: 0, Skipped: 0`、`BUILD SUCCESS`；`verify-baseline.ps1` 输出 `Java EE 8 baseline check PASSED.`；`verify-layering.ps1` 输出 `Layering check PASSED.`；`verify-mysql.ps1` 输出 `Native MySQL 8 verification PASSED.`（8.0.46，Integration 1/1）；`run-e2e.ps1` 输出 `12 passed (2.8m)`、`Cross-browser E2E matrix PASSED.`、`Runtime log sensitive-value check PASSED.`；`verify-docs-consistency.ps1` 输出 `Docs consistency check PASSED. Checks: 33 | Java tests: 41/41 | E2E: 12/12`。
- **我的产出与证据**：`scripts/start-docker.ps1`、`.env.docker.example`、`README.md`、`DEPLOY.md`、`docs/设计/architecture-v0.2.md`、`docs/测试/defects-regression.md`、`docs/测试/evidence/cleanup/`（`startup-env-fix-2026-12-30.log`、`cleanup-summary-2026-12-30.txt`、`mvn-41-tests-2026-12-30.log`、`verify-mysql-2026-12-30.log`、`e2e-after-cleanup-2026-12-30.log`、`docs-consistency-2026-12-30.txt`、`surefire-summary-2026-12-30.txt`）。

### AL-19 修复旧 Docker 数据卷导致的登录/工作台 500

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`6a5f679`（分支 `fix/startup-legacy-volume-compat`）；PR #11 已创建并合并到 `main`。
- **我的目标与判断**：响应用户截图“500 系统异常”，定位并修复本机 500；不删除旧数据卷、不丢失账套数据，同时让启动脚本兼容旧数据卷，避免其他旧卷再次触发同类错误。
- **我的提示与边界**：不输出或提交任何数据库密码；修复使用本地忽略的 `.env` 中已有密码，密码经 stdin/variable 传入，不写入文档/证据；不使用 `docker compose down -v` 删除数据；不修改 Java EE 8 技术栈。
- **AI 给出了什么**：确认根因为旧数据卷（2026-11-02 创建）密码与自动生成的本地 `.env` 不一致且结构落后：`sys_user` 缺 `failed_login_count`/`locked_until`，`tax_declaration` 缺 `idx_declaration_pending_review`。先用临时 `--skip-grant-tables --skip-networking` MySQL 容器无损同步 `root`/`tax_app` 密码并补齐列与索引；再在 `scripts/start-docker.ps1` 增加 `Ensure-DatabaseSchema`（启动后等待 MySQL、幂等补列与索引）以及 `Ensure-LocalEnv` 复用现有 `tax-jee-mysql` 容器密码，避免旧卷与新随机密码错配。
- **我的审查、修改与取舍**：实际数据库校验列与索引存在；真实 POST 登录 `admin/Admin@123` 跳转 `/dashboard.action` 返回 200；重跑 `scripts/start-docker.ps1 -NoBrowser` 成功且无错误日志；保存启动日志前扫描确认无密码明文。
- **我未采纳的 AI 建议及原因**：未采纳删除旧数据卷重建（会丢失旧演示数据）；未用写死密码或把密码写入文档/证据。
- **我的验证与结论**：登录页 200；登录后工作台 200（含工作台/退出登录内容，无 500）；`docker compose logs --since=30s app` 无 ERROR/Access denied；旧卷表列与索引均存在。详细记录见 `docs/测试/evidence/cleanup/legacy-volume-repair-2026-12-30.txt`。
- **我的产出与证据**：`scripts/start-docker.ps1`；`docs/测试/evidence/cleanup/startup-legacy-volume-fix-2026-12-30.log`；`docs/测试/evidence/cleanup/legacy-volume-repair-2026-12-30.txt`。

### AL-20 第 3 轮评审整改：业务规则、接口一致性、安全与测试

- **时间**：2026-12-30
- **AI 工具**：Freecode（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`5153331`；PPT 按用户要求暂不修改。
- **我的目标与判断**：按第 3 轮评审意见逐项修复真实代码、JSP、schema、测试与文档，保持 Java EE 8 / `javax.servlet` / Tomcat 9 / JDK 11 / MySQL 8 技术栈；不把评语中不存在的 `TaxpayerAction` 等文件名当成真实入口。
- **我的提示与边界**：不引入新框架；不改变既有错误文案；不伪造测试结果；PPT 暂缓；修改后同步 9 份终态文档测试计数并通过一致性脚本。
- **AI 给出了什么**：纳税人状态机拒绝 `DISABLED → ACTIVE`；`DeclarationService` 抽取 `validateNonEmptyValue`/`rangeError`，草稿与 `computeAmount` 严格校验金额；`declaration_review.reject_count` 与 `ReviewService` 退回上限 3 次；`WebUtil` 与 `pagination.jspf` 统一 `offset`/`limit`；新增 `ErrorCode` 并让登录失败返回 401/423/403、空输入 400；`UserService.resetPassword` 二次校验管理员当前密码并更新 `UserAction`/`admin/users.jsp`；对 `search.jsp`、`audit-logs.jsp`、`messages.jspf`、表单模板与申报表单动态属性做输出转义；新增 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01。
- **我的审查、修改与取舍**：核对真实服务与 JSP 入口；保留旧 4 参 `resetPassword` 重载但委托到 5 参实现，不能绕过校验；保留 `page`/`size` 作为兼容参数；`reject_count` 以 RETURN 记录累计，种子默认值 0；更新需求、路由接口、数据库设计、测试计划、安全报告、版本基线、开发文档、缺陷回归、跨浏览器报告、MySQL 报告与 README；追加变更记录、评语回应与 AI_LOG。
- **我未采纳的 AI 建议及原因**：未按评审中不存在的 `TaxpayerAction.java` 等文件名改代码，而是改真实 `TaxpayerService`、`DeclarationService`、`ReviewService`、`LoginAction`、`UserService`；未改 PPT；未为通过文档脚本而篡改历史测试记录。
- **我的验证与结论**：`mvn -o clean package` 输出 `Tests run: 46, Failures: 0, Errors: 0, Skipped: 0`、`BUILD SUCCESS`，WAR 构建成功；`scripts/verify-layering.ps1` 输出 `Layering check PASSED.`；`scripts/verify-baseline.ps1` 输出 `Java EE 8 baseline check PASSED.`；`scripts/verify-docs-consistency.ps1` 输出 `Docs consistency check PASSED. Checks: 33 | Java tests: 46/46 | E2E: 12/12`；`scripts/verify-mysql.ps1` 在 MySQL 8.0.46 上输出 `Native MySQL 8 verification PASSED.`（schema/seed 通过，Integration 1/1）；`scripts/run-e2e.ps1` 输出 `12 passed (2.7m)`、`Cross-browser E2E matrix PASSED.`、`Runtime log sensitive-value check PASSED.`。证据见 `docs/测试/evidence/round3/verification-2026-12-30.txt`。
- **我的产出与证据**：`ErrorCode.java`、`AppException.java`、`BusinessException.java`、`AuthService.java`、`LoginAction.java`、`TaxpayerService.java`、`DeclarationService.java`、`DeclarationReview.java`、`ReviewDao.java`、`ReviewService.java`、`UserService.java`、`UserAction.java`、`WebUtil.java`、相关 JSP、`db/schema.sql`、`src/test/resources/schema-h2.sql`、`UserServiceTest.java` 与各 Service 测试、9 份终态文档、`按评语修改情况.md`、`docs/测试/changelog.md`。

### AL-21 第 3 轮闭环：旧库迁移、种子累计值与真实零基分页

- **时间**：2026-12-30
- **AI 工具**：Codex（编程代理）
- **使用级别**：L2 须声明
- **对应提交 / PR**：`486e30b`、`b913e1f`；PR #12 已合并为 `6969e3a`。
- **我的目标与判断**：前一轮复核发现实现与新库测试虽通过，但旧卷迁移、种子累计值和非整页 offset 仍有缺口，不能算闭环；要求全部以代码、可重复迁移和实跑数据库验证解决，不能用文档措辞掩盖。
- **我的提示与边界**：保持 Java EE 8/JDK 11/JDBC 技术栈；迁移必须幂等且不删除旧数据；分页不得再把非整页 offset 压缩成页码；历史证据和测试数量不伪造。
- **AI 给出了什么**：幂等迁移脚本、旧卷启动调用、两份 seed 累计值、Service/DAO 直接偏移参数、Page 真实偏移模型、分页链接更新，以及 H2/MySQL 回归断言。
- **我的审查、修改与取舍**：保留 `page`/`size` 兼容入口但移除 Action 的页号压缩；迁移按 `reviewed_at, id` 回填 RETURN 累计值，APPROVE 保留此前值；原生 MySQL 验证先删除列，再连续执行迁移两次并核对 7 条种子审核记录。
- **我未采纳的 AI 建议及原因**：不采纳只改文档说明 offset 必须整页对齐、只在 seed 写默认 0、或只在启动脚本加列不回填历史数据的简化方案；这些仍会造成接口语义或旧数据不一致。
- **我的验证与结论**：`mvn -o test` 为 46/46；`scripts/verify-mysql.ps1` 输出 `Schema/seed: PASS | Legacy-migration: PASS | Integration: 1/1`；SEARCH-03 验证 `offset=1, limit=3` 返回原序列第 2–4 条，REVIEW-06 验证种子 ID 12 的 RETURN/APPROVE 累计值均为 1。
- **我的产出与证据**：`db/migrations/20261230-add-declaration-review-reject-count.sql`、`scripts/start-docker.ps1`、`scripts/verify-mysql.ps1`、两份 seed、`Page.java`、各 Service/Action、`pagination.jspf`、`SearchServiceTest.java`、`ReviewServiceTest.java`、相关接口与数据库文档，以及 `docs/测试/evidence/round3/closure-2026-12-30.txt`。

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
| AL-12 | 补造数据库设计第 2.4 节、给 `tax_declaration` 加 `reviewer_id` 或重写历史提交/PR | 与仓库事实和可追溯性不符 | 按真实 schema 与 `git log` 记录，列出 15 个外键并说明审核人外键位置 |
| AL-12 | 把 WebKit 写成真实 Safari、把本机 Edge/三视口写成真机认证 | 证据边界不成立 | 报告明确 WebKit、Edge 本机 channel 与视口模拟边界 |
| AL-12 | 在 Java EE 8/Tomcat 9 上直接升级 Struts 7.5.0 以消掉公告 | 跳出 `javax.servlet` 基线；公告不适用于未使用 HTTP 方法注解的应用 | 保留 1 条 OSV 记录与适用性说明，迁移需另行评估与全量回归 |
| AL-12 | 宣称 OSV 依赖清零或把性能提交对应关系改为 AL-11 | 与真实扫描和提交历史不符 | 如实记录 1 条 Struts 公告；`91ba697` 保持对应 AL-04 |
| AL-17 | 引入 Redis/Spring Security 或把单账号锁定表述为完整防暴力破解 | 保持 Java EE 8/JDBC 技术栈，本地演示不等于生产加固 | 采用数据库字段实现单账号 5 次/10 分钟短时锁定；IP/分布式限流、验证码、HTTPS/HSTS、禁用演示账号等列入部署建议 |
| AL-18 | 把用户提供的数据库密码写入仓库/脚本/证据，或创建 `清理记录.md` | 密码只能保存在被忽略的本地 `.env`；用户要求改为聊天汇报 | 启动脚本生成本地随机强密码且不回显；文档只说明机制；清理结果直接在聊天汇报 |
| AL-20 | 按评审中不存在的 `TaxpayerAction.java` 等文件名修改，或为凑测试数篡改历史记录 | 真实入口是 Service/DAO/异常体系/JSP；历史结果必须可追溯 | 修改真实服务与 JSP；只追加第 3 轮用例和文档，不改写历史结果 |
| AL-20 | 在第 3 轮同时重做 PPT | 用户明确要求 PPT 暂不动，待三次评语逐项复核后再做 | 保留原 PPT 与 `PPT/`、`ppt内容.md` 不动 |

> 补充：AL-13 至 AL-16 的未采纳建议见第 6 节对应条目；AL-18 清理结果与 AL-19 旧卷修复的验证证据见 `docs/测试/evidence/cleanup/`，不在本表重复列出。

## 8. 我的验证状态与证据边界

| 验证项 | 状态 | 证据 |
| --- | --- | --- |
| 历史 Java 自动化基线 | 30/30 通过（V1.0，依赖升级前） | `docs/测试/test-plan.md` |
| 最终依赖组合 Java 测试 | 46/46 通过（10 个测试类，0 失败、0 错误、0 跳过；第 3 轮新增 TAX-04、DECL-07、REVIEW-06、AUTH-12、USER-01）；`verify-layering.ps1` 通过 | 2026-12-30 `mvn clean package`；`target/surefire-reports/*.txt`；`docs/测试/evidence/testing/`、`docs/测试/evidence/layering/`、`docs/测试/evidence/security/` |
| 最终依赖组合 WAR 与基线 | WAR 构建成功；Java EE 8 baseline check PASSED | `target/tax-business-system.war`；`scripts/verify-baseline.ps1` |
| 四引擎 × 三视口 Playwright | 12/12 通过（Chromium/Firefox/WebKit/Edge，`12 passed (1.7m)`）；运行日志敏感值检查通过 | `docs/测试/cross-browser-mobile-report.md`；`scripts/run-e2e.ps1` 输出 |
| 原生 MySQL 8 验证 | 通过（MySQL 8.0.46，最终依赖组合，Integration 1/1；任务 5 登录锁定字段变更后复测 schema/seed/配置优先级通过） | `docs/测试/mysql-native-verification.md`；`docs/测试/evidence/security/verify-mysql-2026-12-30.log`；`scripts/verify-mysql.ps1` 输出 |
| 登录失败短时锁定 | 同一账号连续 5 次密码错误锁定 10 分钟并写失败审计；成功登录/到期清除；AUTH-09/10/11 通过；生产 HTTPS/HSTS、数据库最小权限、禁用演示账号等仅列为部署建议 | `src/main/java/com/example/tax/service/AuthService.java`；`docs/测试/security-test-report.md` §2；`docs/测试/evidence/security/` |
| MySQL 性能基准 | 2026-12-30 重跑（AL-13）：100,006 纳税人 / 500,012 申报单；待审核 P95 726.025 → 1.584 ms，全量统计中位数 3,933.281 → 13,324.216 ms。治理实验（AL-14）：统计中位数 3,086.136 ms（接近历史基线 2,940.683 ms），待审核 0.240 ms，经办员统计 1,549.101 ms；历史退化数据保留 | `docs/测试/mysql-performance-report.md` §8；`docs/测试/evidence/mysql-performance/` |
| 依赖扫描 | 最终 24 个精确依赖（21 Maven + 3 npm）：仅 1 条 Struts 6.13.0 公告 GHSA-c4ww-8wjx-7f4w；公告不适用于未使用 HTTP 方法注解的应用，源码检索未使用；OGNL 3.3.6 无命中 | `docs/测试/security-test-report.md` |
| 最终依赖组合专项复测 | Java、WAR、基线、原生 MySQL、12 项浏览器矩阵与 OSV 重扫均已完成 | 保留真实 Safari/物理真机/第三方渗透与 Struts 公告适用性边界；不宣称扫描零记录 |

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
| `UserService` / `UserServiceTest` | `src/main/java/com/example/tax/service/UserService.java`、`src/test/java/com/example/tax/service/UserServiceTest.java` |
| `ErrorCode` | `src/main/java/com/example/tax/exception/ErrorCode.java` |
| `DeclarationAction` | `src/main/java/com/example/tax/action/DeclarationAction.java` |
| `ReviewAction` | `src/main/java/com/example/tax/action/ReviewAction.java` |
| `ReviewService` | `src/main/java/com/example/tax/service/ReviewService.java` |
| `ReviewServiceTest` | `src/test/java/com/example/tax/service/ReviewServiceTest.java` |
| `WebUtil` | `src/main/java/com/example/tax/util/WebUtil.java` |
| 分页模型 | `src/main/java/com/example/tax/dto/Page.java` |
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
| 审核退回次数旧库迁移 | `db/migrations/20261230-add-declaration-review-reject-count.sql` |

## 10. 合规声明

- 本文件不包含明文密码、数据库凭据、Cookie、Session ID、令牌、私钥、代理地址或原始敏感提示；文中出现的演示账号与虚构数据均来自 README 公开的课程演示配置。
- 我未发生 L3 禁止行为：未整包提交 AI 生成项目，未伪造运行结果、测试数据或缺陷记录，未由 AI 代写答辩陈述照读，未隐瞒工具使用。
- 所有“通过/已修复/已优化”结论均对应我执行的提交、命令输出、测试报告或页面证据；无法复现或未执行的项已在第 8 节明确标注边界。
