# Harness 进化方案：从「会记忆的 AI 伙伴」到「智能体运行框架」

> **本文回答一个具体问题**：你的记忆系统（虚穹枢记忆引擎 + 宥枢 App + ECHO/融合链路这一整套）
> 已经基本完成，怎么"进化成 DeepSeek Harness（DSH）那种格式的 harness"？
>
> **方法**：不是照搬，而是**逐模块对照两边源代码**，你已有的 70% 留下来，缺的 30% 用你自己的
> 「零侵入"+"低耦合」套路补上；同时把你能反过来教给 harness 的东西写清楚（这是"相互优化"的第二半）。
>
> **结论先行**：harness ≠ 新写一套框架。harness = 「让一个 LLM 能**长期（goal/会话）**、
> **安全（沙箱/审批）**、**可分工（子代理/任务板）**、**可定时（schedule）** 地干活」的运行层。
> 你的系统已经有 agent 循环、工具、技能开关、多"她"、三端共享状态、审批式自改代码，
> 你缺的只是：**持久目标+自动续跑、待办清单、定时提醒、多她任务板、工具级审批分级、可重放的会话日志**。

---

## 一、先说清楚："DSH 那种格式"到底是什么（从我自己的源代码里归纳的事实）

DSH 是一个 **Cordis 插件化 Node 运行时**，把系统拆成约 250 个小包（`@deepseek-ai/dsh-*`），
每个包一个职责、一个 README、可声明式组装（`dsh.profile.bundles` + `cordis.patch.yml` 配置层）。
拆出来的关键能力即"harness 格式"的十件事：

| # | 能力 | 我的源码位置（已实读） | 它的作用 |
|---|---|---|---|
| 1 | 启动与组装 | `dsh`（launcher）、`dsh-app-boot`、`dsh-hmr` | 配置即组装，可热重载；不写死编排 |
| 2 | Agent 循环 | `dsh-agent-loop` | 模型请求 → 流式回复 → 工具执行 → 会话历史；每轮一个回合 |
| 3 | 目标（goal） | `dsh-goal` + `dsh-goal-round-driver` + `dsh-tool-goal` | 一个会话一个持久目标；CAS 防旧值；空闲自动续跑（默认 256 轮上限）；blocked 稳定策略码 |
| 4 | 待办清单 | `dsh-tool-todo` | 模型用 todo_write 记任务清单 |
| 5 | 定时提醒 | `dsh-schedule` | after/every/daily/weekly/cron 六种；重启后仍在；到点投递回原会话；错过只补最近一次 |
| 6 | 子代理/团队 | `dsh-subagent` + `dsh-experimental-agent-team` + `dsh-experimental-tool-agent-team` | 命名子代理；共享工作目录的团队；任务板（maxMembers=16、maxTasks=256、CAS 任务、消息队列） |
| 7 | 技能 | `dsh-skill` + `dsh-skill-filesystem` + `dsh-tool-skill` | 技能注册表、多来源合并、按需加载全量说明 |
| 8 | 工具注册表+策略 | `dsh-tools` + `dsh-authorization` | defineTool(schema 校验) + allow/deny/ask 分级 + presentAs |
| 9 | 沙箱+审批 | `dsh-sandbox-policy` + `dsh-fs-sandbox` + `dsh-bash-sandbox` + `dsh-user-approval` | read-only / workspace-write 沙箱；敏感操作弹审批 |
| 10 | 会话=事件溯源日志 | `dsh-session` + `dsh-session-persistence-jsonl` + `dsh-session-query-sqlite` + `dsh-compaction*` | append-only 日志 → 推导模型历史；可重放/分叉/压缩/版本迁移 v0→v4 |

另有 `dsh-tool-workflow`（模型写 JS 脚本编排多个子代理）、`dsh-web`/`dsh-client-ui-*`（网页控制台：
goal 页、schedule 页、任务板、终端、文件侧栏、会话流）。

一句话：**harness 是给 LLM 套的一副"长期干活的骨架"，不是另一个记忆模型。**

---

## 二、两边源代码逐项对照（你 vs 我，全部实读过源码）

> 你的代码库 = `hongmo/xuqiongshu-main/xuqiongshu-main/`（内核）+ `openharmony-App-YunmoAi-master/`（鸿蒙 App）
> + `echo-master/`（ECHO）+ `scripts/`（自检/打包）。行号是实读时记的。

