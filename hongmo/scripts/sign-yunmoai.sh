#!/usr/bin/env bash
# 给 YunMoAi 打「已签名 HAP」——不登录华为账号也能离线完成。
#
# 用法：
#   bash scripts/sign-yunmoai.sh                 # 用默认调试证书，产物可装本地模拟器
#   bash scripts/sign-yunmoai.sh "<设备UDID>"    # 绑定指定真机 UDID（OpenHarmony 设备）
#
# 原理：
#   HarmonyOS/OpenHarmony 强制代码签名，unsigned 包一律装不上设备。
#   DevEco Studio 自带的 SDK 里有一套完整的离线调试证书链
#   （OpenHarmony.p12 里含 Root CA / Application CA / Profile 签名私钥），
#   用 hap-sign-tool.jar 就能本地签出可安装的 HAP，全程不需要联网、不需要华为账号。
#
# 重要限制（务必看指南）：
#   这套是「OpenHarmony 社区离线证书」，能装模拟器与开源鸿蒙设备，
#   但装不到正式商用的 HarmonyOS NEXT 华为手机（那些只认华为 AGC 签发的证书）。
#   真机分发需要华为开发者账号 + AGC 调试证书 + 设备 UDID，见《鸿蒙运行与打包分发指南》。
#
# 产物：entry/build/default/outputs/default/entry-default-signed.hap

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVECO="${DEVECO_HOME:-D:/Program Files/Huawei/DevEco Studio}"
TOOLCHAINS="$DEVECO/sdk/default/openharmony/toolchains"
LIB="$TOOLCHAINS/lib"
JAR="$LIB/hap-sign-tool.jar"
HDC="$TOOLCHAINS/hdc.exe"
OUT="$ROOT/scripts/signing"
P12="$OUT/yunmoai.p12"
PWD=123456
BUNDLE="com.yoshu.mind"
UDID="${1:-}"

PROJ="$ROOT/openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master"
UNSIGNED="$PROJ/entry/build/default/outputs/default/entry-default-unsigned.hap"
SIGNED="$PROJ/entry/build/default/outputs/default/entry-default-signed.hap"

if [ ! -f "$JAR" ]; then
  echo "找不到签名工具: $JAR" >&2
  echo "请设置 DEVECO_HOME 指向 DevEco Studio 安装目录" >&2
  exit 1
fi
if [ ! -f "$UNSIGNED" ]; then
  echo "找不到未签名 HAP，请先构建：bash scripts/build-yunmoai.sh" >&2
  exit 1
fi

mkdir -p "$OUT"

# 1. 复制 SDK 密钥库（保留 CA 私钥），只在我们自己的副本上操作，不污染安装目录
if [ ! -f "$P12" ]; then
  echo "==> 复制 SDK 密钥库"
  cp "$LIB/OpenHarmony.p12" "$P12"
fi

# 2. 导出子 CA / 根 CA 证书（供 generate-app-cert 组链）
if [ ! -f "$OUT/rootca.cer" ]; then
  echo "==> 导出 CA 证书"
  keytool -exportcert -keystore "$P12" -storetype PKCS12 -storepass "$PWD" \
    -alias "openharmony application ca" -rfc -file "$OUT/subca.cer" >/dev/null 2>&1
  keytool -exportcert -keystore "$P12" -storetype PKCS12 -storepass "$PWD" \
    -alias "openharmony application root ca" -rfc -file "$OUT/rootca.cer" >/dev/null 2>&1
fi

# 3. 生成应用密钥对 + 由 CA 签发的三级证书链（幂等：已存在则跳过）
if [ ! -f "$OUT/app-chain.cer" ]; then
  echo "==> 生成应用密钥对与证书链"
  java -jar "$JAR" generate-keypair \
    -keyAlias "yunmoai-app-key" -keyPwd "$PWD" \
    -keyAlg ECC -keySize NIST-P-256 \
    -keystoreFile "$P12" -keystorePwd "$PWD" >/dev/null 2>&1
  java -jar "$JAR" generate-app-cert \
    -keyAlias "yunmoai-app-key" -keyPwd "$PWD" \
    -issuer "C=CN,O=OpenHarmony,OU=OpenHarmony Team,CN=OpenHarmony Application CA" \
    -issuerKeyAlias "openharmony application ca" -issuerKeyPwd "$PWD" \
    -subject "C=CN,O=OpenHarmony,OU=OpenHarmony Team,CN=YunMoAi Debug" \
    -validity 3650 -signAlg SHA256withECDSA \
    -keystoreFile "$P12" -keystorePwd "$PWD" \
    -outForm certChain \
    -rootCaCertFile "$OUT/rootca.cer" -subCaCertFile "$OUT/subca.cer" \
    -outFile "$OUT/app-chain.cer" >/dev/null 2>&1
fi

# 4. 生成 Provision Profile（改包名 / 有效期 / 证书 / 可选 UDID）
echo "==> 生成 Provision Profile"
node "$ROOT/scripts/gen-sign-profile.mjs" \
  "$LIB/UnsgnedDebugProfileTemplate.json" "$OUT/profile.json" \
  "$BUNDLE" "$OUT/app-chain.cer" "$UDID"

# 5. 签 Profile -> p7b
echo "==> 签 Profile"
java -jar "$JAR" sign-profile \
  -mode localSign -keyAlias "openharmony application profile debug" -keyPwd "$PWD" \
  -profileCertFile "$LIB/OpenHarmonyProfileDebug.pem" \
  -inFile "$OUT/profile.json" -signAlg SHA256withECDSA \
  -keystoreFile "$P12" -keystorePwd "$PWD" \
  -outFile "$OUT/profile.p7b" >/dev/null 2>&1

# 6. 签 HAP
echo "==> 签 HAP"
java -jar "$JAR" sign-app \
  -mode localSign -keyAlias "yunmoai-app-key" -keyPwd "$PWD" \
  -appCertFile "$OUT/app-chain.cer" \
  -profileFile "$OUT/profile.p7b" \
  -inFile "$UNSIGNED" -signAlg SHA256withECDSA \
  -keystoreFile "$P12" -keystorePwd "$PWD" \
  -outFile "$SIGNED" -compatibleVersion 12 -signCode 1 2>&1 | grep -E "Sign Hap success|sign-app success|ERROR" || true

# 7. 验证签名
echo "==> 验证签名"
java -jar "$JAR" verify-app -inFile "$SIGNED" \
  -outCertChain "$OUT/hap-certchain.cer" -outProfile "$OUT/hap-profile.p7b" 2>&1 \
  | grep -E "verify-app success|Verify success|ERROR" || true

echo ""
if [ -f "$SIGNED" ]; then
  # Git Bash 的 /c/... 路径 Windows 程序不认，转成 C:/... 再输出给用户
  WIN_SIGNED="$(cygpath -m "$SIGNED" 2>/dev/null || echo "$SIGNED" | sed 's|^/c/|C:/|')"
  echo "==> 完成：已签名 HAP"
  echo "    $WIN_SIGNED"
  echo "    大小: $(du -h "$SIGNED" | cut -f1)"
  echo ""
  WIN_HDC="$(cygpath -m "$HDC" 2>/dev/null || echo "$HDC")"
  echo "在 cmd 里安装到设备（复制下面整行即可）："
  echo "    \"$WIN_HDC\" install \"$WIN_SIGNED\""
  echo "   （模拟器需先在 DevEco Studio 里启动 Local Emulator）"
else
  echo "==> 签名失败，请检查上面的日志" >&2
  exit 1
fi
