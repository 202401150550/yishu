#!/usr/bin/env node
/**
 * 宥枢 · 融合链路自检（零依赖，Node 原生 http）
 *
 * 用法（cmd / Git Bash 都行）：
 *   node scripts/check-fusion.mjs
 *   node scripts/check-fusion.mjs --base http://127.0.0.1:7788
 *
 * 它模拟三个项目真实跑一遍这条链，并逐项断言：
 *   1. 内核是否启动（/api/graph 仍能正常返回）
 *   2. 融合中枢是否就绪（/api/fusion/status）
 *   3. ECHO 控制台上报心跳 → 端变在线
 *   4. 鸿蒙应用上报心跳 → 端变在线
 *   5. 鸿蒙端写一条共同记忆 → ECHO 端能读到（跨端共享）
 *   6. 鸿蒙端发一轮对话 → 联动计数 +1
 *
 * 退出码 0 = 全链路真通；非 0 = 有环节没通（会打印具体原因）。
 * 这不是「代码写完了」的检查，是真的发 HTTP 请求、读真实返回值。
 *
 * 自检默认会在结束时自动归零演示数据：否则写进去的测试标记会留在
 * App 的「共同记忆 / 联动事件」里，答辩界面看起来很粗糙。
 * 想保留数据排查问题：node scripts/check-fusion.mjs --keep
 */

'use strict';

import http from 'node:http';

const argv = process.argv.slice(2);
const eq = argv.find((a) => a.startsWith('--base='));
const idx = argv.indexOf('--base');
const BASE = (eq ? eq.slice(7) : (idx >= 0 && argv[idx + 1] ? argv[idx + 1] : 'http://127.0.0.1:7788'))
  .replace(/\/$/, '');

function request(method, path, body) {
  return new Promise((resolve, reject) => {
    const data = body === undefined ? null : Buffer.from(JSON.stringify(body));
    const u = new URL(BASE + path);
    const req = http.request({
      hostname: u.hostname,
      port: u.port || 80,
      path: u.pathname + u.search,
      method,
      headers: data
        ? { 'content-type': 'application/json', 'content-length': data.length }
        : {},
    }, (res) => {
      let buf = '';
      res.on('data', (c) => { buf += c; });
      res.on('end', () => {
        let parsed = null;
        try { parsed = JSON.parse(buf); } catch (_e) { /* 非 JSON */ }
        resolve({ code: res.statusCode, body: parsed, raw: buf });
      });
    });
    req.on('error', reject);
    req.setTimeout(4000, () => { req.destroy(); reject(new Error('请求超时（4s）')); });
    if (data) req.write(data);
    req.end();
  });
}

const results = [];
function check(name, ok, detail) {
  results.push({ name, ok, detail });
  console.log(`  ${ok ? '✓' : '✗'} ${name}${detail ? ' — ' + detail : ''}`);
}

