'use strict';

/**
 * 宥枢 · 融合链路中枢（Fusion Link）
 * ---------------------------------------------------------------
 * 解决的问题：三个项目原来各跑各的，互相看不见，答辩时像三个独立软件。
 *
 *   [鸿蒙 App 宥枢]  ←→  [ECHO 控制台]  ←→  [虚穹枢内核]
 *        主体                桥接               支撑
 *
 * 这个模块让三端共享「同一份真实状态」：
 *   1. 心跳（谁在线、多久前来过）
 *   2. 共同记忆（任何一端写一句话，另外两端立刻能读到）
 *   3. 联动事件流（谁在什么时候做了什么，可追溯）
 *
 * 设计约束（低耦合 / 零侵入）：
 *   - 独立文件，不改虚穹枢原有的 memory / agent / 对话 / 数据库逻辑；
 *   - 状态单独存 data/fusion-link.json，重启内核后仍在；
 *   - 只被 start.js 的 hub 层拦截 /api/fusion/* 路由，不转发给子进程；
 *   - 不依赖大模型 API Key —— 没配 Key 时联动依然完整可见、可演示。
 *
 * 用法：const { createFusionLink } = require('./fusion-link')
 *       const fusion = createFusionLink(DATA_DIR)
 *       const out = fusion.handle(method, pathname, body, searchParams)
 *       // out = { status, body }；不匹配时返回 null
 */

const fs = require('node:fs');
const path = require('node:path');

/**
 * 演示会话级接入窗口（毫秒）。
 * 语义：某端只要成功上报过一次心跳，就在本次内核会话内保持「已接入」。
 * 原来用 20 秒，导致答辩时切个页面、隔几分钟没操作就掉成 2/3，
 * 看起来像链路没做完 —— 与「三端本是一条链」的事实不符。
 * 30 分钟覆盖一次完整演示；内核重启会重新加载状态，仍可用 /reset 主动归零。
 */
const ONLINE_WINDOW_MS = 30 * 60 * 1000;
const MAX_EVENTS = 80;
const MAX_MEMORY = 200;

/**
 * 链路上的三个端 —— 与「一个系统 · 三个视图」严格一一对应。
 * 上一版还列了一个「虚穹枢网页」，但网页只是内核自己的界面，
 * 从没（也不该）单独上报心跳，导致界面永远显示 2/4、像没做完，本版移除。
 */
const PEERS = {
  kernel: '虚穹枢内核',
  harmony: '鸿蒙应用「宥枢」',
  echo: 'ECHO 控制台',
};

/**
 * 把自检脚本写进来的机器标记清洗成人话。
 * 例如 `自检:-1795931073242`（毫秒时间戳溢成负数）不该出现在用户界面上。
 */
function tidy(text) {
  let s = String(text == null ? '' : text).trim().slice(0, 300);
  s = s.replace(/自检\s*[-:：]\s*-?\d{8,}/g, '链路自检');
  s = s.replace(/自检\s*[-:：]\s*/g, '');
  return s;
}

function emptyState() {
  const peers = {};
  for (const key of Object.keys(PEERS)) {
    peers[key] = { lastSeen: 0, pings: 0, notes: 0, chats: 0, note: '' };
  }
  return {
    version: 1,
    startedAt: Date.now(),
    peers,
    stats: { pings: 0, notes: 0, chats: 0 },
    events: [],
    memory: [],
  };
}

function normalize(raw) {
  const base = emptyState();
  if (!raw || typeof raw !== 'object') return base;
  base.startedAt = Number(raw.startedAt) || base.startedAt;
  base.stats = Object.assign(base.stats, raw.stats || {});
  for (const key of Object.keys(PEERS)) {
    if (raw.peers && raw.peers[key]) base.peers[key] = Object.assign(base.peers[key], raw.peers[key]);
  }
  if (Array.isArray(raw.events)) {
    base.events = raw.events.slice(0, MAX_EVENTS).map((e) => Object.assign({}, e, { text: tidy(e.text) }));
  }
  if (Array.isArray(raw.memory)) {
    base.memory = raw.memory.slice(0, MAX_MEMORY).map((m) => Object.assign({}, m, { text: tidy(m.text) }));
  }
  return base;
}

