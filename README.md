# 宥枢 —— 基于 HarmonyOS 的智能伙伴应用

> 会自己长记忆的 AI 伙伴：**鸿蒙（HarmonyOS / ArkTS / ArkUI）App 为主体**，
> 宥枢仿生记忆神经网络内核为支撑，融合链路把三端连成一条真实数据链。

![首页](./docs/screenshots/home.jpeg)  ![对话](./docs/screenshots/chat.jpeg)  ![神经图谱](./docs/screenshots/mind.jpeg)

---

## 〇、在线演示链接（可直接打开）

| 名称 | 链接 | 说明 |
|---|---|---|
| 🌐 宥枢网页端 | http://8.148.15.231/yoshu/ | 内核自带大脑（**对话 / 脑图 / 本子 / 图片 / 资料 / 设置** 6 大模块），**线上真实数据** |
| 🖥️ 智能体 12 步工具回路大屏 | http://8.148.15.231/live/ops-live.html | OPS 大屏：工具轨迹 + 实时指标 |
| 🧠 记忆神经网络大屏 | http://8.148.15.231/live/neural-live.html | 神经网络可视化大屏 |
| 🔗 三端联动大屏 | http://8.148.15.231/live/yishu-live.html | 三端链路实时状态 |
| ⚙️ 智能体控制台大屏 | http://8.148.15.231/live/agent-display-index.html | 智能体运行面板 |
| 🔔 融合链路状态 API | http://8.148.15.231/yoshu/api/fusion/status | JSON：三端在线 / 共同记忆 / 事件流 |

> 说明：大屏与网页端已部署到公网服务器（Nginx `/live/` + `/yoshu/` 反代，自动携带访问令牌），
> 打开即用、无需本地配置。核心演示建议仍用本地模拟器 + 本机内核（数据最完整）。

---

## 一、这是什么

「宥枢」是一个运行在鸿蒙设备上的 AI 智能伙伴应用（bundleName `com.yoshu.mind`）：

- **会自己长记忆**：聊天内容自动沉淀为记忆，下次打开还在
- **有自己的时间**：会醒、会困、会睡，睡眠时整理记忆（可哄睡 / 唤醒 / 此刻想想）
- **有内在状态**：神经图谱可视化大脑网络与情绪链接，情绪随时间生长
- **有智能体**：内置类 Claude Code / Codex 的智能体工作台（目标 → 拆解 → 工具 → 审批 → 结果）

### 界面一览（模拟器实拍）

| 页面 | 截图 | 说明 |
|---|---|---|
| 首页 | ![首页](./docs/screenshots/home.jpeg) | 一键入口：状态 / 神经图谱 / 智能体 / 她的世界 |
| 对话 | ![对话](./docs/screenshots/chat.jpeg) | 和宥枢聊天，接入云端记忆内核 |
| 记忆 | ![记忆](./docs/screenshots/memory.jpeg) | 聊天记忆 + 活动记录，可「记一笔」 |
| 设置 | ![设置](./docs/screenshots/settings.jpeg) | 运行模式（自动联动 / 独立演示）、内核地址、访问令牌 |
| 状态 | ![状态](./docs/screenshots/state.jpeg) | 她醒着 / 心境 / 时间进度（实时来自内核） |
| 神经图谱 | ![神经图谱](./docs/screenshots/mind.jpeg) | 来自内核的真实脑区网络（海马、颞叶…） |
| 智能体 | ![智能体](./docs/screenshots/agent.jpeg) | 目标 / 待办 / 任务区工作台 |
| 智能体 · 真实模型回路 | ![真实模型回路](./docs/screenshots/agent_realmodel.jpeg) | 连真实 OpenAI 兼容端点跑通「读 README 总结成三点」 |
| 智能体 · 词库 | ![词库](./docs/screenshots/agent_lexicon.jpeg) | 本地业务词库 631 条（同义词 / 口语 / 术语） |
| 智能体 · 运行指标 | ![运行指标](./docs/screenshots/agent_metrics.jpeg) | 每步 token / 速率分布 / 历史统计 |
| 本子 | ![本子](./docs/screenshots/notebook.jpeg) | 宥枢自己写的日记 |
| 画作 | ![画作](./docs/screenshots/drawings.jpeg) | 宥枢自己画的画 |
| 她 · 会话 | ![她](./docs/screenshots/her.jpeg) | 与「她」的多轮会话列表 |
| 资料库 | ![资料库](./docs/screenshots/library.jpeg) | 发给她的文件资料 |
| 计划 | ![计划](./docs/screenshots/schedule.jpeg) | 她的计划清单 |
| 睡眠 | ![睡眠](./docs/screenshots/sleep.jpeg) | 哄睡 / 唤醒 / 此刻想想 |

