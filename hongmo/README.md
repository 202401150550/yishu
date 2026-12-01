# 宥枢 —— 基于 HarmonyOS 的智能伙伴应用

> **文档导航**
> - **[《融合联动说明》](./融合联动说明.md)** —— 本轮重点：三个项目怎么从「各跑各的」变成「一条真实数据链」，含架构图、答辩演示三步、9 项自检结果
> - **[《架构与需求分析》](./架构与需求分析.md)** —— 主次划分、取舍清单、低耦合分层、真实接口表、命名与题目方案，毕设论文可直接引用
> - **[《鸿蒙运行与打包分发指南》](./鸿蒙运行与打包分发指南.md)** —— 怎么打开、怎么打包、怎么装到别的鸿蒙设备
> - **[《品牌图标说明》](./品牌图标说明.md)** —— 一张插画统一三端图标：生成脚本、11 个图标清单、分层图标配置、换图与版权提醒
> - **[《Harness 进化方案》](./Harness进化方案.md)** —— 把记忆系统进化为类似 DeepSeek Harness 的格式：12 项源码逐项对照（你 vs DSH）、P1~P4 分期路线图、相互优化建议（含可反哺 harness 的记忆引擎设计）
> - **[《UI 整体审计与优化指引》](./UI_AUDIT_2026-11-30.md)** —— 全页面源码审计 + 本轮缺陷修复清单 + P0~P3 下一步优化路线（安全区适配 / 三态统一 / 单手可达 / 视觉收尾）
> - **[《可视化与智能体优化 复盘·指正·交付》](./display-live/复盘指正与交付.md)** —— 11 轮实验的 Token 速率/缓存命中率实测结论、6 条不当之处指正（含模拟冒充、重复大括号、真实性边界）、7 条得当做法、可验收交付清单与后续待办
> - **[《服务器部署指南》](./服务器部署指南.md)** —— 把虚穹枢内核部署到公网服务器（Ubuntu/阿里云 ECS）：systemd 守护、Nginx 反代 + TLS、`ALLOW_PUBLIC`/`FUSION_TOKEN` 开关、App 访问令牌设置、备份回滚；含智链跨境部署实操经验的吸收
> - **大屏两个画面（模拟回放 / LIVE 真实指标）**：`display-live/ops-live.html`（宥枢 12 步工具回路）+ `display-live/neural-live.html`（宥枢记忆神经网络），由 `scripts/make-ops-live.py` / `make-neural-live.py` 幂等生成；打开方式：`python -m http.server 8000 --directory display-live` → `http://127.0.0.1:8000/ops-live.html#ops`（或 `neural-live.html`），右下角指标条 LIVE 显示 App 真实运行指标（经融合链路），内核离线回退 SIMULATED 并标注

> **主次定位（2026-11-29 修订）**：本作品的**主体是鸿蒙（HarmonyOS）应用**——
> 要在鸿蒙环境里打开、运行、编译、演示的就是它。虚穹枢神经网络、Node 服务、ECHO
> 都只是**为了实现鸿蒙端某几个功能而引入的支撑技术栈**，不是主角。
> 推荐题目：**《基于 HarmonyOS 的智能伙伴应用「宥枢」设计与实现》**。
> 上一版把神经网络写成"主"、鸿蒙写成"套壳"，方向反了，已纠正。

| 层级 | 项目 | 位置 | 角色 |
|---|---|---|---|
| **主体 · 鸿蒙应用** | 宥枢 App（原 YunMoAi 改造） | `openharmony-App-YunmoAi-master/...` | **主** —— 要交付、打开、编译、演示的作品；内建「共同记忆」同步能力 |
| **桥 · 适配** | MindGateway + 融合链路客户端 | `.../ets/core/gateway/`、`.../ets/core/fusion/` | 支撑 —— 低耦合分层；默认自动联动内核，断网自动降级本地 |
| **支撑 · 增强后端** | 虚穹枢神经网络 + 融合链路中枢 | 桌面版 `C:\Users\admin\Desktop\xuqiongshu-2.3.21\xuqiongshu-2.3.21`（**v2.3.21，已打融合补丁**；旧版 `xuqiongshu-main` 为 2.3.14 备份） | **次** —— 提供真实图谱/对话，并托管三端共享状态 |
| **支撑 · 开发工具** | ECHO 融合控制台 / DevEco / hdc | `echo-master/echo-master` | 否 —— 编译、签名、端口映射、装包；同时是链路上的第三端 |

**关键事实（本轮修订）**：App 默认从「独立演示」改为**「自动联动」**——
打开就主动探测后端并向融合链路上报心跳；通了就用真实数据，不通自动降级本地，
所有功能页照常可用、不白屏。设置页仍可一键切回「独立演示」完全离线。

**默认连接（2026-12-01）**：编译期默认地址已指向**阿里云服务器**
`http://8.148.15.231/yoshu`（含默认访问令牌）——装好即连云端记忆体，
用户无需任何配置。本机联调可在「设置」页改回 `http://127.0.0.1:7788`。

