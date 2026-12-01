#!/usr/bin/env bash
# 宥枢（鸿蒙 App）—— 一键「编译 → 签名 → 安装 → 启动」
#
# 用法（在 Git Bash 里，工作目录为项目根目录 C:/Users/admin/Desktop/hongmo）：
#   bash scripts/run-yunmoai.sh            # 全自动：能连上设备就装并启动，连不上就给指引
#   bash scripts/run-yunmoai.sh --no-run   # 只编译+签名，不做设备安装（预览器演示用这个）
#
# 说明：
#   本作品主体是鸿蒙 App，默认「自动联动」——打开就探测电脑上的虚穹枢内核，
#   通了用真实数据并接入三端融合链路，不通自动降级本地数据，四个页面照常可演示。
#   三端一键编排见 scripts/start-fusion.sh；只打开/运行本 App 用本脚本。
#
#   这个脚本只负责「打开/运行」这一环：把已经签好名的 HAP 装进设备并拉起应用。
#   没有设备时不会假装成功，会明确告诉你三条可走的路（预览器 / 模拟器 / 真机）；
#   有设备时也不会假装成功：安装、包存在、启动三步都真检查输出，失败就退出非零。

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVECO="${DEVECO_HOME:-D:/Program Files/Huawei/DevEco Studio}"
HDC="$DEVECO/sdk/default/openharmony/toolchains/hdc.exe"
PROJ="$ROOT/openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master"
SIGNED="$PROJ/entry/build/default/outputs/default/entry-default-signed.hap"
BUNDLE="com.yoshu.mind"
ABILITY="EntryAbility"
NO_RUN=0
for arg in "$@"; do
  if [ "$arg" = "--no-run" ]; then NO_RUN=1; fi
done

echo "=========================================="
echo " 宥枢 · 鸿蒙应用 运行/演示 一键脚本"
echo "=========================================="
echo ""

# ---- 1. 编译 ----
echo "[1/4] 编译 ArkTS 应用（hvigor assembleHap）"
bash "$ROOT/scripts/build-yunmoai.sh" > /tmp/run_build.log 2>&1
if [ $? -ne 0 ]; then
  echo "  ✗ 编译失败，日志尾部："
  tail -25 /tmp/run_build.log
  exit 1
fi
grep -E "BUILD SUCCESSFUL" /tmp/run_build.log | tail -1 | sed 's/^/  /'
echo "  ✓ 编译通过，产出未签名 HAP"

# ---- 2. 签名 ----
echo "[2/4] 离线签名（不联网、不用华为账号）"
bash "$ROOT/scripts/sign-yunmoai.sh" > /tmp/run_sign.log 2>&1
if [ $? -ne 0 ] || [ ! -f "$SIGNED" ]; then
  echo "  ✗ 签名失败，日志尾部："
  tail -25 /tmp/run_sign.log
  exit 1
fi
grep -E "verify-app success|Verify success" /tmp/run_sign.log | tail -1 | sed 's/^/  /'
echo "  ✓ 签名并验签通过"
echo "  产物: $(cygpath -m "$SIGNED" 2>/dev/null || echo "$SIGNED")"
echo "  大小: $(du -h "$SIGNED" | cut -f1)"

if [ "$NO_RUN" = "1" ]; then
  echo ""
  echo "==> --no-run 已指定，到此为止（包已备好，可直接用 DevEco 预览器打开工程）"
  exit 0
fi

# ---- 3. 检测鸿蒙设备 ----
echo "[3/4] 检测鸿蒙设备 / 模拟器"
if [ ! -f "$HDC" ]; then
  echo "  ✗ 找不到 hdc.exe: $HDC"
  exit 1