| # | 能力 | 我的实现（DSH） | 你的现状 | 结论 |
|---|---|---|---|---|
| 1 | 启动/组装 | launcher + 配置层 + HMR 热重载 | `start.js` 一键启动；每"她"一个 `server.js` 进程（`GM_MAX_AIS=5` 多她）；skills 可设置开关 | 你是"固定编排、多实例"，我是"声明式组装"。**不用学 cordis**，但可以学"配置即组装"：把新能力都做成"挂上才生效"的 hub（你融合链路已经这么做） |
| 2 | Agent 循环 | `dsh-agent-loop`：模型→流式→工具→历史；maxParallelToolCalls；取消保留已流出的文本 | `src/agent.js`：`MAX_STEPS=16` 工具循环；`llm.js` 调用；`[[断]]` 分条；**`containsStateDump()`/`safeFinal()` 防内部状态泄漏重试** | 同级水平。你多了"防内部状态泄漏"，我多了"并行工具 + 正式提示协议"。互相补：**你的安全重试机制值得任何 harness 抄** |
| 3 | 目标 | goal 服务 + 自动续跑驱动 + 工具 | 最接近的是 `src/desire.js`（想要/不想再遇到的）+ 工具 `want`/`foresee`/`believe`；但只有"想要"，没有"持久目标+自动续跑" | **差在一层薄皮**：把 desire 的"想要"升级为可持续目标（见 P1） |
| 4 | 待办 | todo 工具 + 任务视图 | 无；`jot`/`put_down`/`clear_desk`（本子/桌面的念头）最接近 | 新增最小 todo（见 P1） |
| 5 | 日程 | schedule 六种投递 | `src/sleep.js` 有真实时间驱动（回放/反思按真实时间触发）；`src/foresee.js` 有"预料自己到时间对照"；但没有"定时提醒投递" | **你已经有一半**：真实时间驱动 + 预想校验。补投递即可（见 P2） |
| 6 | 子代理/团队/任务板 | subagent + agent-team + 共享任务板（CAS） | 多"她"各自独立（GM_MAX_AIS）；**三端融合 `src/fusion-link.js`**（PEERS、30 分钟在线窗口、共同记忆、事件流、落盘 `data/fusion-link.json`） | **你这条路的先例已经验证过**：把"三端融合"从设备扩展到"多个她"之间 = 团队+任务板（见 P3） |
| 7 | 技能 | 注册表+目录+按需加载（静态） | `src/skills.js`：13 个技能、**设置里逐个开关**、`needs` 门控（paint 需要画图 API）、`offPrompt()` 把"现在做不了的事"写进系统提示，模型就不会硬去做 | **你比 DSH 更贴近用户**：DSH 技能目录只读，你的是运行时可开关还诚实声明。保留为主（这也可以成为反哺 DSH 的点） |
| 8 | 工具注册/策略 | defineTool(schema/校验/策略码) + allow/deny/ask | `agent.js` 里手写工具数组 + `skills.usable()` 把关掉的工具直接过滤 | 手写数组对你这规模够了；"分级审批"可后置（见 P4） |
| 9 | 沙箱/审批 | sandbox-policy + user-approval | **`src/selfcode.js` 已经是教科书级**：只读白名单（server.js/src/public/test）+ `PROTECTED` 六个边界文件（web/snapshot/voicepack/selfcode/browser）+ propose→用户 decide→**备份→apply→真跑测试→不过全量还原** | **这一项你赢**。缺的只是"对上网/看图等更多操作分级审批"（见 P4） |
| 10 | 会话日志 | 事件溯源 append-only + 投影 + 压缩 + v0→v4 迁移 | `data/store.sqlite`（db-persistence.js 存记忆）+ 内存 history；`/api/history` | 你不差"记录"，差"**可重放的日志形态**"（见 P4，论文可写） |
| 11 | Web/多端 GUI | web 前端 + 一堆 client-ui-* 页 | **鸿蒙 App「宥枢」+ ECHO 控制台 + display-live 大屏 + 内核网页，四端都有** | **这局你赢**。以后 harness 新能力直接长进鸿蒙 App 的界面，复用 FusionClient 模式 |
| 12 | 记忆 | 会话日志 + session-query（SQLite 检索）——**记忆 = "发生过的完整记录"，不会忘、不会巩固、没有情绪** | `src/memory.js`（180KB）+ neuro/sleep/emotion/psyche/regions：形成/集群/萌发/试探/就近/情境；两量隧道（长度=深度、宽度=可及性）；睡眠捕获/回放/做梦/搬家；真实时间三淡忘；脑区发育；竞争抑制；神经递质；自我信念与把握度 | **这一项你完胜**。这是"相互优化"里你能反哺 DSH 的核心资产（见 4.2） |

**总分**：12 项里你有 3 项领先（记忆、审批自改、多端 GUI）、3 项持平（agent 循环、技能、持久化）、
6 项缺失或半成品（目标、待办、日程投递、团队任务板、工具级审批、事件溯源日志）。
所谓"进化为 harness"，就是把缺的这 6 项用你自己的套路补上，领先的 3 项一行不动。