async function main() {
  console.log('==========================================');
  console.log(' 宥枢 · 三端融合链路自检');
  console.log(` 目标内核：${BASE}`);
  console.log('==========================================\n');

  // ---- 0. 内核可达性 ----
  let graph;
  try {
    const r = await request('GET', '/api/graph');
    graph = r.body;
    check('虚穹枢内核已启动', r.code === 200 && !!graph,
      `HTTP ${r.code}，神经元 ${Array.isArray(graph?.sources) ? graph.sources.length : '?'} 个`);
  } catch (e) {
    check('虚穹枢内核已启动', false, e.message);
    console.log('\n✗ 内核没起来，后面的检查无法进行。');
    console.log('  启动方式：cd xuqiongshu-main/xuqiongshu-main && node start.js --no-open');
    console.log('  或一键：  bash scripts/start-fusion.sh\n');
    process.exit(1);
  }

  // ---- 1. 融合中枢 ----
  let s0;
  try {
    const r = await request('GET', '/api/fusion/status');
    s0 = r.body;
    check('融合链路中枢已就绪', r.code === 200 && s0?.ok === true,
      `service=${s0?.service || '无'}，初始 ${s0?.online}/${s0?.total} 端在线`);
  } catch (e) {
    check('融合链路中枢已就绪', false, e.message);
    console.log('\n✗ /api/fusion/status 不可用。请确认用的是改过的 start.js 并已重启内核。\n');
    process.exit(1);
  }

  // ---- 2. ECHO 端心跳 ----
  try {
    const r = await request('POST', '/api/fusion/ping', { peer: 'echo', note: '自检：ECHO 控制台' });
    check('ECHO 控制台上报心跳', r.code === 200 && r.body?.ok === true, `HTTP ${r.code}`);
  } catch (e) {
    check('ECHO 控制台上报心跳', false, e.message);
  }

  // ---- 3. 鸿蒙端心跳 ----
  try {
    const r = await request('POST', '/api/fusion/ping', { peer: 'harmony', note: '自检：鸿蒙应用宥枢' });
    check('鸿蒙应用上报心跳', r.code === 200 && r.body?.ok === true, `HTTP ${r.code}`);
  } catch (e) {
    check('鸿蒙应用上报 Heartbeat', false, e.message);
  }

  // ---- 4. 跨端共同记忆 ----
  // 用可读文案，不再写 `自检-<毫秒时间戳>` 这类机器标记到用户界面
  const marker = '链路自检 · 跨端共享验证';
  try {
    const r = await request('POST', '/api/fusion/note', { peer: 'harmony', text: marker });
    check('鸿蒙端写入共同记忆', r.code === 200 && r.body?.ok === true, `HTTP ${r.code}`);
  } catch (e) {
    check('鸿蒙端写入共同记忆', false, e.message);
  }
  try {
    const r = await request('GET', '/api/fusion/status');
    const found = (r.body?.memory || []).some((m) => m.text === marker && m.peer === 'harmony');
    check('ECHO / 网页端能读到鸿蒙写的记忆（跨端共享）', found,
      found ? `找到「${marker}」` : '共同记忆里没找到刚写入的内容');
  } catch (e) {
    check('ECHO / 网页端能读到鸿蒙写的记忆', false, e.message);
  }

  // ---- 5. 联动对话 ----
  try {
    const r = await request('POST', '/api/fusion/chat', {
      peer: 'harmony', text: '链路自检 · 一轮对话', reply: '链路自检回复',
    });
    check('一轮对话记入联动计数', r.code === 200 && r.body?.ok === true, `HTTP ${r.code}`);
  } catch (e) {
    check('一轮对话记入联动计数', false, e.message);
  }

  // ---- 6. 最终三端状态 ----
  try {
    const r = await request('GET', '/api/fusion/status');
    const s = r.body;
    const harmony = s?.peers?.harmony?.online;
    const echo = s?.peers?.echo?.online;
    const kernel = s?.peers?.kernel?.online;
    check('三端同时在线（内核 / 鸿蒙 / ECHO）', !!(harmony && echo && kernel),
      `kernel=${kernel} harmony=${harmony} echo=${echo}，共 ${s?.online}/${s?.total}`);
    console.log(`\n  统计：心跳 ${s?.stats?.pings} · 共同记忆 ${s?.stats?.notes} · 联动对话 ${s?.stats?.chats}`);
    const recent = (s?.events || []).slice(0, 3);
    if (recent.length) {
      console.log('  最近联动事件：');
      for (const ev of recent) console.log(`    - [${ev.label || ev.peer}] ${ev.kind}: ${ev.text}`);
    }
  } catch (e) {
    check('三端同时在线', false, e.message);
  }

  // ---- 7. 原有内核接口没被破坏 ----
  try {
    const r = await request('GET', '/api/config');
    check('内核原有接口未受影响', r.code === 200, `GET /api/config → HTTP ${r.code}`);
  } catch (e) {
    check('内核原有接口未受影响', false, e.message);
  }

  // ---- 8. 归零演示数据（可选 --keep 保留）----
  // 自检为了验证跨端共享，确实往中枢写了共同记忆与事件；
  // 不清理的话，这些测试痕迹会一直显示在 App 界面上，显得粗糙。
  if (!argv.includes('--keep')) {
    try {
      await request('POST', '/api/fusion/reset', {});
      console.log('\n  演示数据已归零：App 界面不会残留自检标记（--keep 可保留）');
    } catch (_e) {
      console.log('\n  提示：归零请求失败，可手动 POST /api/fusion/reset');
    }
  } else {
    console.log('\n  （--keep：保留自检数据用于排查）');
  }

  const failed = results.filter((r) => !r.ok);
  console.log('\n==========================================');
  console.log(` 结果：${results.length - failed.length}/${results.length} 项通过`);
  if (failed.length) {
    console.log(' 未通过：' + failed.map((r) => r.name).join('、'));
    console.log('==========================================\n');
    process.exit(1);
  }
  console.log(' 全链路真实跑通：三个项目已在同一条数据链上。');
  console.log('==========================================\n');
}

main().catch((e) => { console.error('自检异常：', e); process.exit(1); });
