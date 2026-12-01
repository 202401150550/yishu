---
标题: 模块 · pages/fusion/index
发布时间: 2026-11-29 16:48
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/pages/fusion/index.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    if (at <= 0) {
    @Component
    export struct FusionComponent {
    @State store: MindStore = new MindStore()
    @State saving: boolean = false
    @State lastAction: string = ''
    aboutToAppear() {
    @Builder
    statusPill() {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
