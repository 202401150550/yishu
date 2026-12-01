---
标题: 流程 · gen-sign-profile.mjs
发布时间: 2026-11-29 11:03
类型: 图文
tags: [脚本, 宥枢, 鸿蒙, 融合, 打包, 分发, 联动, bug]
---
> 来源：`scripts/gen-sign-profile.mjs`（真实脚本，以下为脚本中的真实命令行）

这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：

    console.log(`已生成 Profile: ${outPath}`)
    console.log(`  包名     : ${bundleName}`)
    console.log(`  类型     : ${tpl.type}`)
    console.log(`  有效期至 : ${new Date(tpl.validity['not-after'] * 1000).toLocaleString()}`)
    console.log(`  证书     : 已替换为本次生成的应用证书（真实换行 PEM）`)
    console.log(`  调试设备 : ${tpl['debug-info']['device-ids'].length} 台（可传 UDID 覆盖）`)

相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。
