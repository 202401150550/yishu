---
标题: 流程 · check-fusion.mjs
发布时间: 2026-11-29 14:51
类型: 图文
tags: [脚本, 内核, 宥枢, 融合, 联动, 鸿蒙, 共同记忆, 记忆]
---
> 来源：`scripts/check-fusion.mjs`（真实脚本，以下为脚本中的真实命令行）

这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：

    console.log(`  ${ok ? '✓' : '✗'} ${name}${detail ? ' — ' + detail : ''}`);
    console.log('==========================================');
    console.log(' 宥枢 · 三端融合链路自检');
    console.log(` 目标内核：${BASE}`);
    console.log('==========================================\n');
    console.log('\n✗ 内核没起来，后面的检查无法进行。');
    console.log('  启动方式：cd xuqiongshu-main/xuqiongshu-main && node start.js --no-open');
    console.log('  或一键：  bash scripts/start-fusion.sh\n');
    console.log('\n✗ /api/fusion/status 不可用。请确认用的是改过的 start.js 并已重启内核。\n');
    console.log(`\n  统计：心跳 ${s?.stats?.pings} · 共同记忆 ${s?.stats?.notes} · 联动对话 ${s?.stats?.chats}`);

相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。
