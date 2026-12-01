---
标题: 模块 · core/model/MindModels
发布时间: 2026-11-29 11:34
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/core/model/MindModels.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    export class ChatMessage {
    constructor(id: string, role: MessageRole, content: string, isError: boolean = false) {
    export class ChatReply {
    constructor(text: string, parts: string[], noReply: boolean = false, quote: string = '') {
    export class MindSnapshot {
    export class EngineStatus {
    export class MindError {
    constructor(kind: MindErrorKind, message: string, hint: string) {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
