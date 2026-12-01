#!/usr/bin/env bash
# 宥枢 · 三端融合一键编排
#
# 用法（Git Bash，工作目录为项目根目录 C:/Users/admin/Desktop/hongmo）：
#   bash scripts/start-fusion.sh              # 起内核 + 自检 + 编包 + 打印三端接线说明
#   bash scripts/start-fusion.sh --no-build   # 只起内核 + 自检，不编译鸿蒙 App
#   bash scripts/start-fusion.sh --map        # 额外尝试 hdc 端口反向映射（需要已连设备）
#   bash scripts/start-fusion.sh --stop       # 只停掉本脚本启动的内核
#
# cmd（命令提示符）里等效写法：
#   node scripts/check-fusion.mjs             （只自检，前提是内核已启动）
#   cd xuqiongshu-main\xuqiongshu-main && node start.js --no-open
#
# 这条命令把三个项目串成一条链：
#   [虚穹枢内核 7788] ←→ [ECHO 融合控制台] ←→ [鸿蒙应用「宥枢」]
# 融合链路中枢 /api/fusion/* 让三端共享在线状态、共同记忆与联动事件。
# 不依赖大模型 API Key —— 断网 / 没配 Key 也能完整演示联动。

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# 内核路径解析（2026-12-01：融合基线已升级到桌面版 2.3.21）：
#   1. 环境变量 XQ_KERNEL 优先（任意自定义路径）
#   2. 默认用打过融合补丁的桌面版 2.3.21
#   3. 桌面版不存在时回退工作区旧版 xuqiongshu-main（2.3.14）
DESKTOP_XQ="/c/Users/admin/Desktop/xuqiongshu-2.3.21/xuqiongshu-2.3.21"
if [ -n "${XQ_KERNEL:-}" ] && [ -f "$XQ_KERNEL/package.json" ]; then
  XQ="$XQ_KERNEL"
elif [ -f "$DESKTOP_XQ/package.json" ]; then
  XQ="$DESKTOP_XQ"
else
  XQ="$ROOT/xuqiongshu-main/xuqiongshu-main"
fi
echo "  内核目录：$XQ"
DEVECO="${DEVECO_HOME:-D:/Program Files/Huawei/DevEco Studio}"
HDC="$DEVECO/sdk/default/openharmony/toolchains/hdc.exe"
PID_FILE="$ROOT/.fusion-kernel.pid"
LOG_FILE="$ROOT/.fusion-kernel.log"
PORT=7788

DO_BUILD=1
DO_MAP=0
DO_STOP=0
for arg in "$@"; do
  case "$arg" in
    --no-build) DO_BUILD=0 ;;
    --map) DO_MAP=1 ;;
    --stop) DO_STOP=1 ;;
  esac
done

echo "=========================================="
echo " 宥枢 · 三端融合一键编排"
echo "=========================================="
echo ""

# ---- 0. 停止（可选）----
if [ "$DO_STOP" = "1" ]; then
  if [ -f "$PID_FILE" ]; then
    PID="$(cat "$PID_FILE")"
    echo "停止本脚本启动的内核进程 PID=$PID"
    taskkill //PID "$PID" //T //F > /dev/null 2>&1 || true
    rm -f "$PID_FILE"
    echo "✓ 已停止"
  else
    echo "没有记录到本脚本启动的内核（可能是在别的窗口手动启动的）"
  fi
  exit 0
fi

# ---- 1. 内核是否已经在跑 ----
kernel_alive() {
  node -e "
    const http=require('http');
    const r=http.request({host:'127.0.0.1',port:$PORT,path:'/api/fusion/status',method:'GET'},x=>{
      let b='';x.on('data',c=>b+=c);x.on('end',()=>process.exit(x.statusCode===200?0:1));
    });
    r.on('error',()=>process.exit(1));r.setTimeout(2000,()=>{r.destroy();process.exit(1)});r.end();
  " > /dev/null 2>&1
}

echo "[1/4] 启动虚穹枢内核（含融合链路中枢）"
if kernel_alive; then
  echo "  ✓ 内核已在运行（端口 $PORT），跳过启动"
else
  echo "  启动命令：node start.js --no-open（日志：.fusion-kernel.log）"
  ( cd "$XQ" && node start.js --no-open ) > "$LOG_FILE" 2>&1 &
  echo $! > "$PID_FILE"
  READY=0
  for i in $(seq 1 40); do
    if kernel_alive; then READY=1; echo "  ✓ 内核已就绪（等待 ${i}s）"; break; fi
    sleep 1
  done
  if [ "$READY" = "0" ]; then
    echo "  ✗ 内核 40 秒内没起来，日志尾部："
    tail -25 "$LOG_FILE"
    exit 1
  fi