**全功能客户端（2026-12-01）**：鸿蒙 App 已从「四个功能页」扩展为内核的**全功能客户端**——
除对话/图谱/状态/融合外，新增：本子、画作、资料库、计划、睡眠控制（哄睡/唤醒/此刻想想），
以及设置页的 Skills 开关、Edge 音色选择、永不疲劳、近 24 小时用量。
数据层收敛在 `core/kernel/KernelClient`（19 个方法），全部接口映射见
[《接口映射表》](./接口映射表.md)。

以前三者「隔离」的根源是各跑各的：App 用假数据、ECHO 只看不发言、内核不知道有移动端。
现在三者通过内核的 `/api/fusion/*` 中枢共享**同一份在线状态、共同记忆与联动事件**，
鸿蒙端写一句话，ECHO 控制台与网页端立刻读得到。详见 [《融合联动说明》](./融合联动说明.md)。

**一键跑通三端（Git Bash）**：

```bash
bash scripts/start-fusion.sh            # 起内核 → 9 项自检 → 编译签名 → 打印接线说明
node scripts/check-fusion.mjs           # 只做三端链路自检（cmd 里也能跑）
bash scripts/start-fusion.sh --stop     # 停掉本脚本启动的内核
```

真跑过：自检 **9/9 通过**、`BUILD SUCCESSFUL`、`verify-app success`、**1.2 MB signed HAP**。
融合链路不依赖大模型 API Key，断网也能演示。

融合后已改名 **宥枢**、换图标、换包名 `com.yoshu.mind`，
并砍掉原 App 的商业运营壳（PRO、送 Credits、邀请好友、外部 CDN 图片、登录注册、3 个空 Tab）。

**2026-12-01 品牌全链路统一为「宥枢」**：内核侧（虚穹枢 → 宥枢）——
`package.json` 更名 `yoshu`、网页标题「宥枢」、融合链路标签「宥枢记忆内核」、
启动横幅/导出文件/README 全部清理旧名；在线更新已禁用（不再从上游官方仓库拉取，
防止覆盖定制内容）。鸿蒙 App 端名标签同步为「宥枢记忆内核 / 鸿蒙应用「宥枢」/ ECHO 控制台」。
详见 [《架构与需求分析》](./架构与需求分析.md)。

---

## 附：早期「工具链两端」视角（保留作背景）

ECHO 和 YunMoAi 曾被视为**一套工具链的两端**：

| | ECHO | YunMoAi |
|---|---|---|
| 位置 | 电脑（PC 端桌面应用） | 鸿蒙设备 / 模拟器（手机端应用） |
| 技术栈 | Electron + React 19 + TypeScript + Vite | ArkTS / ArkUI（HarmonyOS NEXT） |
| 作用 | 鸿蒙 HDC 的图形界面：管应用、看进程、查布局、开终端、截屏、端口映射 | 一个 AI 聊天应用 |
| 编译方式 | `npm run build`（Node 环境即可） | 必须用 DevEco Studio 编译 |
| 产物 | `dist/`（Electron 可执行目录） | `.hap` 安装包 |

**它们怎么配合**：宥枢 App 跑在设备上，要访问电脑上的内核。ECHO 自带「端口映射」功能，
可以把设备的 `127.0.0.1:7788` 反向映射到电脑的 `7788`，这样 App 不用关心电脑的局域网 IP。
（早期文档里的 8081 是原 YunMoAi 第三方后端的端口，融合后统一改为虚穹枢的 7788。）

---

## 一、跑通 ECHO（电脑端）

### 需要什么

| 项目 | 要求 | 你电脑现状 |
|---|---|---|
| Node.js | ≥ 18（推荐 20/22 LTS） | ✅ v22.22.2 |
| npm | 随 Node 安装 | ✅ |
| 鸿蒙设备 / 模拟器 | 想连真机才需要 | — |
| 编辑器 | **不需要**，记事本都能改 | — |

**编辑器是可选的。** ECHO 是普通 Node 项目，用 VS Code / Cursor / IDEA 打开只是为了改代码方便，
不装任何 IDE 也能跑：`npm install` → `npm run build` → `npm start`。

### 步骤

```bash
cd echo-master/echo-master

# 1. 拉取两个 git 子模块（缺了编译必失败）
git clone https://github.com/liriliri/electron-share.git src/share
git clone https://github.com/liriliri/icon-share.git src/renderer/icon

# 2. 装依赖
npm install

# 3. 下载 hdc 客户端与 uitestkit（运行时必需）
npm run resources

# 4. 开发模式
npm run dev

# 5. 生产构建 + 启动
npm run build
npm start
```

### ⚠️ 关键：ELECTRON_RUN_AS_NODE

如果你是在 **WorkBuddy / VSCode / Cursor 等 Electron 应用的内置终端**里跑，
会看到 `TypeError: Cannot read properties of undefined (reading 'getPath')`。

原因：这些宿主程序设了环境变量 `ELECTRON_RUN_AS_NODE=1`，它会让 Electron 退化成纯 Node 运行时，
`require('electron')` 返回路径字符串而不是 API 对象，于是 `app.getPath()` 崩溃。

**解法**：在 cmd 里执行前先清掉这个变量

```cmd
set ELECTRON_RUN_AS_NODE=
npm start
```

或在 PowerShell 里：

```powershell
$env:ELECTRON_RUN_AS_NODE = $null
npm start
```

用独立的 cmd 窗口（不是 IDE 内置终端）启动则不会遇到此问题。

