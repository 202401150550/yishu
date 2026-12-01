---
标题: 模块 · core/gateway/IMindGateway
发布时间: 2026-11-29 11:26
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/core/gateway/IMindGateway.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    export interface IMindGateway {
    chat(message: string): Promise<ChatReply>
    snapshot(): Promise<MindSnapshot>
    status(): Promise<EngineStatus>

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
