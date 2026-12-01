# -*- coding: utf-8 -*-
"""
Build script: turn the original "Agent 战术大屏" index.html into
"宥枢 · 三端联动实时大屏" (yishu-live.html).

Only the OPS theme is re-wired to real data from the local fusion hub.
All other 9 themes are left untouched. The original copyright header,
watermarks and LICENSE are preserved on purpose (PolyForm Noncommercial 1.0.0).

Run:  python make_live.py
"""
import io
import os

HERE = os.path.dirname(os.path.abspath(__file__))
TARGET = os.path.join(HERE, "yishu-live.html")

with io.open(TARGET, "r", encoding="utf-8") as f:
    s = f.read()
s = s.replace("\r\n", "\n")


def rep(old, new, tag):
    global s
    n = s.count(old)
    if n != 1:
        raise SystemExit("FAIL %s: expected 1 occurrence, got %d" % (tag, n))
    s = s.replace(old, new, 1)
    print("OK   %s" % tag)


# ---------------------------------------------------------------- 1. title
rep(
    "<title>Agent 战术大屏</title>",
    "<title>宥枢 · 三端联动实时大屏</title>",
    "browser title",
)

# ------------------------------------------- 2. replace the simulation engine
OLD_ENGINE = r"""let logN = 38;
const feed = [];
const VERB = {read: '读取', build: '生成', check: '核验', review: '复核'};
function log(verb, t){ feed.push({n: logN++, verb, text: `${VERB[verb]} ${t.name}`}); if (feed.length > 30) feed.shift(); }
order.slice(8, 20).forEach((i, k) => log(['read', 'build', 'check', 'review'][k % 4], tasks[i]));

function step(){
  for (const a of agents) {
    if (a.task < 0) continue;
    const t = tasks[a.task];
    t.prog = Math.min(1, t.prog + 0.03 + Math.random() * 0.08);
    if (t.prog >= 1) { t.state = 'done'; t.agent = -1; a.task = -1; log(Math.random() < 0.5 ? 'check' : 'review', t); }
  }
  for (const a of agents) {
    if (a.task >= 0 || Math.random() > 0.4) continue;
    const q = tasks.filter(t => t.state === 'queued');
    if (!q.length) break;
    const t = q[(Math.random() * q.length) | 0];
    t.state = 'run'; t.agent = a.i; t.prog = 0.02; a.task = t.i; log(Math.random() < 0.5 ? 'read' : 'build', t);
  }
  const done = tasks.filter(t => t.state === 'done');
  if (done.length > 54) for (let k = 0; k < 18; k++) { const t = done[(Math.random() * done.length) | 0]; t.state = 'queued'; t.prog = 0; }
  const w = wfs[(Math.random() * NW) | 0];
  w.q = Math.max(0.6, Math.min(0.97, w.q + (Math.random() - 0.38) * 0.05));
  w.cells[(Math.random() * 16) | 0] = Math.random();
  renderAll();
}"""

NEW_ENGINE = r"""let logN = 38;
const feed = [];
const VERB = {read: '读取', build: '生成', check: '核验', review: '复核', link: '联动', sync: '同步'};
function log(verb, t){ feed.push({n: logN++, verb, text: `${VERB[verb]} ${t.name}`}); if (feed.length > 30) feed.shift(); }

/* ===== 宥枢真实联动层（替换原模拟引擎）=====
   数据来源：本机融合中枢 http://127.0.0.1:7788/api/fusion/status
   原 tasks / agents / wfs 只留作视觉骨架（飞轮、连线、粒子照常绘制），
   但屏幕上的数字、事件流、三端卡片全部取自真实状态，不再随机生成。
   这样既保住画面，也不会出现「模拟值和真实指标混用」。 */
const FUSION = 'http://127.0.0.1:7788/api/fusion';
const LIVE = {
  ok: false, online: 0, total: 3, pings: 0, notes: 0, chats: 0,
  memory: 0, events: 0, peers: [], lastError: '', seen: new Set(),
};
function liveLog(verb, text){
  feed.push({ n: logN++, verb, text: String(text) });
  if (feed.length > 30) feed.shift();
}
async function pullFusion(){
  try {
    const r = await fetch(FUSION + '/status', { cache: 'no-store' });
    if (!r.ok) throw new Error('HTTP ' + r.status);
    const s = await r.json();
    LIVE.ok = true; LIVE.lastError = '';
    LIVE.online = Number(s.online) || 0;
    LIVE.total = Number(s.total) || 3;
    const st = s.stats || {};
    LIVE.pings = Number(st.pings) || 0;
    LIVE.notes = Number(st.notes) || 0;
    LIVE.chats = Number(st.chats) || 0;
    LIVE.memory = (s.memory || []).length;
    LIVE.events = (s.events || []).length;
    LIVE.peers = Object.keys(s.peers || {}).map(k => Object.assign({ key: k }, s.peers[k]));
    /* 浏览器标签也显示真实三端状态，答辩时一眼可确认数据源是活的 */
    document.title = `宥枢 ${LIVE.online}/${LIVE.total} · ` + LIVE.peers.map(p => p.label).join(' / ');
    /* 只把没见过的真实事件写进日志，避免每 900ms 重复刷屏 */
    const evs = (s.events || []).slice().reverse();
    for (const e of evs) {
      const id = String(e.at) + '|' + e.peer + '|' + e.text;
      if (LIVE.seen.has(id)) continue;
      LIVE.seen.add(id);
      const verb = e.kind === 'note' ? 'link' : e.kind === 'chat' ? 'sync' : 'check';
      liveLog(verb, (e.label || e.peer) + ' · ' + (e.text || '心跳'));
    }
    if (!feed.length) liveLog('check', '三端已连接 · 等待鸿蒙端发起联动');
  } catch (err) {
    LIVE.ok = false;
    LIVE.lastError = String((err && err.message) || err);
    if (!feed.length) liveLog('check', '中枢未启动 · 请先运行 start.js');
  }
  renderAll();
}
/* 原 setInterval(step, 900) 保持不变：现在每 900ms 拉一次真实状态 */
function step(){ pullFusion(); }"""