---

## 三、进化路线（分四期，每期独立可演示、可答辩）

> 通用做法（延续你的「零侵入」铁律）：**每个新能力 = 一个新 hub 文件 + start.js 路由拦截 + agent.js 工具 + 页面入口 + 自检脚本**。
> 不改 `server.js` 主路由表，不碰 `memory.js` 规则，不碰融合链路。

### P1 「她也有目标」—— 目标 + 待办 + 睡前续跑（本周可做，约 2~3 小时）

新增文件：
- `src/goal.js`：一个她一个当前目标。
  - `create/edit/pause/resume/complete/blocked` 五态 + round 计数（借鉴 DSH `dsh-goal`：每会话一目标、CAS 防旧值覆盖、`maxGoalRounds` 默认 256 上限、blocked 给稳定策略码）。
  - "想要"的升级路径：`desire.js` 里已有的"想要的、不想再遇到的"→ 用户说一句"这个月把论文第三章写完"就能变成目标。
- `src/todo.js`：`todo_write/list`，落盘 `data/todo.json`（照 fusion-link.json 的"启动加载 + 写盘失败不致命"写法）。
- `agent.js` 加 3 个工具：`goal_set` / `todo_write` / `todo_list`（照现有工具的手写 schema 写法）。
- **睡前反思挂钩**：`sleep.js` 回放优先级里，"和当前目标有关的事"排前（她真的记得自己要做的事）——这正是你记忆系统的强项，DSH 做不到这种"目标×记忆"联动。

接口：`GET/POST /api/goal`、`GET/POST /api/todo`（在 start.js hub 层加，不碰子进程主逻辑）。

页面：鸿蒙 App「设置」页加一小块"她的目标"只读卡（复用 FusionClient 拉接口的模式），或先只在 ECHO 面板显示。

验收（照 `check-fusion.mjs` 的套路写 `check-harness.mjs`）：
1. `POST /api/goal` 建目标 → `GET /api/goal` 读回，CAS 冲突时旧值不被覆盖；
2. 睡眠触发后，日志出现"目标相关回放优先"记录；
3. 设置页（或 ECHO）能看到目标与待办条数，断网不白屏。

### P2 「她会提醒你，也会等自己」—— 定时提醒 + 预想校验（1~2 小时）

- `src/schedule.js`：`schedule_create/list/delete/update`，支持 after/every/daily/weekly/cron（精简版即可，不需要 DSH 那么完整的方言），落盘 `data/schedule.json`；到点把提醒投递进对话（复用 `stream.js` 的推流；`/api/events` SSE 已有，正好当载体）。
- **和你记忆哲学的结合点**：把 `foresee.js` 的"预料自己"升级为正式日程——到时间对照一次：对了=自我把握度上升（belief），错了=`conflict('预料落空')`（systems.js 里已有点，循环起来就是你独有的"自我校验日程"）。
- 页面：鸿蒙 App「记忆」页下加"日程"小节，或首页卡片。

验收：创建一条 60 秒 after 提醒 → 到点对话里收到该提醒；重启内核后提醒仍在；`check-harness.mjs` 覆盖。

### P3 「一个团队，不是五个孤岛」—— 多她任务板 + 互相发消息（2~4 小时）

- 把 `fusion-link.json` 的共享状态套路抽成通用的 `src/team.js`：
  - `members`（就是现在的多个她 + 用户端），`tasks`（共享任务板：title/owner/status/blocked_by，CAS 更新——DSH agent-team 同款语义），`messages`（她与她的消息队列，可在各自对话里送达）。
- `agent.js` 加 2 个工具：`team_task_create/claim/complete`、`send_message`（指定某个她）。
- 各自独立记忆不变（这是你的优点，DSH 团队是同共享目录）——改成"独立记忆 + 共享任务板"，论文可写「多记忆体的协同」。
- 复用你已验证的零侵入套路：只加 hub 文件 + `start.js` 拦截 `/api/team/*`，不碰 `GM_MAX_AIS` 的多她启动逻辑。

验收：她 A 建任务 → 她 B `team_task_list` 看到并 claim → 完成 → A 收到完成消息 + 事件流可见；断网降级不报错。

### P4 「边界与章程」—— 工具级审批分级 + 可重放会话日志（3~5 小时，论文素材最多的一期）

- 审批分级：把 `selfcode.js` 的"改代码要 approve + 自带测试回滚"扩成统一 `src/approval.js`：
  - 每个工具带一个策略：`allow`（画画/查时钟）/ `ask`（上网、截图）/ `propose+test`（改代码，走 selfcode）。offline 时 ask 降级为拒绝并诚实说明（对应 DSH `dsh-sandbox-policy` 的 read-only 兜底哲学）。