---

## 二、跑通 YunMoAi（设备端）

### 需要什么

| 项目 | 要求 | 说明 |
|---|---|---|
| **DevEco Studio** | **必须装** | ArkTS 只能用它编译，没有命令行替代方案 |
| HarmonyOS SDK | DevEco 自带 | 26.x 是「一体化安装包」，SDK/ohpm/hvigor/Node/模拟器全内置 |
| 鸿蒙设备 / 模拟器 | 必须 | 可用 DevEco 内置的 Local Emulator |
| ohpm / hvigor | DevEco 自带 | 鸿蒙的包管理与构建工具 |
| Node.js | 不需要 | ArkTS 构建不走 npm |

> **这里必须装编辑器。** 和 ECHO 不同，YunMoAi 用的是华为专有的 ArkTS 语言 + ArkUI 声明式 UI，
> 编译器、SDK、签名、打包全在 DevEco Studio 里，命令行工具链不完整也不被官方支持。

### ✅ 本机已安装（全部在 D 盘）

| 组件 | 位置 |
|---|---|
| DevEco Studio 26.0.1 (Beta1) | `D:\Program Files\Huawei\DevEco Studio` |
| HarmonyOS SDK 26.0.1 (API 26) | `D:\HarmonyOS\sdk\HarmonyOS-26.0.1-B1` |
| ohpm 26.0.1.220 | `D:\...\DevEco Studio\tools\ohpm\bin` |
| hvigor 6.26.20 | `D:\...\DevEco Studio\tools\hvigor\bin` |
| Node v24.14.1 | `D:\...\DevEco Studio\tools\node` |
| 编译缓存 | `D:\HarmonyOS\cache\{ohpm,hvigor}`（C 盘已建联接） |

**环境变量（用户级，已持久化）**

```
DEVECO_SDK_HOME = D:\HarmonyOS\sdk
OHPM_HOME       = D:\HarmonyOS\cache\ohpm
HVIGOR_HOME     = D:\HarmonyOS\cache\hvigor
PATH            += DevEco 的 node / ohpm\bin / hvigor\bin
```

### 命令行「编译 → 签名 → 运行」一键完成（不用开 IDE）

```bash
bash scripts/run-yunmoai.sh            # 编译 + 签名 + 装包 + 启动
bash scripts/run-yunmoai.sh --no-run   # 只出包，给预览器演示用
```

真跑过：`hvigor BUILD SUCCESSFUL` → `verify-app success` → 1.2 MB signed HAP；
没连设备时**不会假装成功**，会列出预览器 / 模拟器 / 真机三条路。
也可以分两步手动跑 `build-yunmoai.sh` + `sign-yunmoai.sh`。

⚠️ 中间产物 `entry-default-unsigned.hap` 是**未签名包，装不上任何设备**，
必须用 `-signed.hap`。脚本用 DevEco 自带 SDK 的离线证书链签名，
**不用联网、不用华为账号**，可重复运行。签名材料在 `scripts/signing/`（含私钥，别提交 Git）。

### 想「打开看界面」，不必下载几个 GB 的模拟器镜像

本机 SDK 与 DevEco 自带的 **Previewer（预览器）都是 HarmonyOS 26.0.1 / API 26**，
和 App 的 `compatibleSdkVersion` 完全同版本。用 DevEco 打开工程里的 `.ets` 页面、
点 Previewer 就能直接渲染 ArkUI 界面。App 默认「自动联动」：连得上内核就用真实数据，
连不上自动降级本地数据，四个页面都有内容、不会白屏。
（上一版指南误判"镜像最高只到 API 17"，实读 `emulator.json` 里含 API 26.0.1，已纠正。）

完整流程与「装到别的设备」的规则见 [《鸿蒙运行与打包分发指南》](./鸿蒙运行与打包分发指南.md)。

### ⚠️ SDK 目录名的坑

hvigor 靠目录下的 `sdk-pkg.json` 识别版本，**目录名必须是 `<版本>-<标识>` 形式**：

| 目录名 | 结果 |
|---|---|
| `HarmonyOS-26.0.1-B1` | ✅ 正确 |
| `HarmonyOS NEXT2` | ❌ 报 "Cannot find the corresponding SDK version" |
| `default` | ❌ 同上 |

本机已建好目录联接：`D:\HarmonyOS\sdk\HarmonyOS-26.0.1-B1` → 实际内容目录。

### 在 IDE 里运行

1. DevEco Studio → Open → 选 **`D:\Users\admin\DevEcoStudioProjects\Yoshu`**
   （已建好的干净入口，目录联接到真实工程，不会选错层级）。
   备选原始路径：`openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master`（两层同名，选里面那层）
2. File → Sync Project
3. 配签名：`build-profile.json5` 的 `signingConfigs` 是空数组，用 DevEco 的
   **Automatically generate signature** 自动生成调试证书（命令行构建时会跳过签名，
   所以命令行产物叫 `entry-default-unsigned.hap`）
4. 选设备 → Run

> 若弹出「无法打开项目 / 选择一个 OpenHarmony 或 HarmonyOS 项目」，
> 说明选中的目录里没有 `build-profile.json5`（多半选到了外层或 `hongmo` 根目录），
> 排查表见 [《鸿蒙运行与打包分发指南》](./鸿蒙运行与打包分发指南.md) 路线 A 的报错小节。