fi
TARGETS="$("$HDC" list targets 2>&1 | grep -v '^\[Empty\]$' | grep -vE '^\s*$' | head -5)"
if [ -z "$TARGETS" ]; then
  echo ""
  echo "  ⚠ 当前没有连上任何鸿蒙设备（hdc list targets = [Empty]）"
  echo "    编译和签名已经全部完成，包是好的，只差一台「鸿蒙设备」来打开它。"
  echo ""
  echo "    三条路，任选其一（都不需要重新编译）："
  echo ""
  echo "    路线 A · DevEco 预览器（推荐，最快，不用下载几个 GB 的镜像）"
  echo "      1. 用 DevEco Studio 打开工程目录："
  echo "         $(cygpath -m "$PROJ" 2>/dev/null || echo "$PROJ")"
  echo "      2. 打开任意一个 .ets 页面文件，点右侧 / 右上角的 Previewer（预览器）"
  echo "      3. 预览器直接渲染 ArkUI 界面；App 默认自动联动，连不上内核自动降级本地数据"
  echo ""
  echo "    路线 B · 本地模拟器（能真正装 HAP、最贴近真机）"
  echo "      1. DevEco Studio → Tools → Device Manager → Local Emulator → + New Emulator"
  echo "      2. 本机 SDK 是 HarmonyOS 26.0.1，镜像定义里有同版本 API 26.0.1，直接选它"
  echo "      3. 下载并启动镜像后，重新跑本脚本：bash scripts/run-yunmoai.sh"
  echo ""
  echo "    路线 C · 真机（鸿蒙手机 USB 调试）"
  echo "      需要华为账号 + 设备 UDID 绑定，见《鸿蒙运行与打包分发指南》三"
  echo ""
  exit 0
fi
echo "  ✓ 检测到设备："
echo "$TARGETS" | sed 's/^/     /'

# ---- 4. 安装并启动 ----
echo "[4/4] 安装 HAP 并启动应用"
HAP_DIR="$(dirname "$SIGNED")"
HAP_NAME="$(basename "$SIGNED")"
# hdc.exe 是 Windows 程序：传 "C:/..." 会被当成相对路径拼到当前目录后面
# （实测报错 ...\hongmo\C:/Users/... 找不到文件）。
# 最稳的做法：先 cd 到 HAP 所在目录，只传纯文件名，完全绕开路径转换。
echo "  执行: hdc install -r $HAP_NAME  (工作目录: $HAP_DIR)"
INSTALL_OUT="$(cd "$HAP_DIR" && "$HDC" install -r "$HAP_NAME" 2>&1)"
INSTALL_RC=$?
echo "$INSTALL_OUT" | sed 's/^/     /'
# 重要：hdc 安装失败时退出码仍可能是 0，必须同时检查输出里的 [Fail]/error。
# 否则脚本会在应用根本没装上的情况下打印「已启动」——实测踩过这个坑。
if [ "$INSTALL_RC" -ne 0 ] || echo "$INSTALL_OUT" | grep -qiE '\[Fail\]|error|failed'; then
  echo "  ✗ 安装失败（常见原因：签名与设备不匹配、包名不一致、系统版本过低）"
  echo "    详见《鸿蒙运行与打包分发指南》六「常见问题速查」"
  exit 1
fi
echo "  ✓ 安装完成"

# 装完再向设备核实一次：包真的在设备上才算数
DUMP_OUT="$("$HDC" shell "bm dump -a" 2>&1)"
if ! echo "$DUMP_OUT" | grep -q "$BUNDLE"; then
  echo "  ✗ 设备上查不到 $BUNDLE，安装未生效"
  exit 1
fi
echo "  ✓ 设备上已确认存在 $BUNDLE"

# 覆盖安装后必须先停掉旧进程再拉起。
# 否则 aa start 只把已有任务带回前台，页面继续跑内存里的旧字节码：
# 实测表现为「明明重新编译安装了，界面还是上一版、旧提示文案还在」。
# force-stop 会真正冷启动，加载刚装进去的 modules.abc。
"$HDC" shell "aa force-stop $BUNDLE" > /dev/null 2>&1
echo "  ✓ 已停掉旧进程（确保加载新装的代码）"

echo "  执行: hdc shell aa start -a $ABILITY -b $BUNDLE"
START_OUT="$("$HDC" shell aa start -a "$ABILITY" -b "$BUNDLE" 2>&1)"
START_RC=$?
echo "$START_OUT" | sed 's/^/     /'
if [ "$START_RC" -ne 0 ] || echo "$START_OUT" | grep -qiE 'error|failed|not installed'; then
  echo "  ✗ 启动失败（应用未安装或 ability 名称不匹配）"
  exit 1
fi

echo ""
echo "=========================================="
echo " 完成：已安装并启动，在设备/模拟器上查看「宥枢」"
echo " 默认「自动联动」：连得上电脑内核就用真实数据，连不上自动降级、不白屏。"
echo " 想演示三端融合：bash scripts/start-fusion.sh（会起内核 + 自检 + 编包）。"
echo " 想完全离线：App「设置」页打开「独立演示模式」。"
echo "=========================================="
