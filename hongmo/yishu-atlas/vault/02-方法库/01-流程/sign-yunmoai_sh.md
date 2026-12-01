---
标题: 流程 · sign-yunmoai.sh
发布时间: 2026-11-29 11:25
类型: 图文
tags: [脚本, HAP, 签名, 宥枢, 鸿蒙, 融合, DevEco, 打包]
---
> 来源：`scripts/sign-yunmoai.sh`（真实脚本，以下为脚本中的真实命令行）

这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：

    echo "找不到签名工具: $JAR" >&2
    echo "请设置 DEVECO_HOME 指向 DevEco Studio 安装目录" >&2
    echo "找不到未签名 HAP，请先构建：bash scripts/build-yunmoai.sh" >&2
    echo "==> 复制 SDK 密钥库"
    echo "==> 导出 CA 证书"
    echo "==> 生成应用密钥对与证书链"
    echo "==> 生成 Provision Profile"
    node "$ROOT/scripts/gen-sign-profile.mjs" \
    echo "==> 签 Profile"
    echo "==> 签 HAP"

相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。
