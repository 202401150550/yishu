---
标题: 模块 · entryability/EntryAbility
发布时间: 2026-11-29 14:47
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/entryability/EntryAbility.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    onDestroy(): void {
    onWindowStageCreate(windowStage: window.WindowStage): void {
    if (err.code) {
    onWindowStageDestroy(): void {
    onForeground(): void {
    onBackground(): void {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
