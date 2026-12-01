# 宥枢 —— 基于 HarmonyOS 的智能伙伴应用

> 会自己长记忆的 AI 伙伴：鸿蒙（HarmonyOS / ArkTS / ArkUI）App 为主体，
> 虚穹枢仿生记忆神经网络内核为支撑，融合链路把三端连成一条真实数据链。

## 仓库结构

```
├── privacy.json                          # 隐私配置
├── hongmo/                               # 工作台
│   ├── openharmony-App-YunmoAi-master/   # ★ 主体：鸿蒙应用（bak 内层同名目录为工程根）
│   ├── xuqiongshu-main/                  # 支撑：虚穹枢神经网络内核（Node 服务）
│   ├── yishu-atlas/                      # 配套：毕设资料图谱（浏览器端）
│   ├── display-live/                     # 配套：答辩大屏（实时指标 LIVE）
│   ├── assets/                           # 品牌资源
│   ├── scripts/                          # 构建/签名/自检/部署脚本
│   └── *.md                              # 架构、融合、部署、审计等文档
```

## 快速开始

- **鸿蒙 App**：用 DevEco Studio 打开 `hongmo/openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master`，Sync 后 Run（详见《鸿蒙运行与打包分发指南.md》）
- **内核 + 自检**：`node scripts/check-env.mjs` / `node scripts/check-fusion.mjs`
- **一键**：`bash scripts/start-fusion.sh`（起内核 → 自检 → 编译签名 → 接线说明）

> ⚠️ 签名材料（`scripts/signing/`，含私钥）、模拟器镜像、构建产物、依赖缓存均已排除，不入本仓库。
> ⚠️ 公开仓库安全：默认访问令牌已置空，联调时请在 App「设置」页填写服务器 `kernel.env` 中配置的 `FUSION_TOKEN`。

## 文档导航

详见 [`hongmo/README.md`](hongmo/README.md) 及同目录 `*.md` 文档。