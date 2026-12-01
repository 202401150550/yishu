---
标题: 流程 · check-env.mjs
发布时间: 2026-11-29 10:05
类型: 图文
tags: [脚本, 宥枢, 鸿蒙, 融合, 自检, 打包, 分发, 联动]
---
> 来源：`scripts/check-env.mjs`（真实脚本，以下为脚本中的真实命令行）

这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：

    console.log('\n环境自检结果')
    console.log('='.repeat(58))
    console.log(`系统：${os.platform()} ${os.arch()}   Node：v${nodeVersion}`)
    console.log(`\n${icon[level]}`)
    console.log(`  ${mark} ${r.name.padEnd(24)} ${r.detail}`)
    console.log(`      → ${r.fix}`)
    console.log('\n' + '='.repeat(58))
    console.log('结论：必需项全部就绪，可以开始构建/运行。')
    console.log(`结论：还缺 ${missing.length} 个必需项 —— ${missing.map((m) => m.name).join('、')}`)
    console.log('='.repeat(58) + '\n')

相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。