fi

# ---- 2. 三端链路自检 ----
echo ""
echo "[2/4] 三端融合链路自检（真实 HTTP 请求）"
node "$ROOT/scripts/check-fusion.mjs"
if [ $? -ne 0 ]; then
  echo "  ✗ 自检未通过，请先修上面的失败项"
  exit 1
fi

# ---- 3. 编译 + 签名鸿蒙 App（主体）----
if [ "$DO_BUILD" = "1" ]; then
  echo ""
  echo "[3/4] 编译并签名鸿蒙应用「宥枢」"
  bash "$ROOT/scripts/build-yunmoai.sh" > /tmp/fusion_app_build.log 2>&1
  if [ $? -ne 0 ]; then
    echo "  ✗ 编译失败，日志尾部："
    tail -25 /tmp/fusion_app_build.log
    exit 1
  fi
  grep -E "BUILD SUCCESSFUL" /tmp/fusion_app_build.log | tail -1 | sed 's/^/  /'
  bash "$ROOT/scripts/sign-yunmoai.sh" > /tmp/fusion_app_sign.log 2>&1
  if [ $? -ne 0 ]; then
    echo "  ✗ 签名失败，日志尾部："
    tail -25 /tmp/fusion_app_sign.log
    exit 1
  fi
  grep -E "verify-app success|Sign Hap success|Verify success" /tmp/fusion_app_sign.log | tail -1 | sed 's/^/  /'
  SIGNED="$ROOT/openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master/entry/build/default/outputs/default/entry-default-signed.hap"
  echo "  ✓ 签名包：$(cygpath -m "$SIGNED" 2>/dev/null || echo "$SIGNED")"
  echo "     大小：$(du -h "$SIGNED" 2>/dev/null | cut -f1)"
else
  echo ""
  echo "[3/4] 跳过编译（--no-build）"
fi

# ---- 4. 端口映射（可选）----
if [ "$DO_MAP" = "1" ]; then
  echo ""
  echo "[4/4] 尝试 hdc 端口反向映射（设备 7788 → 电脑 7788）"
  if [ -f "$HDC" ]; then
    TARGETS="$("$HDC" list targets 2>&1 | grep -v '^\[Empty\]$' | grep -vE '^\s*$' | head -3)"
    if [ -z "$TARGETS" ]; then
      echo "  ⚠ 没检测到鸿蒙设备，跳过映射（预览器路线不需要映射）"
    else
      "$HDC" rport tcp:$PORT tcp:$PORT 2>&1 | sed 's/^/     /'
      echo "  ✓ 已下发反向映射，设备上的 127.0.0.1:$PORT 现在指向电脑内核"
    fi
  else
    echo "  ⚠ 找不到 hdc.exe：$HDC"
  fi
else
  echo ""
  echo "[4/4] 跳过端口映射（加 --map 开启）"
fi

# ---- 接线说明 ----
echo ""
echo "=========================================="
echo " 三端已串成一条链，接下来这样演示："
echo "=========================================="
echo ""
echo " ① 内核      已在本机 http://127.0.0.1:$PORT 运行（融合链路中枢就绪）"
echo " ② ECHO      打开 ECHO →「宥枢融合」标签 = 融合控制台，会看到三端在线"
echo " ③ 鸿蒙App   默认「自动联动」，打开即向中枢上报心跳；"
echo "             进「融合」页点「验证联动」，ECHO 控制台立刻出现那条记录"
echo ""
echo " 链路共 3 端（内核 / 鸿蒙应用 / ECHO 控制台）—— 与「一个系统 · 三个视图」一一对应。"
echo " 自检已自动归零演示数据，App 界面不会残留测试标记；需要保留时加 --keep。"
echo ""
echo " 设备上访问内核（三选一）："
echo "   - DevEco 预览器：无需映射，直接渲染界面；内核连不上会自动降级本地数据"
echo "   - 模拟器/真机 + ECHO 端口映射：bash scripts/start-fusion.sh --map"
echo "   - 同一 Wi-Fi：App「设置」页把地址改成电脑局域网 IP，如 http://192.168.1.100:$PORT"
echo ""
echo " 单独自检：node scripts/check-fusion.mjs"
echo " 停掉内核：bash scripts/start-fusion.sh --stop"
echo "=========================================="
