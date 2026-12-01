---
标题: 流程 · apply_memory_ui.py
发布时间: 2026-11-29 16:50
类型: 图文
tags: [脚本, 宥枢, 鸿蒙, 融合, 打包, 分发, 联动]
---
> 来源：`scripts/apply_memory_ui.py`（真实脚本，以下为脚本中的真实命令行）

这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：

    print("SKIP %s #%d (already applied)" % (rel, i))
    print("OK   %s #%d" % (rel, i))
    print("DONE")

相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。
