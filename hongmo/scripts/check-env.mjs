#!/usr/bin/env node
/**
 * 环境自检脚本 —— 检查这套「ECHO + YunMoAi」组合在当前电脑上能不能跑起来。
 *
 * 用法：
 *   node scripts/check-env.mjs
 *
 * 检查项分三档：
 *   [必需] 缺了就一定跑不起来
 *   [建议] 缺了能跑，但某个功能用不了
 *   [可选] 锦上添花
 */

import { execSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import os from 'node:os'
import { fileURLToPath } from 'node:url'

const __dirname = path.dirname(fileURLToPath(import.meta.url))
const ROOT = path.resolve(__dirname, '..')
const ECHO_DIR = path.join(ROOT, 'echo-master', 'echo-master')
const YUNMO_DIR = path.join(ROOT, 'openharmony-App-YunmoAi-master', 'openharmony-App-YunmoAi-master')

const results = []

function record(level, name, ok, detail, fix) {
  results.push({ level, name, ok, detail, fix })
}

function run(cmd) {
  try {
    return execSync(cmd, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim()
  } catch {
    return null
  }
}

function which(cmd) {
  return run(process.platform === 'win32' ? `where ${cmd}` : `which ${cmd}`)
}

function dirExists(p) {
  try {
    return fs.existsSync(p) && fs.statSync(p).isDirectory()
  } catch {
    return false
  }
}

// ---------- ECHO 相关 ----------

const nodeVersion = process.versions.node
const nodeMajor = parseInt(nodeVersion.split('.')[0], 10)
record(
  '必需',
  'Node.js',
  nodeMajor >= 18,
  `当前 v${nodeVersion}`,
  '安装 Node.js 18 以上版本（推荐 20/22 LTS）'
)

const npmPath = which('npm')
record('必需', 'npm', !!npmPath, npmPath ? `位于 ${npmPath.split('\n')[0]}` : '未找到', '随 Node.js 一起安装即可')

const echoNodeModules = dirExists(path.join(ECHO_DIR, 'node_modules'))
record(
  '必需',
  'echo 依赖 (node_modules)',
  echoNodeModules,
  echoNodeModules ? '已安装' : '未安装',
  '在 echo-master/echo-master 目录执行：npm install'
)

const echoShare = dirExists(path.join(ECHO_DIR, 'src', 'share'))
record(
  '必需',
  'echo 子模块 src/share',
  echoShare,
  echoShare ? '已就位' : '缺失（代码编译会失败）',
  'git clone https://github.com/liriliri/electron-share.git src/share'
)

const echoIcon = dirExists(path.join(ECHO_DIR, 'src', 'renderer', 'icon'))
record(
  '必需',
  'echo 子模块 src/renderer/icon',
  echoIcon,
  echoIcon ? '已就位' : '缺失',
  'git clone https://github.com/liriliri/icon-share.git src/renderer/icon'
)

const hdcExe = path.join(ECHO_DIR, 'resources', 'hdc', 'hdc.exe')
const hdcExeMac = path.join(ECHO_DIR, 'resources', 'hdc', 'hdc')
const hdcOk = fs.existsSync(hdcExe) || fs.existsSync(hdcExeMac)
record(
  '必需',
  'hdc 客户端',
  hdcOk,
  hdcOk ? `已下载（${fs.existsSync(hdcExe) ? 'hdc.exe' : 'hdc'}）` : '未下载',
  '在 echo-master/echo-master 目录执行：npm run resources'
)

const uitest = dirExists(path.join(ECHO_DIR, 'resources', 'uitestkit_sdk'))
record(
  '建议',
  'uitestkit（UI 自动化测试）',
  uitest,
  uitest ? '已下载' : '未下载',
  '同 npm run resources 一起下载'
)

// ---------- YunMoAi 相关 ----------

// DevEco Studio 的安装位置。本机装在 D 盘（一体化安装包，自带 SDK/ohpm/hvigor/node/模拟器）。
const devEcoCandidates = [
  'D:/Program Files/Huawei/DevEco Studio',
  'D:/HarmonyOS/DevEco Studio',
  'C:/Program Files/Huawei/DevEco Studio',
  'C:/Program Files/DevEco Studio',
  'C:/DevEco Studio',
  'D:/DevEco Studio',
]
const devEcoFound = devEcoCandidates.find((p) => dirExists(p))
record(
  '必需',
  'DevEco Studio',
  !!devEcoFound,
  devEcoFound ? `位于 ${devEcoFound}` : '未安装（ArkTS 代码必须在 DevEco Studio 里编译）',
  '到 https://developer.huawei.com/consumer/cn/deveco-studio/ 下载安装'
)

if (devEcoFound) {
  // 一体化安装包里自带这些工具，不必单独装
  const ohpmBin = path.join(devEcoFound, 'tools', 'ohpm', 'bin', 'ohpm.bat')
  const hvigorBin = path.join(devEcoFound, 'tools', 'hvigor', 'bin', 'hvigorw.bat')
  const nodeBin = path.join(devEcoFound, 'tools', 'node', 'node.exe')

  record('必需', 'ohpm（鸿蒙包管理器）', fs.existsSync(ohpmBin), fs.existsSync(ohpmBin) ? `内置于 ${path.dirname(ohpmBin)}` : '未找到', 'DevEco Studio 自带；若缺失可单独安装 ohpm')
  record('必需', 'hvigor（鸿蒙构建工具）', fs.existsSync(hvigorBin), fs.existsSync(hvigorBin) ? `内置于 ${path.dirname(hvigorBin)}` : '未找到', 'DevEco Studio 自带')
  record('建议', 'DevEco 内置 Node.js', fs.existsSync(nodeBin), fs.existsSync(nodeBin) ? '已内置' : '未找到', 'DevEco Studio 自带')

  // SDK 目录名必须是 <版本>-<标识> 形式，hvigor 靠它识别版本
  const sdkHome = process.env.DEVECO_SDK_HOME || 'D:/HarmonyOS/sdk'
  const sdkRoot = path.join(sdkHome, 'HarmonyOS-26.0.1-B1')
  record(
    '必需',
    'HarmonyOS SDK',
    fs.existsSync(path.join(sdkRoot, 'sdk-pkg.json')),
    fs.existsSync(path.join(sdkRoot, 'sdk-pkg.json')) ? `位于 ${sdkRoot}` : `未在 ${sdkHome} 找到版本目录`,
    '目录名须为 <版本>-<标识> 形式（如 HarmonyOS-26.0.1-B1），hvigor 靠 sdk-pkg.json 识别版本'
  )
} else {
  const ohpmPath = which('ohpm')
  record('必需', 'ohpm（鸿蒙包管理器）', !!ohpmPath, ohpmPath ? `位于 ${ohpmPath.split('\n')[0]}` : '未找到（通常随 DevEco Studio 附带）', 'DevEco Studio 自带；若缺失可单独安装 ohpm')
  const hvigorPath = which('hvigorw')
  record('必需', 'hvigor（鸿蒙构建工具）', !!hvigorPath, hvigorPath ? `位于 ${hvigorPath.split('\n')[0]}` : '未找到（通常随 DevEco Studio 附带）', 'DevEco Studio 自带')
}

// ---------- 通用 ----------

const javaPath = which('java')
record(
  '建议',
  'Java (JDK)',
  !!javaPath,
  javaPath ? run('java -version 2>&1 | head -1') || '已安装' : '未找到',
  '部分鸿蒙工具链需要 JDK 17（DevEco 内置 jbr 也能顶替）'
)

const hdcGlobal = which('hdc')
record(
  '建议',
  '系统级 hdc（命令行）',
  !!hdcGlobal,
  hdcGlobal ? `位于 ${hdcGlobal.split('\n')[0]}` : '未加入 PATH（ECHO 自带一份，不影响使用）',
  '把 DevEco Studio 的 sdk 目录下 hdc 所在路径加入 PATH'
)

const gitPath = which('git')
record('可选', 'Git', !!gitPath, gitPath ? '已安装' : '未找到', '拉取子模块时需要')

// ---------- 环境变量与产物 ----------

const sdkHomeEnv = process.env.DEVECO_SDK_HOME
record(
  '建议',
  'DEVECO_SDK_HOME',
  !!sdkHomeEnv,
  sdkHomeEnv || '未设置',
  '设为 D:\\HarmonyOS\\sdk，让命令行构建能找到 SDK'
)

const hapPath = path.join(
  YUNMO_DIR,
  'entry',
  'build',
  'default',
  'outputs',
  'default',
  'entry-default-unsigned.hap'
)
record(
  '可选',
  'YunMoAi 编译产物 (.hap)',
  fs.existsSync(hapPath),
  fs.existsSync(hapPath) ? `已生成（${(fs.statSync(hapPath).size / 1024 / 1024).toFixed(2)} MB）` : '尚未构建',
  '在项目目录执行 hvigorw assembleHap --mode module -p product=default -p module=entry@default'
)

const echoDist = path.join(ECHO_DIR, 'dist', 'main', 'index.js')
record(
  '可选',
  'ECHO 构建产物 (dist)',
  fs.existsSync(echoDist),
  fs.existsSync(echoDist) ? '已生成' : '尚未构建',
  '在 echo-master/echo-master 目录执行 npm run build'
)

// ---------- 输出 ----------

const icon = { 必需: '[必需]', 建议: '[建议]', 可选: '[可选]' }

console.log('\n环境自检结果')
console.log('='.repeat(58))
console.log(`系统：${os.platform()} ${os.arch()}   Node：v${nodeVersion}`)
console.log('='.repeat(58))

for (const level of ['必需', '建议', '可选']) {
  const items = results.filter((r) => r.level === level)
  if (!items.length) continue
  console.log(`\n${icon[level]}`)
  for (const r of items) {
    const mark = r.ok ? '✓' : '✗'
    console.log(`  ${mark} ${r.name.padEnd(24)} ${r.detail}`)
    if (!r.ok && r.fix) {
      console.log(`      → ${r.fix}`)
    }
  }
}

const missing = results.filter((r) => r.level === '必需' && !r.ok)
console.log('\n' + '='.repeat(58))
if (missing.length === 0) {
  console.log('结论：必需项全部就绪，可以开始构建/运行。')
} else {
  console.log(`结论：还缺 ${missing.length} 个必需项 —— ${missing.map((m) => m.name).join('、')}`)
}
console.log('='.repeat(58) + '\n')

process.exit(missing.length === 0 ? 0 : 1)
