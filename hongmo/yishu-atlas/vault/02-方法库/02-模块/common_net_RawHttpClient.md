---
标题: 模块 · common/net/RawHttpClient
发布时间: 2026-11-29 11:35
类型: 图文
tags: [ArkTS, 融合, 联动, 界面]
---
> 来源：`entry/src/main/ets/common/net/RawHttpClient.ets`（真实 ArkTS 源码）

模块文件里真实存在的声明：

    interface IEmptyBody {}
    interface IErrorBody {
    export class RawHttpClient {
    constructor(baseUrl: string) {
    if (code >= 200 && code < 300) {
    if (error instanceof Error) {

整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。
