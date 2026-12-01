---
标题: 模块 · store/MindStore
发布时间: 2026-11-29 15:40
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/store/MindStore.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    export class MindStore {
    if (snap.neuronCount !== 0 || snap.linkCount !== 0 || snap.forgotten !== 0) {
    if (snap.doing.length > 0) {
    async refresh(): Promise<void> {
    async verifyLink(): Promise<void> {
    async send(text: string): Promise<void> {
    if (content.length === 0 || this.sending) {
    if (error instanceof Error) {
    clear(): void {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
