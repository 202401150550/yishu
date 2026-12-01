---
标题: 模块 · pages/home/index
发布时间: 2026-11-29 17:00
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/pages/home/index.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    @Component
    export struct HomeComponent {
    @State store: MindStore = new MindStore()
    aboutToAppear() {
    @Builder
    metric(which: number) {
    Column() {
    featureRow(title: string, desc: string) {
    Row() {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
