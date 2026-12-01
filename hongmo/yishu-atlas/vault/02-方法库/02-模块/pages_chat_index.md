---
标题: 模块 · pages/chat/index
发布时间: 2026-11-29 14:56
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/pages/chat/index.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    @Component
    export struct ChatComponent {
    @State store: MindStore = new MindStore()
    aboutToAppear() {
    @Builder
    messageItem(msg: ChatMessage) {
    Row() {
    if (msg.role === 'user') {
    if (msg.role === 'assistant') {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