- 会话日志：新开 `data/session-log/` 每会话一个 JSONL append-only（user/assistant/tool/goal/sleep 事件），
  启动时可"重放"恢复（你已有 SQLite 持久化，这层日志是给"事件溯源/论文"用的，与记忆库并存不冲突）。
- 页面：ECHO 或 App 设置页加"最近一次审批"与"日志导出"入口。

验收：`check-harness.mjs` 断言"上网在 ask 策略下被拦/被确认"；日志文件按 JSONL 追加且可重放出一段对话。

> 每期做完都顺手把 `scripts/check-harness.mjs` 的断言行号对齐（你之前踩过"grep 截断误判"的坑，
> 自检脚本是你们验证文化的核心，别省）。

---

## 四、相互优化（这半是"你能反哺 harness 的地方"，认真写）

### 4.1 你的系统从 DSH 拿（= 第三节 P1~P4，全是小文件新增，不重构）

一句话总结：**缺的不是引擎，是"章程层"**——目标、待办、日程、任务板、审批分级、日志。
这些在 DSH 里是独立小包，在你这里就应该是独立小 js + hub 路由 + 工具（你的融合链路证明了这个玩法可行）。

### 4.2 DSH 能从你这里拿什么（已对照源码，写进论文"创新点"也成立）

1. **记忆引擎**：DSH 的记忆 = 事件日志 + SQLite 检索，"不会忘、不会巩固"。而你的 memory.js 有：
   间隔复习（`TUNNEL.depthUp` 的"快忘了才想起来加得最深"）、睡眠整合（`systems.js` 的
   海马→皮层的 `_relocate` 巩固搬家）、三淡忘（细节→要旨→印象）、情绪标记、竞争抑制、
   自我信念与把握度。**建议**:做成 `dsh-memory-engine` 挂在 session 旁——模型历史仍由事件日志保证
   完整，但"该想起什么/哪些旧结论被推翻过"由记忆引擎给线索。这是 session-query 的自然升维。
2. **技能 = 运行时开关 + 诚实声明**：`skills.js` 的 `set()/offPrompt()`——关掉的技能要写进系统提示
   "你现在做不了 X"，模型就不会硬要去做。DSH 的技能目录是静态注册，值得吸收这个姿态。
3. **认知时钟/精力预算**：`src/clock.js` + `FATIGUE/EFFORT` 规则——读得越多、做得越久，
   focus 下降、脑力疲劳累积。harness 已有 spill/compaction，但"量化疲劳并让它影响行为"是独特的。
4. **审批式自改代码**：`selfcode.js` 的 propose → decide → **备份 → apply → 真跑测试 → 不过全量还原**
   + `PROTECTED` 边界文件，是"安全自治"的完整闭环，答辩可直接讲。
5. **防内部状态泄漏**：`agent.js` 的 `containsStateDump/safeFinal`——模型把内部状态模板复述出来时
   自动重试。任何 harness 的系统提示越复杂，越需要这个兜底。

### 4.3 红线（进化时**不许动**的东西）

- `memory.js` 及 neuro/sleep/emotion/psyche 的规则是内核，**不许改成查表/模板**（她的记忆是长出来的，不是搭出来的）。
- `fusion-link.js` 与三端融合链路一行不动（答辩演示的地基）。
- 主次定位不变：**鸿蒙 App 是主体**，harness 能力是它的支撑（延续 README 的定位）。
- 离线签名/打包/自检的既有流程不动。

---

## 五、"具体该如何操作"浓缩版

1. **确认你把"harness 格式"理解为第一节的十项能力**（目标/待办/日程/子代理任务板/技能/工具策略/沙箱审批/会话日志/工作流/控制台）——是的话，往下走。
2. 按 **P1 → P2 → P3 → P4** 逐期落地，每期产出：新 hub 文件 + start.js 路由 + agent 工具 + 页面入口 + `check-harness.mjs` 自检 + 真机截屏。
3. 每次演示前跑 `bash scripts/start-fusion.sh`（一键起内核+自检+编包）确认旧链路没被新能力碰坏。
4. 论文可引用的三句话：
   - 「系统从'会记忆'进化为'有目标的自主运行框架'」= P1 的 goal×记忆联动；
   - 「多记忆体通过共享任务板协同」= P3；
   - 「安全自治：审批+测试+全量回滚」= selfcode（已存在）+ P4 分级。
5. 本文档由代理人产出；对照所用 DSH 源码为机器上已安装的 DeepSeek Harness 0.2.0-rc.2（`resources/app.asar` 内联的运行时，已解包核对）。