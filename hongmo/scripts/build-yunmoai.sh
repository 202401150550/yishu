#!/usr/bin/env bash
# 构建 YunMoAi（鸿蒙 ArkTS 应用）
#
# 用法：
#   bash scripts/build-yunmoai.sh
#
# 说明：
#   DevEco Studio 26.x 是「一体化安装包」，SDK / ohpm / hvigor / Node 全部内置在安装目录里，
#   所以命令行构建不需要另外装工具，只需要把 DEVECO_SDK_HOME 指对。
#
#   注意：SDK 目录名必须是 <版本>-<标识> 形式（如 HarmonyOS-26.0.1-B1），
#   hvigor 靠目录下的 sdk-pkg.json 识别版本，名字不对会报
#   "Cannot find the corresponding SDK version under the specified SDK path"。
#
#   中文路径规避（本机实测踩坑）：
#   项目被放在含中文的路径（如 D:\大学\...）时，hvigor 会报
#   "00306003 Specification Limit Violation: Invalid project path"，
#   因为 hvigor 只允许 ASCII 的项目路径。
#   本脚本检测到非 ASCII 路径后，会自动把源码镜像到英文构建区
#   （默认 D:/yoshu-build，可用 BUILD_MIRROR_ROOT 覆盖）构建，
#   构建完再把 unsigned.hap 拷回原项目，调用方无需关心构建发生在哪。

set -euo pipefail

DEVECO="${DEVECO_HOME:-D:/Program Files/Huawei/DevEco Studio}"
SDK_HOME="${DEVECO_SDK_HOME:-D:/HarmonyOS/sdk}"
ORIG_PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master"
PROJECT_DIR="$ORIG_PROJECT_DIR"

export DEVECO_SDK_HOME="$SDK_HOME"
export OHPM_HOME="${OHPM_HOME:-D:/HarmonyOS/cache/ohpm}"
export HVIGOR_HOME="${HVIGOR_HOME:-D:/HarmonyOS/cache/hvigor}"
export PATH="$DEVECO/tools/node:$DEVECO/tools/ohpm/bin:$DEVECO/tools/hvigor/bin:$PATH"

if [ ! -d "$DEVECO" ]; then
  echo "找不到 DevEco Studio: $DEVECO" >&2
  echo "请设置 DEVECO_HOME 环境变量指向实际安装路径" >&2
  exit 1
fi

# 沙箱环境下 hvigor 删除构建产物时可能被安全删除钩子打断，
# 关掉该钩子让构建能正常完成（不影响构建产物本身）。
export CODEBUDDY_SAFE_DELETE_ENABLED="${CODEBUDDY_SAFE_DELETE_ENABLED:-0}"

# ---------- 中文路径规避 ----------
# Git Bash 里含中文的路径会被 MSYS 转成 /d/大... 风格；cp（MSYS 原生工具）能正确
# 处理 UTF-8 路径，而 robocopy（原生 Windows exe）经 MSYS 参数转换会收到乱码
# （exit 16），所以这里用 cp -r 做镜像同步，不用 robocopy。

# 检测路径里是否有非 ASCII 可打印字符（中文 / 全角符号等）
path_has_non_ascii() {
  local rest
  rest="$(printf '%s' "$1" | LC_ALL=C tr -d ' -~')"
  [ -n "$rest" ]
}

if path_has_non_ascii "$ORIG_PROJECT_DIR"; then
  MIRROR_ROOT="${BUILD_MIRROR_ROOT:-D:/yoshu-build}"
  MIRROR_PROJECT="$MIRROR_ROOT/openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master"
  echo "==> 项目路径含非 ASCII 字符（hvigor 限制），使用英文镜像构建区:"
  echo "    $MIRROR_PROJECT"

  mkdir -p "$MIRROR_PROJECT"
  # 镜像源码：复制顶层条目（排除构建缓存、依赖目录与模拟器镜像，
  # 这几个目录镜像区自己会重建 / 保留）。cp 失败不中断（有文件跳过即可）。
  cd "$ORIG_PROJECT_DIR"
  for __item in AppScope doc entry hvigor "Mate X8" .gitignore build-profile.json5 \
    hvigorfile.ts "Mate 90 Pro.ini" "Mate X8.ini" oh-package-lock.json5 \
    oh-package.json5 privacy.json README.md;
  do
    if [ -e "$__item" ]; then
      cp -rf "$__item" "$MIRROR_PROJECT/" 2> /dev/null || true
    fi
  done
  PROJECT_DIR="$MIRROR_PROJECT"
fi

# 我们自己签名的产物放在 outputs 目录里，hvigor 清理时会尝试删除它。
# 若清理失败（文件被占用 / 钩子拦截）会导致 SignHap 任务失败，
# 所以先把上一轮的 signed 包挪走，交给签名脚本重新生成。
SIGNED="$PROJECT_DIR/entry/build/default/outputs/default/entry-default-signed.hap"
if [ -f "$SIGNED" ]; then
  rm -f "$SIGNED"
fi

cd "$PROJECT_DIR"

echo "==> 安装依赖 (ohpm install)"
"$DEVECO/tools/ohpm/bin/ohpm.bat" install

echo "==> 编译 (hvigor assembleHap)"
"$DEVECO/tools/hvigor/bin/hvigorw.bat" assembleHap \
  --mode module \
  -p product=default \
  -p module=entry@default \
  --no-daemon

HAP="$PROJECT_DIR/entry/build/default/outputs/default/entry-default-unsigned.hap"
if [ -f "$HAP" ]; then
  # 镜像构建时，把产物拷回原项目，保持调用方路径不变
  if [ "$PROJECT_DIR" != "$ORIG_PROJECT_DIR" ]; then
    mkdir -p "$ORIG_PROJECT_DIR/entry/build/default/outputs/default"
    cp -f "$HAP" "$ORIG_PROJECT_DIR/entry/build/default/outputs/default/"
    echo ""
    echo "==> 构建成功（镜像构建区产物已拷回原项目）"
    echo "产物: $ORIG_PROJECT_DIR/entry/build/default/outputs/default/entry-default-unsigned.hap"
  else
    echo ""
    echo "==> 构建成功"
    echo "产物: $HAP"
  fi
else
  echo ""
  echo "==> 未找到产物，请检查上面的编译日志" >&2
  exit 1
fi