### 内核地址（融合后）

原 YunMoAi 把地址写死在 `http://192.168.2.49:8081`（原作者自己电脑的 IP），
且网络层假设的是 `{status,data}` 包装协议 —— 与虚穹枢的裸对象接口**根本不兼容**。
融合后统一由 `core/gateway/XuqiongshuGateway.ets` 做协议转换，地址为三级优先级
（见 `entry/src/main/ets/common/net/EnvConfig.ets`）：

1. App「设置」页里改（preferences 的 `user_config_base_url`），**不用重新编译**
2. 编译期默认 `http://127.0.0.1:7788`（`EnvConfig.DEFAULT_BASE_URL`，虚穹枢端口）
3. 配合 ECHO 端口映射：加一条 **反向映射（reverse）** `tcp:7788` → `tcp:7788`，
   设备上的 `127.0.0.1:7788` 就等于电脑上的 `7788`

> ⚠️ 设备里的 `127.0.0.1` 指设备自己。装到别的鸿蒙设备时，
> 要么走端口映射，要么改成电脑局域网 IP，要么把内核部署到公网。
> 详见 [《架构与需求分析》](./架构与需求分析.md) 与 [《鸿蒙运行与打包分发指南》](./鸿蒙运行与打包分发指南.md)。

---

## 三、这次改了什么

### ECHO（electron 桌面应用）

| 问题 | 原因 | 处理 |
|---|---|---|
| `npm install` 报 ERESOLVE | `custom-electron-titlebar: ^4.2.8` 会解析到 4.4.1，它要求 electron >36，但项目锁了 30.5.1 | 精确锁定 `4.2.8` |
| 编译报缺模块 | `src/share`、`src/renderer/icon` 两个 git 子模块是空目录 | 补上克隆 |
| 缺 5 个 luna-* 依赖 | package.json 没声明，但 share 里在用 | 补 `luna-file-list` / `luna-video-player` / `luna-music-player` / `luna-text-viewer` / `luna-music-visualizer` |
| `luna-icon-list` 冲突 | `luna-file-list` 要求 `^0.6.1`，项目锁的是 `^0.2.5` | 升到 `^0.6.1` |
| tsc 报 baseUrl 已废弃 | 项目漏声明 typescript，被传递依赖带成了 6.0 | 显式锁 `typescript@5.9.3` |
| 12 个类型错误 | 上游 luna 库把回调签名改成 `T \| T[]`，代码仍按单节点写 | 新增 `src/renderer/main/lib/node.ts` 统一收窄，6 处调用点改用它 |
| `npm run resources` 在 Windows 必挂 | 脚本用 `unzip -o`，Windows 默认没有 unzip；自带 bsdtar 既不认 zip 格式也不支持 `--force-local` | 用 Node 内置 zlib 自写零依赖解压（`script/lib/unzip.mjs`），下载改用 `fetch` |
| 启动报 "register a second handler" | `share/main/lib/ipc.ts` 和 `src/main/window/main.ts` 重复注册 `setSettingsStore` | 删掉 main.ts 里的冗余注册 |

### YunMoAi（ArkTS 应用）

| 问题 | 原因 | 处理 |
|---|---|---|
| **POST/PUT/DELETE 的 body 全丢** | `if (method = http.RequestMethod.GET)` 单等号是赋值不是比较，且把 method 改成了 GET | 改为 `===` |
| 401 跳转白屏 | 跳的 `pages/Login/LoginPage` 这个页面根本不存在 | 改跳实际存在的 `pages/login/LoginTypesDialog` |
| 换机器连不上后端 | `BASE_URL` 硬编码 `192.168.2.49:8081` | 抽成 `EnvConfig`，支持运行时覆盖 |
| catch 里 toast 编译报错 | 把 Error 对象直接塞进 `message: string` 字段 | 抽 `toErrorMessage()` 转换，沿用项目里 AssetUtils 的 BusinessError 写法 |
| 后端挂了首页白屏 | `AiHomeStore.init()` 的请求没有 catch | 加 try/catch，失败时保留本地默认数据 |
| **编译报 GET_UDID 权限非法** | 新版 SDK 不再预定义 `ohos.permission.GET_UDID`，而代码根本没用到它（deviceId 是自己生成的随机 UUID + AAID 兜底） | 从 `module.json5` 删除该权限声明 |
| **编译报 api version 非法** | `compatibleSdkVersion` 写成 `4.1.0(11)`，与新 SDK 的 API 26 不匹配；且格式不能带括号 | 改为 `"26.0.1"` / `"26.0.1"` |
| 找不到 SDK 版本 | hvigor 靠目录下的 `sdk-pkg.json` 识别版本，目录名必须为 `<版本>-<标识>` | 建 `HarmonyOS-26.0.1-B1` 目录联接 |

---

## 四、ECHO 融合控制台（第三个项目，本轮升级）

ECHO 顶部标签栏现为「**宥枢融合**」，它已从"旁观面板"变成**链路上的第三端**：

