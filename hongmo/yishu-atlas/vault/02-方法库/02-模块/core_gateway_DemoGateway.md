---
标题: 模块 · core/gateway/DemoGateway
发布时间: 2026-11-29 12:13
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/core/gateway/DemoGateway.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    export class DemoGateway implements IMindGateway {
    async chat(message: string): Promise<ChatReply> {
    async snapshot(): Promise<MindSnapshot> {
    async status(): Promise<EngineStatus> {
    async fallbackStatus(reason: string): Promise<EngineStatus> {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
