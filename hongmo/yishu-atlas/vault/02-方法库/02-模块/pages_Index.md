---
标题: 模块 · pages/Index
发布时间: 2026-11-29 16:51
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/pages/Index.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    @Entry
    @Component
    struct Index {
    @State currentIndex: number = 0
    @Builder
    TabBuilder(title: string, targetIndex: number) {
    Column() {
    build() {
    Tabs({ barPosition: BarPosition.End, controller: this.tabsController }) {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