| 能力 | 说明 |
|---|---|
| 三端链路图 | 显示 宥枢 / ECHO / 虚穹枢内核 三端在线状态与角色 |
| 上报心跳 | 每 5 秒向 `/api/fusion/ping` 报到，让内核与鸿蒙端知道桥接端在线 |
| 共同记忆 | 可写一句话，鸿蒙 App「记忆」页刷新即可读到；也能看到鸿蒙端写来的内容 |
| 联动事件流 | 实时显示谁在什么时候写了记忆、发了一轮对话 |
| 演示归零 | 一键清空事件与共同记忆，答辩前复位 |
| 接入说明 | 弹窗写清三端怎么接、端口映射怎么配、为什么不需要 API Key |

改动文件：`Xuqiongshu.tsx`（重写）、`Xuqiongshu.module.scss`（新增样式）、
`App.tsx`（注册面板）、`Tabs.tsx`（加标签）、`zh-CN.json`（改名为「宥枢融合」）。

启动方式：

```cmd
cd C:\Users\admin\Desktop\xuqiongshu-2.3.21\xuqiongshu-2.3.21
node start.js --no-open
```

或项目根目录一键（同时起内核、自检、编包；默认使用桌面版 2.3.21 内核，可用
`XQ_KERNEL=<路径>` 环境变量换其它内核）：

```bash
bash scripts/start-fusion.sh
```

> 注：内核基线已于 2026-12-01 从工作区 `xuqiongshu-main`（2.3.14）升级为
> 桌面版 **2.3.21**（功能更全），并把融合链路中枢 `fusion-link.js` 移植过去；
> 老目录保留作备份。

> 注意：虚穹枢是**电脑上的服务，不是鸿蒙 App**。
> 但融合链路中枢 `/api/fusion/*` 让它在运行时与鸿蒙端、ECHO 共享同一份状态，
> 三者不再隔离。完整说明见 [《融合联动说明》](./融合联动说明.md)。

---

## 五、自检脚本

```bash
node scripts/check-env.mjs              # 环境自检：Node / hdc / DevEco / ohpm / hvigor
node scripts/check-fusion.mjs           # 三端融合链路自检：真实 HTTP 请求，9 项断言
bash scripts/start-fusion.sh            # 一键：起内核 → 自检 → 编译签名 → 接线说明
```

`check-env.mjs` 逐项检查 Node、npm、echo 依赖、两个子模块、hdc、DevEco Studio、ohpm、hvigor、Java，
并给出每项缺失时的具体补救命令。
`check-fusion.mjs` 模拟三端真发请求（心跳 / 共同记忆 / 对话 / 读回），
退出码 0 表示**三个项目确实在同一条数据链上**。

---

## 六、融合改造验证结果（真实跑过）

| 检查 | 结果 |
|---|---|
| 虚穹枢接口实抓 | `POST /api/chat` → `400 {"error":"请先填写 API 设置"}`；`GET /api/graph` 真实字段已对齐 |
| **本轮：三端融合链路自检** | `node scripts/check-fusion.mjs` → **9/9 通过**（心跳、跨端共同记忆、联动对话、三端同时在线） |
| **本轮：一键编排完整版** | `bash scripts/start-fusion.sh` → `FULL_EXIT=0`，自检 9/9 + 编译 + 验签全过 |
| ECHO `npx tsc --noEmit` / `eslint` / `npm run build` | 0 错误、0 问题、构建成功；产物内确认含「融合链路」与 `/api/fusion/status` |
| `bash scripts/build-yunmoai.sh`（本轮改造后复编译） | `BUILD SUCCESSFUL`，ArkTS **0 ERROR** |
| `bash scripts/sign-yunmoai.sh` | `Sign Hap success` → **1.2 MB signed HAP** |
| `verify-app` | `verify-app success`（SHA-256 摘要校验通过） |
| `bash scripts/run-yunmoai.sh`（一键运行） | 真跑：模拟器 `127.0.0.1:5555` → `install bundle successfully` → `bm dump -a` 查到 `com.yoshu.mind` → `start ability successfully`；已修「安装失败仍打印成功」的 bug，无设备时仍给 A/B/C 三条路线 |
| **默认自动联动** | 默认 `runMode=auto`：打开即探测内核并上报心跳；内核失败自动降级本地，不白屏 |
| **融合可见** | App 第 2 个 Tab 是「记忆」（共同记忆 / 记一笔）；ECHO 控制台显示三端在线与共同记忆 |
| **零侵入内核** | 融合中枢为独立模块；`/api/graph`、`/api/config` 改造后仍返回 200 |
| **运行模式切换** | 设置页开关 + `MindStore` 动态取网关（修复旧网关缓存 bug）；切模式会重置链路客户端 |
| SDK / 预览器版本 | 均为 **26.0.1 / API 26**，与 App 同版本，无兼容问题 |
| App 与签名 Profile 包名 | 均为 `com.yoshu.mind` ✓ |
| 低耦合证据 | `pages/` + `store/` 中后端路径 **0 处** |
| 品牌清理 | 运行时代码 0 处 `YunMo` / `yunmonitor.com` |
| **设备端界面实测（Apple 风格重做后）** | 模拟器真截屏逐页确认：白底大标题、品牌圆形头像、单色大数字 `8 / 2 / 13`（真实脑区 / 生长连接 / 情绪维度）、「已经记住 N 件小事」概览卡、`已同步` 绿胶囊、共同记忆与最近动态列表完整可读；「她」页 7 行内在时间明细、「设置」页连接状态均正常；点「记一笔」后内核侧共同记忆增加。截屏见 `.workbuddy/screens/fixed_home.jpeg`、`fixed_mind.jpeg`、`fusion_scrolled.jpeg`、`state_top.jpeg` |
| `hdc list targets` | **`127.0.0.1:5555`**（本地模拟器已启动）；无设备时为 `[Empty]`，预览器路线不需要它 |