> 📷 以上截图均来自本地模拟器（Mate 90 Pro，1280×2832）实拍，与部署到设备上的界面一致。

### 控制台与配套大屏（浏览器演示）

| 界面 | 截图 | 说明 |
|---|---|---|
| 智能体 12 步工具回路 | ![工具回路大屏](./docs/screenshots/console_ops.jpeg) | `display-live/ops-live.html`：宥枢工具调用轨迹 + 实时指标 |
| 工具回路 · LIVE 实测 | ![LIVE 实测](./docs/screenshots/console_ops_live.png) | OPS 大屏真实运行画面（0.9s 轮询融合中枢） |
| 记忆神经网络 | ![神经网络大屏](./docs/screenshots/console_neural.jpeg) | `display-live/neural-live.html`：宥枢记忆神经网络可视化 |
| 三端联动大屏 | ![三端联动](./docs/screenshots/console_yishu.jpeg) | `display-live/yishu-live.html`：三端链路实时状态 |
| 智能体控制台 | ![智能体大屏](./docs/screenshots/console_agent.jpeg) | `display-live/agent-display-index.html`：智能体运行面板 |
| 毕设资料图谱 | ![资料图谱](./docs/screenshots/atlas.jpeg) | `yishu-atlas/`：作品 / 方法 / 卡片笔记可视化图谱（银灰主题） |
| 宥枢网页端 | ![内核网页](./docs/screenshots/kernel_web.jpeg) | 公网 `http://8.148.15.231/yoshu/`：宥枢大脑（醒睡 / 对话 / 脑图 / 会话） |

**宥枢网页端 · 各模块（公网实测）**

| 模块 | 截图 | 说明 |
|---|---|---|
| 本子 | ![网页本子](./docs/screenshots/kernel_web_notebook.jpeg) | 宥枢自己写的东西 |
| 图片 | ![网页图片](./docs/screenshots/kernel_web_gallery.jpeg) | 它画的画和截的网页 |
| 资料 | ![网页资料](./docs/screenshots/kernel_web_files.jpeg) | 她交的文件、资料库、定好的事 |
| 设置 | ![网页设置](./docs/screenshots/kernel_web_prefs.jpeg) | 偏好设置面板 |

> 💡 网页端 6 大模块为实时界面（对话/脑图/本子/图片/资料/设置），上表展示非 WebGL 渲染的模块；
> 脑图（WebGL）需在真实浏览器中查看：http://8.148.15.231/yoshu/

> 打开方式：`python -m http.server 8000 --directory display-live` → 浏览器访问各页面，
> 右下角指标条 LIVE 显示 App 真实运行指标（经融合链路），内核离线时回退 SIMULATED 并标注。

---

## 二、架构

![宥枢整体框架：对话与感知、仿生大脑引擎、睡眠巩固与自我进化三层](./hongmo/xuqiongshu-main/xuqiongshu-main/docs/architecture.png)

> 上图为**本项目（宥枢内核）真实架构图**：对话与感知、仿生大脑引擎、睡眠巩固与自我进化三层，
> 出自内核文档 `xuqiongshu-main/xuqiongshu-main/docs/architecture.png`。

