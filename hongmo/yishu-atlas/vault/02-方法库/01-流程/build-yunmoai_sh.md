---
标题: 流程 · build-yunmoai.sh
发布时间: 2026-11-29 11:36
类型: 图文
tags: [脚本, 编译, 宥枢, 鸿蒙, HAP, 融合, DevEco, 日志]
---
> 来源：`scripts/build-yunmoai.sh`（真实脚本，以下为脚本中的真实命令行）

这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：

    echo "找不到 DevEco Studio: $DEVECO" >&2
    echo "请设置 DEVECO_HOME 环境变量指向实际安装路径" >&2
    cd "$PROJECT_DIR"
    echo "==> 安装依赖 (ohpm install)"
    echo "==> 编译 (hvigor assembleHap)"
    echo ""
    echo "==> 构建成功"
    echo "产物: $HAP"
    echo "==> 未找到产物，请检查上面的编译日志" >&2

相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。