### 融合改造新增的文件

| 文件 | 作用 |
|---|---|
| `ets/core/model/MindModels.ets` | 统一数据模型（ChatMessage / ChatReply / MindSnapshot / EngineStatus） |
| `ets/core/model/FusionModels.ets` | **本轮新增**融合链路表现层模型（端 / 事件 / 共同记忆） |
| `ets/core/gateway/IMindGateway.ets` | 网关接口（表现层只依赖它） |
| `ets/core/gateway/XuqiongshuGateway.ets` | 唯一知道虚穹枢裸接口的地方，负责协议转换、自带降级 |
| `ets/core/gateway/GatewayFactory.ets` | 按运行模式决定数据源（自动联动 / 独立演示），低耦合开关 |
| `ets/core/gateway/DemoGateway.ets` | 独立演示数据源：App 自带内容，模拟记忆生长，内核失败时兜底 |
| `ets/core/fusion/FusionClient.ets` | **本轮新增**融合链路客户端：心跳 / 共同记忆 / 状态，连不上静默降级 |
| `ets/common/net/RawHttpClient.ets` | 裸 JSON HTTP，不做包装假设 |
| `ets/store/MindStore.ets` | 对话 / 快照 / 链路状态；每次向工厂取当前网关 |
| `ets/pages/fusion/index.ets` | **本轮改造**共同记忆页：记住条数、记一笔、共同记忆与最近动态 |
| `ets/pages/mind/index.ets` | 神经图谱功能 |
| `ets/pages/state/index.ets` | 「她」的状态功能 |
| `ets/pages/settings/index.ets` | 运行模式开关、记忆同步状态、连接配置与引导 |
| `xuqiongshu-main/.../src/fusion-link.js` | **本轮新增**融合链路中枢（三端共享状态，零侵入） |
| `scripts/check-fusion.mjs` | **本轮新增**三端链路自检（9 项真实 HTTP 断言） |
| `scripts/start-fusion.sh` | **本轮新增**一键编排：起内核 → 自检 → 编包 → 接线说明 |
| `scripts/gen_icons.py` | 零依赖生成全套应用图标（神经元节点 + 连线 + 时钟环） |
| `scripts/run-yunmoai.sh` | 一键：编译 → 签名 → 安装 → 启动，无设备时给指引 |

---

## 七、界面设计重做（Apple 风格，2026-11-29）

用户反馈「深紫仪表盘风太拥挤、不像成品」，本轮按「白底 + 大标题 + 大留白 + 单一强调色」
重做了全部 6 个功能页、主框架与启动页。

### 设计系统
新建 `ets/common/theme/AppTheme.ets`，所有页面只引用同一套令牌，不各写各的颜色字号：
背景白 / 文字近黑 / 强调色品牌蓝紫 / 三级字号（Hero 大标题、章节标题、说明小字）/
统一页面内边距、卡片圆角、极细分割线、胶囊按钮。`EntryAbility.ets` 状态栏改白底黑字，
`color.json` 启动窗口背景改白，避免启动瞬间闪黑。

### 关键取舍
| 放弃 | 改为 |
|---|---|
| 深紫底 + 彩色小卡片 + 密集边框 | 白底、浅灰块、极细分割线 |
| 三色小数字、原始计数堆叠 | 单色大数字、只留一条「已同步」状态 |
| 字符箭头 `←→` 画链路 | 三个柔光圆点 + 细线连接 |
| `#1 #2` 序号、`自检-1795931073242` 机器数字 | 人话文案 + HH:mm 时间 |
| 两个并排实心按钮 | 一个胶囊主按钮 + 文字次操作 |

### 链路状态修正
中枢原有 4 个端，其中「虚穹枢网页」从未上报心跳，永远离线，导致怎么跑都只有 `2/4`。
现收敛为**真实的 3 端**（宥枢 / ECHO / 虚穹枢内核），自检会点亮三端并自动归零演示数据，
界面只显示「已同步」，不暴露端数。

### 两个真 bug（都有真机截图为证）
1. **空库兜底**：全新安装的虚穹枢 `/api/graph` 全返回 0，首页会出现 `0 / 0 / 0`。
   `MindStore.withFallback()` 在内核确实全空时借用 App 本地演示数值补齐概览，
   真实数据一旦存在就原样显示，不做伪装；「她」页仍展示内核自己的时钟。
2. **ArkUI `@Builder` 按值传参**：把 `${this.store.snapshot.xxx}` 当参数传给
   `metric(value, label)` 这类 @Builder 时，异步数据到位后内部节点不会重算，
   界面永远停在初次渲染的 0。改为**只传常量序号、状态读取放在 @Builder 内部**后，
   首页 / 神经 / 她 / 设置四页数据全部正常刷新。这一条对 ArkUI 开发有通用参考价值。

