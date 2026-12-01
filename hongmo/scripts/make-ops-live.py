#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
make-ops-live.py —— 从 agent-display 的 index.html 派生「宥枢·智能体 OPS 大屏」实验版。
====================================================================================
做法（与 make_live.py 同一套纪律）：
  1. 只对 OPS 主题（01）的数据层做替换：12 个业务 Agent → 宥枢智能体的 12 步工具调用；
  2. 其它 9 款主题、外壳、水印、LICENSE 原样保留（PolyForm Noncommercial：可派生、不可去署名）；
  3. 每次替换带 count 断言（必须恰好 1 处），幂等可重复跑；
  4. 输出 ops-live.html。
用法：python scripts/make-ops-live.py
"""
import io
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'display-live', 'agent-display-index.html')
OUT = os.path.join(HERE, '..', 'display-live', 'ops-live.html')

# 从 Downloads 复制一份原始文件作为输入（不在仓库里放 1.5MB 原版）
RAW = r'C:\Users\admin\Downloads\agent-display-main\agent-display-main\index.html'


def patch(text: str, old: str, new: str, tag: str) -> str:
    n = text.count(old)
    assert n == 1, f'[{tag}] 应恰好 1 处，实得 {n}'
    print(f'  [{tag}] ok')
    return text.replace(old, new)


def main():
    if not os.path.exists(SRC):
        print('复制原始文件 …')
        with io.open(RAW, 'r', encoding='utf-8') as f:
            src = f.read()
        with io.open(SRC, 'w', encoding='utf-8') as f:
            f.write(src)
    with io.open(SRC, 'r', encoding='utf-8') as f:
        t = f.read()

    # ---------- 数据语义：12 个业务 Agent → 宥枢智能体的 12 步工具调用 ----------
    agents = ("  agents: [['01','检索'],['02','拆解'],['03','文案'],['04','设计'],['05','代码'],['06','测试'],\n"
              "           ['07','审校'],['08','数据'],['09','剪辑'],['10','投放'],['11','客服'],['12','归档']],")
    agents_new = ("  agents: [['01','workspace_list'],['02','workspace_read'],['03','workspace_write'],['04','goal_set'],['05','todo_add'],['06','todo_list'],\n"
                  "           ['07','web_fetch'],['08','skill_view'],['09','ask_user'],['10','web_search'],['11','notebook'],['12','settle']],")
    t = patch(t, agents, agents_new, 'agents->工具')

    tasks_old = ("  taskNames: ['竞品资料检索','需求拆解','短视频脚本','封面图六版','落地页改版','接口联调','合同条款审校','周报数据汇总',\n"
                 "              '投标文件生成','私域话术更新','素材归档','发版检查','用户反馈聚类','广告素材测试','知识库更新','直播切片'],")
    tasks_new = ("  taskNames: ['列出工作区','读 README','写入记录','设定目标','加入待办','盘点待办',\n"
                 "              '抓取网页','加载技能','询问用户','搜索资料','记录笔记','沉淀回访'],")
    t = patch(t, tasks_old, tasks_new, 'taskNames->任务')

    wf_old = "  workflows: ['资料检索','需求拆解','脚本生成','视觉设计','代码实现','测试验证','合规审校','数据汇总','视频剪辑','投放优化','知识归档'],"
    wf_new = "  workflows: ['感知理解','记忆检索','目标规划','工具调度','执行落地','校验回填','情绪表达','对峙凝练','判断与决策','睡眠整理','自我进化'],"
    t = patch(t, wf_old, wf_new, 'workflows->流程')

    # ---------- 顶部广告语：改为诚实标注「宥枢智能体 · 模拟回放」 ----------
    tg_old = ('<div class="tagline">CRAWLER READS · CHIEF SPLITS · AGENTS SHIP<small>示例数据 · 模拟运行 · 12 个智能体 + 1 个总调度 + 1 只巡检蛛</small></div>')
    tg_new = ('<div class="tagline">RECALL · PLAN · TOOL · SETTLE<small>宥枢智能体 · 12 步工具回路 · 模拟回放（真实指标接入前）</small></div>')
    t = patch(t, tg_old, tg_new, 'tagline')

    t1_old = '<h1>AGENT OPS / <span class="zh">调度中心</span></h1>'
    t1_new = '<h1>宥枢 OPS / <span class="zh">智能体调度</span></h1>'
    t = patch(t, t1_old, t1_new, 'OPS 标题')

    t2_old = '<p>TASKS → AGENTS → OUTPUTS · 示例数据 · <b id="clock">--</b></p>'
    t2_new = '<p>SENSE → MEMORY → TOOLS → REWARD · 宥枢 · <b id="clock">--</b></p>'
    t = patch(t, t2_old, t2_new, '副标题')

    t3_old = '<div class="ph"><h2>12 AGENTS / DISPATCH<i>调度</i></h2><span id="agMeta">0 idle</span></div>'
    t3_new = '<div class="ph"><h2>12 STEPS / TOOL LOOP<i>工具回路</i></h2><span id="agMeta">0 idle</span></div>'
    t = patch(t, t3_old, t3_new, '面板标题')

    # ---------- 右下角指标条：真实结构样本（usage 字段与 DeepSeek 一致） ----------
    panel = '''
<script>
/* ===== 宥枢 · 运行指标条（模拟回放 · 字段结构与 AgentLoop 采集一致） ===== */
(function () {
  // usage 结构与 DeepSeek / OpenAI 兼容端点一致：多轮 tool loop 的累计样本
  const runs = [
    {model:'deepseek-flash', proto:'chat', steps:3, elapsedMs:15400,
     prompt_tokens:4210, completion_tokens:860,
     prompt_cache_hit_tokens:3020, prompt_cache_miss_tokens:1190},
    {model:'deepseek-flash', proto:'chat', steps:5, elapsedMs:26800,
     prompt_tokens:8930, completion_tokens:1340,
     prompt_cache_hit_tokens:7110, prompt_cache_miss_tokens:1820},
    {model:'deepseek-flash', proto:'chat', steps:8, elapsedMs:41200,
     prompt_tokens:14260, completion_tokens:2030,
     prompt_cache_hit_tokens:12140, prompt_cache_miss_tokens:2120},
    {model:'deepseek-flash', proto:'chat', steps:12, elapsedMs:57400,
     prompt_tokens:20480, completion_tokens:2980,
     prompt_cache_hit_tokens:17860, prompt_cache_miss_tokens:2620},
  ];
  const mk = () => {
    const box = document.createElement('div');
    box.id = 'yishu-metrics';
    box.style.cssText = 'position:fixed;right:14px;bottom:14px;z-index:99999;' +
      'min-width:250px;background:rgba(8,10,16,.92);border:1px solid #3a4a5c;' +
      'border-radius:12px;padding:12px 14px;font:12px/1.5 "DIN Alternate","HarmonyOS Sans","PingFang SC",monospace;' +
      'color:#cfe3ff;box-shadow:0 6px 24px rgba(0,0,0,.5);backdrop-filter:blur(6px);';
    box.innerHTML = '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;' +
      'border-bottom:1px solid #223;padding-bottom:6px"><b style="letter-spacing:.08em">宥枢 · 运行指标</b>' +
      '<span style="color:#7ecbff;font-size:11px" id="ym-model">--</span></div>' +
      '<div style="display:grid;grid-template-columns:1fr 1fr;gap:6px 14px">' +
      '<span style="color:#8899bb">TOKEN 速率</span><b id="ym-rate" style="text-align:right;color:#ffd479">0 tok/s</b>' +
      '<span style="color:#8899bb">缓存命中率</span><b id="ym-cache" style="text-align:right;color:#7ee2a8">0%</b>' +
      '<span style="color:#8899bb">本轮消耗</span><b id="ym-tok" style="text-align:right;color:#cfe3ff">0</b>' +
      '<span style="color:#8899bb">工具步数</span><b id="ym-steps" style="text-align:right;color:#ffb3c7">0</b></div>' +
      '<div id="ym-bar" style="height:5px;background:#1a2233;border-radius:3px;margin-top:9px;overflow:hidden"><i id="ym-bar-i" style="display:block;height:100%;width:0;background:linear-gradient(90deg,#7ecbff,#ffd479);transition:width .8s ease"></i></div>' +
      '<div style="margin-top:5px;color:#667;font-size:10px;text-align:right" id="ym-note">SIMULATED METRICS · 待接 AgentLoop 采集</div>' +
      '<div style="display:flex;align-items:flex-end;gap:4px;margin-top:8px;height:34px" id="ym-hist"></div>' +
      '<div style="color:#556;font-size:10px;margin-top:2px" id="ym-hist-note"></div>';
    document.body.appendChild(box);
    return box;
  };
  const box = mk();
  const $ = (id) => document.getElementById(id);
  let i = 0;
  const stepMetrics = () => {
    const r = runs[i % runs.length]; i++;
    const total = r.prompt_tokens + r.completion_tokens;
    const rate = total / (r.elapsedMs / 1000);
    const hit = r.prompt_cache_hit_tokens, miss = r.prompt_cache_miss_tokens;
    const hitRate = hit / (hit + miss);
    $('ym-model').textContent = r.model + ' · ' + r.steps + ' 步';
    $('ym-rate').textContent = rate.toFixed(1) + ' tok/s';
    $('ym-cache').textContent = (hitRate * 100).toFixed(1) + '%';
    $('ym-tok').textContent = total + ' tok';
    $('ym-steps').textContent = r.steps;
    $('ym-bar-i').style.width = Math.min(100, (r.steps / 12) * 100) + '%';
    $('ym-note').textContent = 'SIMULATED METRICS · prompt=' + r.prompt_tokens + '·completion=' + r.completion_tokens;
    if (!$('ym-hist').dataset.live) {
      $('ym-hist').innerHTML = '';
      $('ym-hist-note').textContent = '等待融合链路真实指标…';
    }
  };

  // 历史速率迷你柱图：把每行「智能体本轮」的 tok/s 画成一根小柱（最新在右）
  const renderHist = (rates) => {
    const h = $('ym-hist');
    h.dataset.live = '1';
    h.innerHTML = '';
    const max = Math.max.apply(null, rates.concat([600]));
    for (const r of rates) {
      const bar = document.createElement('div');
      bar.style.cssText = 'flex:1;height:' + Math.max(3, Math.round((r / max) * 30)) + 'px;' +
        'background:linear-gradient(180deg,#7ee2a8,#3d8f76);border-radius:2px;opacity:.9;min-width:6px';
      bar.title = r.toFixed(0) + ' tok/s';
      h.appendChild(bar);
    }
    $('ym-hist-note').textContent = '历史 ' + rates.length + ' 轮 · 每轮速率 (tok/s) · 真实';
  };

  // ---- LIVE 模式：从融合链路读「智能体本轮」真实指标（CORS 已由 start.js 放行） ----
  let live = null; // {text, calls, tok, rate, cache, model}
  const tryLive = () => {
    fetch('http://127.0.0.1:7788/api/fusion/status')
      .then((resp) => resp.json())
      .then((st) => {
        const mem = (st && st.memory) || [];
        const rates = [];
        for (let k = mem.length - 1; k >= 0; k--) {
          const m = mem[k];
          const text = String(m && m.text || '');
          if (text.indexOf('智能体本轮') === 0) {
            // 形如：智能体本轮：2 次调用 · 2578 tok · 1278.8 tok/s · 缓存命中 —
            const calls = (text.match(/(\d+) 次调用/) || [])[1] || '?';
            const tok = (text.match(/·\s*(\d+) tok/) || [])[1] || '?';
            const rateS = (text.match(/·\s*([\d.]+) tok\/s/) || [])[1] || '0';
            const cache = (text.match(/缓存命中\s*([^…。]*)/) || [])[1] || '—';
            const rateN = parseFloat(rateS);
            rates.push(isFinite(rateN) ? rateN : 0);
            if (live === null || k === mem.length - 1) {
              live = { text: text, calls: calls, tok: tok, rate: rateS, cache: cache.trim() };
            }
          }
        }
        if (rates.length > 0) {
          rates.reverse();
          $('ym-model').textContent = '融合链路 · 真实';
          $('ym-rate').textContent = live.rate + ' tok/s';
          $('ym-cache').textContent = live.cache;
          $('ym-tok').textContent = live.tok + ' tok';
          $('ym-steps').textContent = live.calls;
          $('ym-bar-i').style.width = Math.min(100, (Number(live.calls === '?' ? 0 : live.calls) / 12) * 100) + '%';
          $('ym-note').textContent = 'LIVE · 宥枢智能体真实运行指标（经融合链路）';
          renderHist(rates);
        }
      })
      .catch(() => { /* 内核不在线：保持模拟 */ });
  };
  stepMetrics();
  setInterval(stepMetrics, 2400);
  setInterval(tryLive, 4000);
})();
</script>
</body></html>'''
    t = t.replace('</body></html>', panel, 1)
    assert '宥枢 · 运行指标' in t, '[metrics] 注入失败'
    print('  [metrics] ok')

    with io.open(OUT, 'w', encoding='utf-8') as f:
        f.write(t)
    print(f'写出 {OUT}（{os.path.getsize(OUT)} bytes）')


if __name__ == '__main__':
    main()