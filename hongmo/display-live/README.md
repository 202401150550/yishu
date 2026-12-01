# 宥枢 · 三端联动实时大屏

从 `agent-display-main`（Agent 战术大屏 v10.0）派生的**真实数据版**。
只改造了 **OPS 纸面工程** 一款主题，其余 9 款主题原样保留，仍可用「换主题」切换。

> 原版全部数据由本地模拟器生成；本版 OPS 主题里的数字、事件流、三端卡片、执行代码，
> **全部来自本机融合中枢的真实接口**，不再随机生成。

---

## 一、怎么打开

**前置条件**：融合中枢正在运行（`node start.js`，监听 `127.0.0.1:7788`）。

方式 A（最省事）：双击 `yishu-live.html`，地址栏确认带 `#ops`，例如
`file:///C:/Users/admin/Desktop/hongmo/display-live/yishu-live.html#ops`

方式 B（推荐，跨域最稳）：在本目录起静态服务器
```cmd
cd /d C:\Users\admin\Desktop\hongmo\display-live
python -m http.server 8080
```
浏览器打开 `http://127.0.0.1:8080/yishu-live.html#ops`

- OPS 是 Canvas 2D，不需要 WebGL、不需要联网、不需要装任何依赖。
- 页面右上有「换主题」按钮：另外 9 款是**原版模拟数据**，只作视觉参考，答辩时不要停在那几页。
- 中枢没启动时，页面会诚实显示「中枢未启动 · 请先运行 start.js」，不会假装成功。

---

## 二、真实数据从哪来

数据源：`http://127.0.0.1:7788/api/fusion/status`（每 900 毫秒拉一次）。
该接口已开跨域许可，服务端只监听本机，不暴露到局域网。

| 大屏位置 | 取自真实字段 |
| --- | --- |
| 顶部 `ONLINE` | `online` / `total` |
| 顶部 `MEMORY` 共同记忆 | `memory[].length` |
| 顶部 `EVENTS` 联动事件 | `events[].length` |
| 顶部 `PINGS` 心跳 | `stats.pings` |
| 左下事件流 | `events[]` 的 `label` / `text` / `kind`，只写没见过的新事件 |
| 右下三端卡片 | `peers` 的 `label` / `online` / `pings` / `secondsAgo` |
| 中部提示条 | `三端在线 X / Y · 共同记忆 N 条 · 心跳 M 次` |
| 浏览器标签页 | `宥枢 X/Y · 三端名字`（方便一眼确认数据源是活的） |
| 执行代码面板 | 换成真实的 `fusion-status.js` / `fusion-note.js` / `fusion-ping.js` 调用 |

**大屏只读，不写数据，也不参与 `PEERS` 在线计数**，所以鸿蒙 App 里稳定的 `3/3 在线` 不会被改成 4。

---

## 三、真跑过的验证记录（2026-11-29）

| 验证项 | 真实结果 |
| --- | --- |
| 融合中枢接口 | `curl` 实测返回 `online:3, total:3`，三端名字齐全，1 条共同记忆 |
| 静态服务 | `HTTP 200` |
| JS 语法 | `node --check` 通过（整页 1 个内联脚本块，未被改坏） |
| 无头浏览器渲染 | Chrome headless 真实渲染并截图 → `preview.png` |
| 截图上的数字 | `3/3`、共同记忆 **2** 条、心跳 **86** 次、事件流 2 条真实事件 |
| 渲染后 DOM 的标题 | `<title>宥枢 3/3 · 虚穹枢内核 / 鸿蒙应用「宥枢」 / ECHO 控制台</title>` |
| 数据是不是活的 | 第一次读接口是 1 条记忆，截图时已是 2 条 —— 数字自己变了，不是写死的 |

---

## 四、改了什么、没改什么

改造脚本：`make_live.py`（每处替换都带断言，原文件对不上会直接报错，不会静默改坏）。
从原版 `index.html` 复制到 `yishu-live.html` 后，只动了 OPS 主题这 5 处：

1. 浏览器标题 `<title>`
2. 模拟引擎 `step()` → 改成拉取 `/api/fusion/status`，飞轮 / 连线 / 粒子等视觉骨架保留
3. 加「真实联动模式」标识、面板改名、执行代码换成真实链路
4. `renderStats()` → 六项指标换成真实读数
5. `renderAgents()` → 12 个模拟席位换成真实三端

**没改的地方**：文件头版权声明、`DEVELOPED BY @赛博老爸` 水印、其余 9 款主题、系列外壳、`LICENSE`。

### 为什么没有按「改 10 个 mount 函数」来做