### 真机验证
编译 → 离线签名 → 装进模拟器 → 冷启动 → 逐页截屏亲眼确认（不是只看日志）：
首页与神经页真实读数一致、共同记忆写入后内核侧 `memory` 增加。
截屏在 `.workbuddy/screens/`。

### 神经图谱页：从「示意图」改成「内核真实图谱」
早期版本中心是纯色圆 + 「记忆核」文字、外围是写死的
`ForEach([0,60,120,180,240,300])` 六个灰点，`18/27/3` 也是内核空库时
借 `DemoGateway` 补的演示数值 —— **整页从图到数字都是模拟的**，
用户当场指出「一看就是模拟的」。现已彻底重做（2026-11-29）：

| 元素 | 现在来自哪里 |
|---|---|
| 8 个带中文名的节点 | `/api/graph` 的 `regions`（海马 / 颞叶 / 腹侧视觉区 / 杏仁核 / 纹状体 / 前额叶 / 扣带回 / 内侧前额叶） |
| 节点颜色 | `regions[].innate`：先天紫、其余青 |
| 2 条连线 | `regions[].from`：海马 → 杏仁核、海马 → 纹状体 |
| `8 / 2 / 13` | 真实脑区数 / 真实生长连接数 / `psyche.emotions` 维度数 |
| 脑区清单 | 每行 `name` + `role` + 「由 X 生长」/「先天」 |
| 情绪标签 | 13 个真实情绪及 `value`（如 无聊 0.08） |
| 如实标注 | `神经元 0 · 隧道 0（内核尚未学习，如实显示，未用演示数值补齐）` |

配套改动：`MindModels.ets` 新增 `MindRegion` / `MindEmotion` 与真实字段；
`XuqiongshuGateway.snapshot()` 解析 `regions` 与 `psyche.emotions`，
**删除「空库补 18/27/3」的兜底**；`MindStore.withFallback()` 改为只在
完全连不上内核时降级，并以 `realGraph` 标记，页面右上角显示「来自内核 / 本地演示」。
首页三个指标同步改为 `真实脑区 / 生长连接 / 情绪维度`，不再与神经页口径打架。

这是**手机 App 内的 ArkUI 原生页面**，编译进 HAP、装进模拟器，不是电脑网页。
`display-live`（答辩大屏）和 `yishu-atlas`（毕设资料图谱）是电脑浏览器里的
配套工具，不在手机 App 里，主体始终是鸿蒙应用。
真机截图：`.workbuddy/screens/yishu_mind_real_clean.png`（图谱）、
`yishu_mind_real_list.png`（清单）、`yishu_mind_real_emos.png`（情绪）、
`yishu_home_real.png`（首页同步）。

---

## 八、智能体 —— 类 Claude Code / Codex 的鸿蒙原生 harness（2026-11-29 新增）

> 方向（用户 2026-11-29 明确）：不是做「词库」，而是做 **Claude Code / Codex / DeepSeek Harness
> 那一类的东西** —— 一个会自己规划、自己动手的智能体运行框架，而且长在鸿蒙 App 里、
> 用 ArkTS 原生实现（参考 ChatGPT / Claude / 通义千问的记忆管理形态整理界面）。
> 电脑上的虚穹枢内核一行未动（零侵入），本功能是 App 自己的能力，断网也能演示。

### 这是什么

**导航结构（2026-11-29 重构）**：底部从 7 个 Tab 收敛为 **4 个一级 Tab（首页 / 对话 / 记忆 / 设置）**，
参考微信 / iOS 的「聚合首页 + 二级页」结构 —— 神经图谱、状态、智能体 全部改为
**全屏二级页**（`pages/{mind,state,agent}/Page.ets`），从首页入口大卡进入，左上角 ‹ 返回。
原因：7 个 Tab 每个只剩约 54dp 太挤；智能体是「工作台」形态（目标 + 待办 + 轨迹 + 审批 +
输入一整屏），塞在底部标签里不符合 Claude Code / Codex 的使用方式。

给它一句话或一个目标，它自己拆步骤、调工具、给结果 —— 标准 harness 循环：

```
用户一句话 → 模型（OpenAI 兼容端点）→ 要工具还是要回复？
   ├─ 工具：读/写工作区文件、列目录、管理待办、抓网页、看技能、问用户
   │        （写文件/抓网页/问用户 = 危险操作，界面上一键「允许/拒绝」后才执行）
   └─ 回复：给出最终结果（最多 12 步）
```

### 界面与数据（全部原生 ArkTS）