![她的记忆是怎么长出来的：零件、一件记忆的一生、回忆流程、八个脑区、四种神经递质](./hongmo/xuqiongshu-main/xuqiongshu-main/docs/memory-overview.png)

> 上图为本项目内核的记忆形成总览图（`docs/memory-overview.png`）：零件、记忆的一生、回忆流程、脑区与神经递质。

### 三端融合（一条真实数据链）

| 端 | 角色 | 技术栈 |
|---|---|---|
| **宥枢（鸿蒙 App）** | 主体 · 要交付、编译、演示的作品 | ArkTS / ArkUI（HarmonyOS NEXT，API 26） |
| **宥枢内核** | 支撑 · 记忆神经网络 + 融合链路中枢（`/api/fusion/*`） | Node.js（`hongmo/xuqiongshu-main`） |
| **ECHO 控制台** | 工具 · HDC 图形界面 + 链路上第三端 | Electron（不入库，见下方说明） |

- App 默认**自动联动**：打开即探测内核并上报心跳，通了用真实数据，断了自动降级本地，不白屏；
- 设置页可一键切「独立演示」完全离线；
- 鸿蒙端写一句话，ECHO 与网页端立刻读得到（共同记忆 / 联动事件流）。

```
┌─────────────┐   HTTP + x-fusion-token   ┌──────────────────┐
│  宥枢 App    │ ─────────────────────────▶ │  宥枢内核 Node    │
│ (HarmonyOS)  │ ◀───────────────────────── │  /api/fusion/*    │
└─────────────┘   心跳/对话/图谱/记忆      └──────────────────┘
```

---

## 三、快速开始

### 鸿蒙 App（主体）

1. 用 **DevEco Studio**（26.x）打开：
   `hongmo/openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master`
2. File → Sync Project
3. 配签名（自动生成调试证书即可）
4. 选模拟器 / 真机 → Run

> 命令行一键「编译 → 签名 → 装包 → 启动」见 `hongmo/scripts/run-yunmoai.sh`；
> 完整打包分发流程见《鸿蒙运行与打包分发指南.md》。

### 内核 + 自检

```bash
node scripts/check-env.mjs            # 环境自检：Node / hdc / DevEco / ohpm / hvigor
node scripts/check-fusion.mjs         # 三端融合链路自检（9 项真实 HTTP 断言）
bash scripts/start-fusion.sh          # 一键：起内核 → 自检 → 编译签名 → 接线说明
```

> 脚本位于 `hongmo/scripts/`，请在其中运行。

### 内核地址（三级优先级）

1. App「设置」页运行时覆盖（不用重新编译）；
2. 编译期默认 `EnvConfig.DEFAULT_BASE_URL`（当前云端 `http://8.148.15.231/yoshu`）；
3. 本机联调 `http://127.0.0.1:7788`（配合 ECHO 反向端口映射）。

---

## 四、仓库结构

```
.
├── README.md                       # 本文件
├── privacy.json                    # 隐私配置
└── hongmo/                         # 工作台
    ├── openharmony-App-YunmoAi-master/   # ★ 主体：鸿蒙应用（内层同名目录为工程根）
    ├── xuqiongshu-main/                  # 支撑：宥枢神经网络内核（Node）
    ├── yishu-atlas/                      # 配套：毕设资料图谱（浏览器端）
    ├── display-live/                     # 配套：答辩大屏（实时指标 LIVE）
    ├── assets/                           # 品牌资源
    ├── scripts/                          # 构建/签名/自检/部署脚本
    └── *.md                              # 架构、融合、部署、审计等文档
```

---

## 五、文档导航

