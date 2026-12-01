#!/usr/bin/env node
// 生成「未签名 Provision Profile」JSON，供 hap-sign-tool.jar 的 sign-profile 使用。
//
// 为什么需要：
//   SDK 自带模板 UnsgnedDebugProfileTemplate.json 里
//     - bundle-name 是 com.OpenHarmony.app.test（和 App 包名不符，装不上）
//     - validity 是 2021~2024（早已过期）
//     - development-certificate 是 SDK 自带的旧应用证书
//   这里把包名、有效期、证书一次性换成正确值。
//
// 证书字段格式非常关键：必须是「真实换行符」的 PEM（-----BEGIN ... \n base64 \n ...），
// 不能是字面字符串 "\\n"，否则 sign-app 会报 "Illegal base64 character 20"（空格）。
//
// 用法：
//   node scripts/gen-sign-profile.mjs <模板> <输出> <包名> <证书链.cer> [UDID1,UDID2,...]

import fs from 'node:fs'
import crypto from 'node:crypto'

const [, , templatePath, outPath, bundleName, certChainPath, udidCsv] =
  process.argv

if (!templatePath || !outPath || !bundleName || !certChainPath) {
  console.error(
    '用法: node scripts/gen-sign-profile.mjs <模板> <输出> <包名> <证书链.cer> [UDID列表]'
  )
  process.exit(1)
}

// 从证书链里取第一张（叶证书）转成标准 PEM 文本，用真实换行符
const chain = fs.readFileSync(certChainPath, 'utf8')
const m = chain.match(
  /-----BEGIN CERTIFICATE-----([\s\S]*?)-----END CERTIFICATE-----/
)
if (!m) {
  console.error('证书链里没找到 PEM 证书')
  process.exit(1)
}
const b64 = m[1].replace(/\s+/g, '')
const lines = b64.match(/.{1,64}/g).join('\n')
const leafPem = `-----BEGIN CERTIFICATE-----\n${lines}\n-----END CERTIFICATE-----\n`

const tpl = JSON.parse(fs.readFileSync(templatePath, 'utf8'))
const now = Math.floor(Date.now() / 1000)
const THREE_YEARS = 3 * 365 * 24 * 3600

tpl.uuid = crypto.randomUUID()
tpl['version-name'] = '1.0.0'
tpl['version-code'] = 1000000
tpl.validity = {
  'not-before': now - 3600, // 往前 1 小时，容忍设备与电脑时钟偏差
  'not-after': now + THREE_YEARS,
}
tpl['bundle-info']['bundle-name'] = bundleName
// 两种字段都写，兼容 debug / release 两种模板
if (tpl['bundle-info']['development-certificate'] !== undefined) {
  tpl['bundle-info']['development-certificate'] = leafPem
}
if (tpl['bundle-info']['distribution-certificate'] !== undefined) {
  tpl['bundle-info']['distribution-certificate'] = leafPem
}

// debug 模板带 device-ids（调试设备白名单）。传入真实 UDID 就覆盖；
// 不传则保留模板示例值——本地模拟器不校验 UDID，能直接装。
if (tpl['debug-info']) {
  const ids = (udidCsv || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean)
  if (ids.length) {
    tpl['debug-info']['device-ids'] = ids
  }
}

fs.writeFileSync(outPath, JSON.stringify(tpl, null, 2), 'utf8')
console.log(`已生成 Profile: ${outPath}`)
console.log(`  包名     : ${bundleName}`)
console.log(`  类型     : ${tpl.type}`)
console.log(`  有效期至 : ${new Date(tpl.validity['not-after'] * 1000).toLocaleString()}`)
console.log(`  证书     : 已替换为本次生成的应用证书（真实换行 PEM）`)
if (tpl['debug-info']) {
  console.log(`  调试设备 : ${tpl['debug-info']['device-ids'].length} 台（可传 UDID 覆盖）`)
}