1. **10 套彼此独立的状态机**：源码里有 11 个不同的 `log()`、10 套 `simStep/step`，README 明说「修改 SPIDER 的配置不会自动同步到 NEURAL」。全改 = 10 倍工作量且极脆弱。
2. **语义对不上**：那些主题是围绕 12～31 个 Agent 设计的，而真实系统只有 **3 个端**。硬把 3 端塞进 12 工位，画面反而更假。
3. **离线风险**：NEURAL / FACTORY / NEBULA 要联网从 jsDelivr 加载 three.js，答辩现场断网就白屏。
4. **署名不能抹，但改代码本身是允许的**：PolyForm Noncommercial 1.0.0 的
   「Changes and New Works License」明确授权修改与派生（非商业目的），
   「Notices」条款只要求随副本保留许可条款与版权行。
   所以能做「改数据源」，不能做「删水印、改署名、声称是自己原创」——
   这是**署名/归属**要求，不是「改别人作品就违法」。

结论：**1 款真数据 + 9 款原样留着当视觉参考**，比 10 款半真半假更符合真实场景。

---

## 五、授权与署名（重要）

### 答辩容易被问：改了别人的代码，算不算违反授权？

**不算。** 按 LICENSE 原文逐条对照：

| 问题 | 条款原文 | 准确答案 |
| --- | --- | --- |
| 能改代码吗 | `Changes and New Works License`：「grants you an additional copyright license to **make changes and new works based on the software** for any permitted purpose」 | **能**，明确授权修改和做派生作品 |
| 毕设能用吗 | `Noncommercial Organizations`：教育机构使用属 permitted purpose；`Personal Uses`：研究、实验、个人学习同样允许 | **能**，学校科研和个人学习都在允许范围 |
| 什么不行 | `Noncommercial Purposes` + `Notices` | ① **商业使用**；② 分发时不附许可条款 / 删掉 `Required Notice: Copyright (c) 2026 赛博老爸`；③ 抹掉水印与作者署名、声称原创 |
| 我们实际做了什么 | — | 派生 `yishu-live.html`，**只改 OPS 一款主题的数据源**；`LICENSE`、文件头版权、水印、其余 9 款全部原样保留 → 属于合规的「带署名派生作品」 |

> 别把两件事混在一起：**法律授权**（LICENSE，允许改、禁止商用与删署名）
> 和 **项目自己的开发约定**（例如另一个看板 `AGENTS.md` 写「不要加联网请求」）不是一回事。
> 后者是作者对复现方式的建议，不是法律禁令；但尊重它更好解释、也更好复现。

### 本目录遵循的规则

- 原项目：**PolyForm Noncommercial License 1.0.0**，`Copyright (c) 2026 赛博老爸`。
- 毕设 / 个人学习 / 学校科研：**免费可用**。
- 必须保留：`LICENSE`、文件头版权声明、页面内 `DEVELOPED BY @赛博老爸` 水印 —— 本目录已全部保留。
- 商业用途（公司、交付客户、集成进付费产品）需联系作者授权：`cyberdaddyleo@outlook.com`。
- 原项目说明文档留存为 `原项目README.md`。

---

## 六、答辩演示脚本

1. 启动融合中枢（`node start.js`），确认鸿蒙 App 显示 `3/3 在线`。
2. 电脑打开本大屏 → 看到 `3/3`、三端名字、共同记忆、心跳在实时刷新。
3. 在**鸿蒙手机**上点「验证联动」。
4. 大屏左下事件流立刻多一条「鸿蒙应用「宥枢」· …」，共同记忆 +1，心跳增加；浏览器标签同步变化。
5. 讲法：**手机 App 是主体，大屏是只读观察端（监控台 / 展厅演示屏）**，负责把三端联动过程可视化；大屏不假装自己有 12 个 Agent，也不参与在线计数。

---

## 七、已知边界

- 大屏不写数据、不发指令，纯只读；所有真实动作仍由鸿蒙端 / ECHO / 内核产生。
- 页面上的 3D 飞轮、粒子、连线是**视觉动画**（原版骨架），不代表真实任务在跑；真实的是旁边那些数字和事件文字。
- 另外 9 款主题仍是模拟数据，切换过去会看到假指标，别在答辩时停留。
- 若要把大屏嵌进 ECHO 控制台，把 `yishu-live.html` 作为静态资源放进 ECHO 的 `public/` 再用 iframe 引入即可，接口地址不用改。


---

## 八、宥枢智能体 OPS 大屏（ops-live.html · 模拟回放）

> 把「智能体内部操作流程」可视化的实验版：12 步工具回路 + Token 消耗速率 + 缓存命中率。
> 数据是**真实结构样本（usage 字段与 DeepSeek 一致）的模拟回放**，不是真实采集；真实接入见
> 《OPS模拟测试复盘.md》第五节的 4 步。

打开方式（三种任选）：
- 双击 `ops-live.html`（浏览器里按 T 或主题面板可切到 OPS；默认也可直接 `#ops` 锚点进入）
- 或本地静态服务：`python -m http.server 8080 --directory .` → `http://127.0.0.1:8080/ops-live.html#ops`
- 重新生成（改了脚本后）：`python scripts/make-ops-live.py`

内容：右下角「宥枢 · 运行指标」条实时展示 TOKEN 速率 / 缓存命中率 / 本轮消耗 / 工具步数；
标题与 12 个「智能体」面板已改写为 12 步工具回路语义。水印与 LICENSE 保留（PolyForm Noncommercial）。