rep(OLD_ENGINE, NEW_ENGINE, "simulation engine -> real fusion hub")

# -------------------------------------- 3. badge + relabel + real code panel
OLD_DOM = r"""/* ================= 4. DOM 面板 ================= */
const themeBtn = $('#theme'), fullBtn = $('#full');
const feedEl = $('#feed'), agentsEl = $('#agents'), codeEl = $('#code');
"""

NEW_DOM = r"""/* ================= 4. DOM 面板 ================= */
const themeBtn = $('#theme'), fullBtn = $('#full');
const feedEl = $('#feed'), agentsEl = $('#agents'), codeEl = $('#code');

/* ---- 宥枢真实联动：标识、改名、执行代码换成真实链路 ---- */
try {
  const badge = document.createElement('div');
  badge.setAttribute('data-yishu-live', '');
  badge.style.cssText = 'position:absolute;z-index:60;top:12px;left:50%;transform:translateX(-50%);padding:6px 14px;border-radius:999px;background:rgba(10,11,16,.86);color:#45e6f5;border:1px solid rgba(69,230,245,.45);font:700 11px/1.4 "JetBrains Mono","Noto Sans SC",monospace;letter-spacing:.06em;pointer-events:none;white-space:nowrap';
  badge.textContent = '宥枢 · 真实联动模式 | 数据源 127.0.0.1:7788';
  SR.appendChild(badge);

  const labels = [['PEERS','在线端'],['ONLINE','在线'],['MEMORY','共同记忆'],
                  ['EVENTS','联动事件'],['PINGS','心跳'],['SOURCE','数据源']];
  SR.querySelectorAll('.top .cell.stat').forEach((cell, i) => {
    const k = cell.querySelector('.k');
    if (k && labels[i]) k.innerHTML = labels[i][0] + '<i>' + labels[i][1] + '</i>';
  });
  const h1 = SR.querySelector('.title h1');
  if (h1) h1.innerHTML = '宥枢 OPS / <span class="zh">三端联动实时看板</span>';
  const p = SR.querySelector('.title p');
  if (p && p.firstChild) p.firstChild.textContent = '鸿蒙端 → 融合中枢 → 三端共同记忆 · 真实数据 · ';
  const ns = SR.querySelector('.note .ns');
  if (ns) ns.textContent = '— 每一条都能追溯到鸿蒙端的真实操作';
  const ph = SR.querySelectorAll('.panels .ph h2');
  if (ph[0]) ph[0].innerHTML = 'FUSION EVENTS<i>联动事件流</i>';
  if (ph[3]) ph[3].innerHTML = '3 PEERS<i>三端状态</i>';
  const sp = SR.querySelectorAll('.panels .ph span');
  if (sp[0]) sp[0].textContent = 'live events';
  const pf = SR.querySelectorAll('.panels .pf');
  if (pf[3]) pf[3].textContent = 'shared memory / real fusion bus';

  /* 前三个席位换成真实端名（其余仅作视觉骨架，不再显示） */
  const realNames = ['鸿蒙应用「宥枢」', '虚穹枢内核', 'ECHO 控制台'];
  agents.forEach((a, i) => { if (realNames[i]) a.name = realNames[i]; });

  /* 执行代码面板：打出真实的融合链路调用，不再是示例 Python */
  CONFIG.codeSets = [
    {file:'fusion-status.js', agent:0, start:1, lines:[
      "// 1. 读取三端在线状态",
      "const s = await fetch(FUSION + '/status')",
      "  .then(r => r.json())",
      "console.log(s.online + ' / ' + s.total + ' 在线')",
      "peers  = Object.keys(s.peers)",
      "memory = s.memory",
      "events = s.events"]},
    {file:'fusion-note.js', agent:1, start:18, lines:[
      "// 2. 鸿蒙端写入三端共享的共同记忆",
      "await fetch(FUSION + '/note', {",
      "  method: 'POST',",
      "  headers: {'content-type':'application/json'},",
      "  body: JSON.stringify({",
      "    who: 'harmony',",
      "    text: '来自鸿蒙端的一次联动验证 · 宥枢'",
      "  })",
      "})"]},
    {file:'fusion-ping.js', agent:2, start:36, lines:[
      "// 3. ECHO 控制台心跳",
      "await fetch(FUSION + '/ping', {",
      "  method: 'POST',",
      "  body: JSON.stringify({ who: 'echo' })",
      "})",
      "render(s.peers)"]}
  ];
} catch (e) { console.warn('[yishu-live] relabel skipped:', e); }
"""