| 模块 | 文件 | 职责 |
|---|---|---|
| 数据模型 | `core/model/AgentModels.ets` | AgentMessage / AgentToolCall / AgentToolDef / AgentRunState / AgentMetric / AgentRunSummary |
| 状态层 | `store/AgentStore.ets` | 目标/待办/模型配置持久化（preferences）+ 沙箱工作区文件工具（fileIo）+ 审批队列 + JSONL 会话日志（重启恢复）+ **本地业务词库（lexicon.json，631 条、含同义词/口语/机制/开发术语/典型指令/生活对话/礼貌夸奖/连接词网络语/语气词，可加可删、最近词条显示释义、超量自动升级）** + **真实运行指标落盘（agent-metrics.jsonl）+ 历史统计 + 速率分布图** |
| 工具注册表 | `core/agent/ToolRegistry.ets` | 12 个工具（含 **lexicon 查本地业务词库**），JSON Schema 暴露给模型；危险三级：自动/确认/询问 |
| 运行回路 | `core/agent/AgentLoop.ets` | 模型函数调用循环（chat/completions + tools）、审批门控、步数上限、**系统提示词（身份/功能/边界/词库引用）**、**每步 usage/耗时真实采集**、**指标上报融合链路** |
| 控制台 | `pages/agent/index.ets` | 目标卡 / 待办卡 / 会话与工具轨迹 / 允许·拒绝按钮 / 模型配置对话框 / **运行指标行 + 每步 token 柱状小图** / **词库弹层（查看条数、加词、点词删除）** / **运行面板（真实指标）** |
| 入口 | `pages/Index.ets` + `pages/{mind,state,agent}/Page.ets` | 底部 4 Tab（首页/对话/记忆/设置）；首页聚合卡进全屏二级页（神经图谱 / 状态 / 智能体） |

### 沙箱与安全（对应 DSH 的 sandbox + approval 概念）

- 工作区 = App 数据目录下的 `workspace/`，工具只允许相对路径、禁止 `..` 逃逸；
- `workspace_write` / `web_fetch` / `ask_user` 三个工具先挂起，用户在界面点「允许/拒绝」；
- 会话日志落盘 `agent-session.jsonl`（追加式，重启后恢复最近 60 条）。

### 模型配置（对话前先做一次）

右上角「配置」：Base URL（默认 `https://api.deepseek.com`，任意 OpenAI 兼容端点都行，如
通义 `https://dashscope.aliyuncs.com/compatible-mode/v1`、Kimi、Ollama）、API Key、模型名
（默认 `deepseek-chat`）。Key 只存本机 preferences，只发给你填的端点。

### 真跑验证（2026-11-29，全部走模拟器眼见为实）

- `bash scripts/build-yunmoai.sh` → `BUILD SUCCESSFUL`，ArkTS **0 ERROR**（仅既有无害 WARN）；
- `bash scripts/sign-yunmoai.sh` → `Sign Hap success` + `verify-app success` → **1.4 MB signed HAP**；
- `bash scripts/run-yunmoai.sh` → 装进模拟器 `127.0.0.1:5555` → `start ability successfully`；
- `hdc uitest dumpLayout` UI 树实读：底部 **4 个 Tab**（首页/对话/记忆/设置）；首页聚合卡
  （三指标 / 此刻的她 / 神经图谱◉ / 智能体⚙ 入口）完整渲染；点「神经图谱」→ 全屏图谱页；
  点「智能体」→ 全屏工作台（目标卡/待办卡/任务区/输入区）；各页左上 ‹ 返回正常；
  点「配置」→ 弹层含 Base URL / API Key / 模型名 / 保存 / 取消。
  截屏：`.workbuddy/screens/nav_home_final.jpeg`、`nav_mind_final.jpeg`、`nav_agent_final.jpeg`。
- **完整工具回路端到端真跑（用 `scripts/mock-llm.mjs` 当临时模型端点，走的是和真实模型
  一模一样的 HTTP/函数调用协议）**：喂「list workspace files and read README」→
  mock round=0 要 `workspace_list`（真实列出 `tasks.md / README.md`）→ round=1 要
  `workspace_read README.md`（已执行）→ round=2 要 `workspace_write notes/summary.md`
  → 界面弹出「等待你确认 + 允许/拒绝」，点「允许」后结果回填 → round=3 mock 给出
  最终回复并在界面显示「完成。我做了三件事：1) 列出了工作区文件；2) 读了 README.md；
  3) 在 notes 里写了 summary.md」。整个循环（请求→工具→审批→回填→收尾）验证通过。
  截屏：`.workbuddy/screens/agent_loop_done.jpeg`。
- **只差真实模型质量这一步**：在「配置」里填你自己的大模型 API Key（DeepSeek / 通义 /
  OpenAI 兼容都行），回路即可直接连真实模型；不填 Key 时页面诚实提示「未配置模型」，不白屏。
  想在没 Key 时演示回路：`node scripts/mock-llm.mjs` + `hdc rport tcp:7799 tcp:7799`，
  Base URL 填 `http://127.0.0.1:7799`、Key 随便填、模型 `mock-agent`。
- **真实模型接入验证（2026-11-30）**：把 App「配置」连到用户的 OpenAI 兼容真实端点
  （`https://tokenrhythm.studio/v1`，模型 `deepseek-flash`），在模拟器里真跑
  「读 README 总结成三点」→ 智能体先调 `workspace_list` / `workspace_read README.md`
  （工具均「已执行」）→ deepseek-flash 基于真实文件内容生成三点总结，并主动补充
  「根目录还有 tasks.md 和 notes/」—— 模型函数调用、工具执行、结果回填、最终回复
  的完整回路用真实模型验证通过。截屏：`.workbuddy/screens/agent_real_model.jpeg`。
  ⚠️ API Key 只存在设备本机 preferences 里，未写入任何代码 / 文档 / 仓库。