| 文档 | 内容 |
|---|---|
| [README（详细）](hongmo/README.md) | 全量说明：跑通三端、改造记录、验证结果 |
| [架构与需求分析](hongmo/架构与需求分析.md) | 主次划分、低耦合分层、真实接口表 |
| [融合联动说明](hongmo/融合联动说明.md) | 三端怎么从各跑各变成一条数据链 |
| [鸿蒙运行与打包分发指南](hongmo/鸿蒙运行与打包分发指南.md) | 打开 / 打包 / 装到别的设备 |
| [服务器部署指南](hongmo/服务器部署指南.md) | 部署到公网（阿里云 ECS）：systemd / Nginx TLS / 令牌 |
| [接口映射表](hongmo/接口映射表.md) | 鸿蒙端 ↔ 内核全部接口映射 |
| [品牌图标说明](hongmo/品牌图标说明.md) | 插画统一三端图标 |
| [UI 审计与优化](hongmo/UI_AUDIT_2026-11-30.md) | 全页面审计 + 修复清单 + 下一步路线 |

---

## 六、安全说明

- ✅ **签名私钥不入库**：`hongmo/scripts/signing/`（含 `.p12` 私钥）已排除；
- ✅ **访问令牌已置空**：`EnvConfig.ets` 的默认 `FUSION_TOKEN` 已清空，联调时在 App「设置」页填写服务器 `kernel.env` 中对应值；
- ✅ 模拟器镜像（GB 级 `.img/.qcow2`）、构建产物、依赖缓存（`node_modules` / `oh_modules`）、ECHO 工具源码均不入库；
- ℹ️ ECHO（Electron 融合控制台）为第三方开源工具（上游 liriliri 系列），如需复现可参考 `hongmo/README.md` 中说明自行 `npm install && npm run build`。

---

## 七、关于演示视频

项目自带演示视频（`doc/video/app.mp4`，约 0.8 MB），位于鸿蒙工程 `doc/` 目录下，可作为答辩 / 演示素材。

![视频封面](./hongmo/openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master/doc/images/video.png)

> 上图为视频封面（源自原版工程 doc/，仅示意占位）。

---

> **题目建议**：《基于 HarmonyOS 的智能伙伴应用「宥枢」设计与实现》
> 主体是鸿蒙应用；宥枢神经网络、Node 服务、ECHO 均为支撑技术栈。

---

## 八、项目计划书与素材库

- 📋 **[项目计划书](./docs/项目计划书.md)**（另附 [Word 版](./docs/项目计划书.docx)）：任务背景/目标/详细内容/技术路线/实施计划/素材清单
- 🖼️ **真实截图素材库**：`docs/screenshots/`（40 张，App 全页 + 智能体专题 + 控制台大屏 + 真机图）
- 🎬 演示视频：鸿蒙工程 `doc/video/app.mp4`（0.8 MB）
- 📚 文档体系（15 篇）：需求 / 设计 / 接口 / 部署 / 审计 / 复盘（见第五节导航）
- 🗂️ 知识卡片：`yishu-atlas/vault/`（64 篇：作品库 / 方法库 / 开发日志）
- 🌐 公网在线演示：`http://8.148.15.231/yoshu/` 与 `/live/*` 大屏（见第〇节）

### 截图素材总览（40 张）

| 类别 | 截图 |
|---|---|
| App 一级页 | 首页 / 对话 / 记忆 / 设置 / 设置·终版 |
| App 二级页 | 状态（当前/顶部/终版）· 神经图谱（实拍/动效）· 智能体（工作台/家用/真实回路/词库/指标）· 本子 · 画作 · 她·会话 · 资料库 · 计划 · 睡眠 |
| 控制台大屏 | OPS 工具回路·LIVE 实测 · 神经网络大屏 · 三端联动 · 智能体控制台 · 图谱 |
| 真机/历史实测 | yishu_home_real / yishu_mind_real（图谱/情绪/清单）/ yishu_fusion / fusion_after / fusion_stable / apple_fusion / yishu_new_memory / neural_live / ops_live_shot