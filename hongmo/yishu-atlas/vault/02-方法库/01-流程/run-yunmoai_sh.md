---
标题: 流程 · run-yunmoai.sh
发布时间: 2026-11-29 15:23
类型: 图文
tags: [脚本, 签名, 编译, 宥枢, 鸿蒙, 日志, ArkTS, HAP]
---
> 来源：`scripts/run-yunmoai.sh`（真实脚本，以下为脚本中的真实命令行）

这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：

    echo "=========================================="
    echo " 宥枢 · 鸿蒙应用 运行/演示 一键脚本"
    echo ""
    echo "[1/4] 编译 ArkTS 应用（hvigor assembleHap）"
    bash "$ROOT/scripts/build-yunmoai.sh" > /tmp/run_build.log 2>&1
    echo "  ✗ 编译失败，日志尾部："
    echo "  ✓ 编译通过，产出未签名 HAP"
    echo "[2/4] 离线签名（不联网、不用华为账号）"
    bash "$ROOT/scripts/sign-yunmoai.sh" > /tmp/run_sign.log 2>&1
    echo "  ✗ 签名失败，日志尾部："

相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。
