---
标题: 流程 · apply_brand_icon.py
发布时间: 2026-11-29 13:39
类型: 图文
tags: [品牌, 脚本, 宥枢, 鸿蒙, 融合, 虚穹枢, 图标, 打包]
---
> 来源：`scripts/apply_brand_icon.py`（真实脚本，以下为脚本中的真实命令行）

这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：

    python scripts/apply_brand_icon.py
    python scripts/apply_brand_icon.py --source "C:/path/to/new.jpg"
    print("首次导入原图 -> " + os.path.relpath(DEFAULT_SOURCE, ROOT))
    print("品牌原图：%s" % os.path.relpath(source, ROOT))
    print("分层背景衬色：#%02X%02X%02X" % bg)
    print("-" * 62)
    print("  %-52s %4dx%-4d %s" %
    print("虚穹枢网页内联字标 -> 品牌图：替换 %d 处（幂等）" % n)
    print("完成：11 个图标文件 + 网页字标已统一为同一张品牌图。")
    print("失败：" + str(exc), file=sys.stderr)

相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。