rep(OLD_DOM, NEW_DOM, "badge + relabel + real code panel")

# ------------------------------------------------ 4. real numbers on top bar
OLD_STATS = r"""function renderStats(){
  const run = running(), m = matched();
  $('#s1').innerHTML = `${run} <small>/ ${NA}</small>`;
  $('#s3').textContent = doneCount();
  $('#s4').innerHTML = `${m} <small>/ ${NW}</small>`;
  $('#s5').textContent = NW - m;
  $('#noteMain').textContent = `${m} / ${NW} 已匹配 · ${NW - m} 待复核`;
  $('#agMeta').textContent = `${NA - run} idle`;
}"""

NEW_STATS = r"""function renderStats(){
  /* 六项指标全部来自融合中枢真实读数 */
  $('#s0').textContent = LIVE.total;
  $('#s1').innerHTML = `${LIVE.online} <small>/ ${LIVE.total}</small>`;
  $('#s2').textContent = LIVE.memory;
  $('#s3').textContent = LIVE.events;
  $('#s4').textContent = LIVE.pings;
  $('#s5').textContent = LIVE.ok ? 'LIVE' : 'OFFLINE';
  $('#noteMain').textContent = LIVE.ok
    ? `三端在线 ${LIVE.online} / ${LIVE.total} · 共同记忆 ${LIVE.memory} 条 · 心跳 ${LIVE.pings} 次`
    : `中枢未连接 · ${LIVE.lastError || '请先启动 start.js'}`;
  $('#agMeta').textContent = LIVE.ok
    ? `${LIVE.online} / ${LIVE.total} 在线 · 真实数据`
    : '离线';
}"""

rep(OLD_STATS, NEW_STATS, "renderStats -> real numbers")

# --------------------------------------------- 5. agent cards -> three peers
OLD_AGENTS = r"""function renderAgents(){
  agentsEl.innerHTML = agents.map(a => {
    const t = a.task >= 0 ? tasks[a.task] : null;
    const st = t ? `${t.id} · ${t.prog < 0.35 ? 'reading' : t.prog < 0.75 ? 'working' : 'review'}` : 'idle';
    return `<li class="${t ? 'busy' : 'idle'}"><span class="n">${a.code}</span><span class="r">${a.name}</span><span class="b"><b><i style="width:${t ? Math.max(4, t.prog * 100).toFixed(0) : 0}%"></i></b><small>${st}</small></span></li>`;
  }).join('');
}"""

NEW_AGENTS = r"""function renderAgents(){
  /* 席位卡片 = 真实的三个端，而不是 12 个模拟智能体 */
  if (!LIVE.peers.length) {
    agentsEl.innerHTML = '<li class="idle"><span class="n">--</span><span class="r">等待融合中枢…</span><span class="b"><b><i style="width:0%"></i></b><small>offline</small></span></li>';
    return;
  }
  agentsEl.innerHTML = LIVE.peers.map((p, i) => {
    const on = !!p.online;
    const ago = p.secondsAgo == null ? '—'
      : p.secondsAgo < 5 ? '刚刚'
      : p.secondsAgo < 60 ? p.secondsAgo + ' 秒前'
      : Math.floor(p.secondsAgo / 60) + ' 分钟前';
    const st = on ? (p.pings || 0) + ' 次心跳 · ' + ago : '离线';
    const label = String(p.label || p.key).replace(/</g, '&lt;');
    return `<li class="${on ? 'busy' : 'idle'}"><span class="n">${pad2(i + 1)}</span><span class="r">${label}</span><span class="b"><b><i style="width:${on ? 100 : 0}%"></i></b><small>${st}</small></span></li>`;
  }).join('');
}"""

rep(OLD_AGENTS, NEW_AGENTS, "renderAgents -> three real peers")

with io.open(TARGET, "w", encoding="utf-8") as f:
    f.write(s)

print("DONE %s (%d bytes)" % (TARGET, os.path.getsize(TARGET)))
