---
标题: 模块 · pages/settings/index
发布时间: 2026-11-29 16:51
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/pages/settings/index.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    @Component
    export struct SettingsComponent {
    @State store: MindStore = new MindStore()
    @State address: string = ''
    @State saved: boolean = false
    @State demoMode: boolean = false
    aboutToAppear() {
    if (value.length === 0) {
    @Builder

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
