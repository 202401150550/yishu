---
标题: 模块 · core/model/FusionModels
发布时间: 2026-11-29 16:51
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/core/model/FusionModels.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    export class FusionPeer {
    constructor(key: string = '', label: string = '') {
    export class FusionEvent {
    export class FusionMemoryItem {
    export class FusionLinkStatus {
    harmonyOnline(): boolean {
    for (const p of this.peerList) {
    if (p.key === 'harmony') {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