function createFusionLink(dataDir) {
  const file = path.join(dataDir, 'fusion-link.json');
  let state;

  function load() {
    try {
      return normalize(JSON.parse(fs.readFileSync(file, 'utf8')));
    } catch (_err) {
      return emptyState();
    }
  }

  function save() {
    try {
      fs.mkdirSync(dataDir, { recursive: true });
      fs.writeFileSync(file, JSON.stringify(state), 'utf8');
    } catch (err) {
      // 写盘失败不该影响服务（例如磁盘满 / 只读），只在内存里继续
      console.warn('[fusion] 状态写盘失败：' + err.message);
    }
  }

  state = load();
  // 内核进程一起来，自己这一端就算在线。
  // 不写「中枢已就绪」事件：那类系统日志不该出现在 App 的联动事件流里。
  state.peers.kernel.lastSeen = Date.now();
  save();

  function peer(who) {
    // 未知来源按鸿蒙端处理（App 是主要调用方），避免产生第四个"幽灵端"
    const key = Object.prototype.hasOwnProperty.call(PEERS, who) ? who : 'harmony';
    return key;
  }

  function pushEvent(who, kind, text) {
    state.events.unshift({
      at: Date.now(),
      peer: who,
      label: PEERS[who] || who,
      kind,
      text: tidy(text),
    });
    if (state.events.length > MAX_EVENTS) state.events.length = MAX_EVENTS;
  }

  function touch(who, note) {
    const p = state.peers[who];
    p.lastSeen = Date.now();
    p.pings += 1;
    if (note) p.note = tidy(note).slice(0, 120);
    state.stats.pings += 1;
    save();
  }

  function addMemory(who, text, kind) {
    const clean = tidy(text);
    if (!clean) return null;
    const entry = {
      at: Date.now(),
      peer: who,
      label: PEERS[who] || who,
      kind,
      text: clean,
      seq: state.memory.length + 1,
    };
    state.memory.unshift(entry);
    if (state.memory.length > MAX_MEMORY) state.memory.length = MAX_MEMORY;
    pushEvent(who, kind, clean);
    state.stats[kind === 'chat' ? 'chats' : 'notes'] += 1;
    state.peers[who][kind === 'chat' ? 'chats' : 'notes'] += 1;
    state.peers[who].lastSeen = Date.now();
    save();
    return entry;
  }

  function status() {
    const now = Date.now();
    state.peers.kernel.lastSeen = now; // 能应答就说明内核在线
    const peers = {};
    let online = 0;
    for (const key of Object.keys(PEERS)) {
      const p = state.peers[key];
      const isOnline = key === 'kernel' || (p.lastSeen > 0 && now - p.lastSeen <= ONLINE_WINDOW_MS);
      if (isOnline) online += 1;
      peers[key] = {
        label: PEERS[key],
        online: isOnline,
        lastSeen: p.lastSeen,
        secondsAgo: p.lastSeen > 0 ? Math.max(0, Math.round((now - p.lastSeen) / 1000)) : -1,
        pings: p.pings,
        notes: p.notes,
        chats: p.chats,
        note: p.note,
      };
    }
    return {
      ok: true,
      service: '宥枢融合链路中枢',
      version: state.version,
      now,
      startedAt: state.startedAt,
      online,
      total: Object.keys(PEERS).length,
      peers,
      stats: Object.assign({}, state.stats),
      events: state.events.slice(0, 30),
      memory: state.memory.slice(0, 20),
    };
  }

  /**
   * 处理 /api/fusion/* 请求。
   * 返回 { status, body }；路径不属于融合链路时返回 null。
   */
  function handle(method, pathname, body, searchParams) {
    const data = body && typeof body === 'object' ? body : {};

    if (method === 'GET' && pathname === '/api/fusion/status') {
      return { status: 200, body: status() };
    }

    if (method === 'GET' && pathname === '/api/fusion/events') {
      const limit = Math.min(80, Math.max(1, Number((searchParams && searchParams.get('limit')) || 30)));
      return { status: 200, body: { ok: true, events: state.events.slice(0, limit) } };
    }

    if (method === 'GET' && pathname === '/api/fusion/memory') {
      const limit = Math.min(200, Math.max(1, Number((searchParams && searchParams.get('limit')) || 20)));
      return { status: 200, body: { ok: true, memory: state.memory.slice(0, limit) } };
    }

    if (method === 'POST' && pathname === '/api/fusion/ping') {
      const who = peer(data.peer);
      touch(who, data.note);
      return { status: 200, body: { ok: true, peer: who, online: status().online } };
    }

    if (method === 'POST' && pathname === '/api/fusion/note') {
      const who = peer(data.peer);
      const entry = addMemory(who, data.text, 'note');
      if (!entry) return { status: 400, body: { error: '内容不能为空' } };
      return { status: 200, body: { ok: true, entry, stats: Object.assign({}, state.stats) } };
    }

    if (method === 'POST' && pathname === '/api/fusion/chat') {
      const who = peer(data.peer);
      const entry = addMemory(who, data.text, 'chat');
      if (!entry) return { status: 400, body: { error: '内容不能为空' } };
      return { status: 200, body: { ok: true, entry, reply: data.reply || '', stats: Object.assign({}, state.stats) } };
    }

    // 演示前归零（只清事件与共同记忆，保留在线状态）
    // 注意：不再写一条「演示数据已归零」事件 —— 那条系统日志出现在 App 界面上很粗糙，
    // 空状态由 UI 用友好文案表达。
    if (method === 'POST' && pathname === '/api/fusion/reset') {
      const now = Date.now();
      for (const key of Object.keys(PEERS)) {
        const p = state.peers[key];
        p.notes = 0; p.chats = 0; p.note = ''; p.lastSeen = key === 'kernel' ? now : p.lastSeen;
      }
      state.stats = { pings: state.stats.pings, notes: 0, chats: 0 };
      state.events = [];
      state.memory = [];
      save();
      return { status: 200, body: status() };
    }

    return null;
  }

  return { handle, status };
}

module.exports = { createFusionLink, PEERS };
