#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
make-neural-live.py —— 从 agent-display 的 index.html 派生「宥枢 · 神经网络大屏」实验版（第二画面）。
====================================================================================
主题 03 · NEURAL 神经星环（WebGL）：13 团神经元围成钟面、CHIEF 居中 —— 天然对应
「虚穹枢记忆神经网络 + 宥枢智能体」的语义，是最贴题的第二个画面。

做法（与 make-ops-live.py 同一套纪律）：
  1. 只替换 NEURAL 主题的数据常量：AG（14 团角色）/ WF（11 条工作流）/ CH（6 频道）
     → 宥枢记忆组件语义（不冒充真实数据，页面标注模拟回放）；
  2. 其它 9 款主题、外壳、水印、LICENSE 原样保留（PolyForm Noncommercial：可派生、不可去署名）；
  3. 每次替换带 count 断言（必须恰好 1 处），幂等可重复跑；
  4. 注入与 ops-live 相同的运行指标条（LIVE 真实指标优先、SIMULATED 兜底）；
  5. 输出 neural-live.html。
用法：python scripts/make-neural-live.py
"""
import io
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'display-live', 'agent-display-index.html')
OUT = os.path.join(HERE, '..', 'display-live', 'neural-live.html')

RAW = r'C:\Users\admin\Downloads\agent-display-main\agent-display-main\index.html'


def patch(text: str, old: str, new: str, tag: str) -> str:
    n = text.count(old)
    assert n == 1, f'[{tag}] 应恰好 1 处，实得 {n}'
    print(f'  [{tag}] ok')
    return text.replace(old, new)


def patch_neural(text: str, old: str, new: str, tag: str) -> str:
    """只在 NEURAL 主题（mountNeural 起）范围内替换；块内可能与其他主题重复，
    但 mountNeural 内的同一常量是唯一实例。"""
    marker = 'function mountNeural(host, SR){'
    idx = text.find(marker)
    assert idx >= 0, '[范围] 找不到 mountNeural'
    seg_end = text.find('\nfunction mountFactory', idx)
    assert seg_end > idx, '[范围] 找不到 mountFactory 边界'
    seg = text[idx:seg_end]
    n = seg.count(old)
    assert n == 1, f'[{tag}] 应在 mountNeural 内恰好 1 处，实得 {n}'
    print(f'  [{tag}] ok (mountNeural 内)')
    return text[:idx] + seg.replace(old, new) + text[seg_end:]


def main():
    if not os.path.exists(SRC):
        print('复制原始文件 …')
        with io.open(RAW, 'r', encoding='utf-8') as f:
            src = f.read()
        with io.open(SRC, 'w', encoding='utf-8') as f:
            f.write(src)
    with io.open(SRC, 'r', encoding='utf-8') as f:
        t = f.read()

    # ---------- AG：14 团角色 → 宥枢记忆神经网络组件 ----------
    ag_old = """const AG = [
  {k:'CHIEF',  zh:'总调度', role:'只拆不干，盯全局',   tag:'LLM',    col:'#f3f4f8', sp:1},
  {k:'SCOUT',  zh:'检索',   role:'读全网，找资料',     tag:'TOOL',   col:'#2fd27a', sp:.9},
  {k:'SPLIT',  zh:'拆解',   role:'把需求切成小块',     tag:'LLM',    col:'#a774ff', sp:.8},
  {k:'COPY',   zh:'文案',   role:'脚本 · 话术 · 标书', tag:'LLM',    col:'#ff4458', sp:.7},
  {k:'DESIGN', zh:'设计',   role:'封面 · 海报 · 页面', tag:'LLM',    col:'#ff5cae', sp:.9},
  {k:'CODE',   zh:'代码',   role:'页面 · 接口 · 脚本', tag:'LLM',    col:'#3b7cff', sp:1},
  {k:'TEST',   zh:'测试',   role:'跑用例，卡发版',     tag:'RULE',   col:'#25d6f0', sp:.7},
  {k:'PROOF',  zh:'审校',   role:'不过不发，打回重写', tag:'RULE',   col:'#ff9a1f', sp:.5},
  {k:'DATA',   zh:'数据',   role:'拉数 · 报表 · 归因', tag:'TOOL',   col:'#ffd23f', sp:.8},
  {k:'CUT',    zh:'剪辑',   role:'切片 · 字幕 · 节奏', tag:'TOOL',   col:'#ff7b54', sp:.9},
  {k:'ADS',    zh:'投放',   role:'小预算跑 AB',        tag:'TOOL',   col:'#b5ef3a', sp:.8},
  {k:'CARE',   zh:'客服',   role:'评论 · 私信 · 回访', tag:'LLM',    col:'#62e6c7', sp:.8},
  {k:'VAULT',  zh:'归档',   role:'打标签，进知识库',   tag:'RULE',   col:'#9aa6ff', sp:.55},
  {k:'CRAWLER',zh:'巡检蛛', role:'先读再派，满屏巡逻', tag:'PATROL', col:'#45e6f5', sp:1}
];"""
    ag_new = """const AG = [
  {k:'CHIEF',  zh:'宥枢',   role:'记忆内核 · 总调度', tag:'LLM',    col:'#f3f4f8', sp:1},
  {k:'SCOUT',  zh:'回想',   role:'记忆检索 · 唤回旧事', tag:'MEM',   col:'#2fd27a', sp:.9},
  {k:'SPLIT',  zh:'拆解',   role:'目标拆成步骤',       tag:'LLM',    col:'#a774ff', sp:.8},
  {k:'COPY',   zh:'表达',   role:'把话说清楚、动情',   tag:'LLM',    col:'#ff4458', sp:.7},
  {k:'DESIGN', zh:'图谱',   role:'可视化脑区与链接',   tag:'UI',     col:'#ff5cae', sp:.9},
  {k:'CODE',   zh:'动手',   role:'工具回路 · 执行落地', tag:'TOOL',  col:'#3b7cff', sp:1},
  {k:'TEST',   zh:'校验',   role:'核对 · 复盘 · 修正', tag:'RULE',   col:'#25d6f0', sp:.7},
  {k:'PROOF',  zh:'审校',   role:'用词是否到位',       tag:'RULE',   col:'#ff9a1f', sp:.5},
  {k:'DATA',   zh:'指标',   role:'token · 速率 · 复盘', tag:'TOOL',  col:'#ffd23f', sp:.8},
  {k:'CUT',    zh:'睡眠',   role:'回放 · 巩固 · 整理', tag:'CYCLE',  col:'#ff7b54', sp:.9},
  {k:'ADS',    zh:'心境',   role:'情绪底色 · 表达光色', tag:'FEEL',  col:'#b5ef3a', sp:.8},
  {k:'CARE',   zh:'关怀',   role:'共情 · 安抚 · 陪伴', tag:'LLM',    col:'#62e6c7', sp:.8},
  {k:'VAULT',  zh:'词库',   role:'业务词汇 · 知识库',   tag:'DB',    col:'#9aa6ff', sp:.55},
  {k:'CRAWLER',zh:'心语',   role:'念头与走神 · 巡 inner', tag:'WAKE', col:'#45e6f5', sp:1}
];"""
    t = patch_neural(t, ag_old, ag_new, 'AG → 宥枢记忆组件')

    # ---------- WF：11 条工作流 → 虚穹枢认知流程 ----------
    wf_old = """const WF = [
  {id:'W01', zh:'短视频',   ch:0, path:[1,3,9,7,10],  names:['口播短视频','产品种草短视频','教程短视频']},
  {id:'W02', zh:'落地页',   ch:2, path:[2,4,5,6,7],   names:['落地页改版','活动页上线','官网首页']},
  {id:'W03', zh:'投标文件', ch:1, path:[1,2,3,7,12],  names:['投标文件生成','技术方案标书','资质材料整理']},
  {id:'W04', zh:'周报',     ch:1, path:[8,3,7,12],    names:['周报数据汇总','月度经营复盘','客户报表']},
  {id:'W05', zh:'广告素材', ch:4, path:[4,10,8],      names:['广告素材测试','信息流素材','投放 AB 组']},
  {id:'W06', zh:'私域话术', ch:3, path:[11,3,7],      names:['私域话术更新','社群活动文案','回访话术']},
  {id:'W07', zh:'发版',     ch:2, path:[5,6,12],      names:['发版检查','接口联调','热修复']},
  {id:'W08', zh:'用户反馈', ch:5, path:[11,8,2],      names:['用户反馈聚类','差评归因','需求池整理']},
  {id:'W09', zh:'直播切片', ch:0, path:[9,7,10],      names:['直播切片','直播高光','回放剪辑']},
  {id:'W10', zh:'知识库',   ch:5, path:[1,12],        names:['知识库更新','竞品资料检索','行业报告收集']},
  {id:'W11', zh:'封面图',   ch:1, path:[4,7],         names:['封面图六版','海报设计','详情页主图']}
];"""
    wf_new = """const WF = [
  {id:'W01', zh:'记忆生长', ch:0, path:[1,3,7,8],      names:['一件新事','相似聚类','隧道生长']},
  {id:'W02', zh:'睡眠巩固', ch:4, path:[9,3,7],        names:['回放','常识总结','情绪软化']},
  {id:'W03', zh:'情绪表达', ch:1, path:[11,10,3,7],    names:['喜','怒','恐','悲','心境底色']},
  {id:'W04', zh:'共同记忆', ch:0, path:[5,12,7],       names:['留言','联动','三端同步']},
  {id:'W05', zh:'工具回路', ch:2, path:[5,6,7],        names:['列工作区','读文件','写文件']},
  {id:'W06', zh:'问答词库', ch:5, path:[12,3,7],       names:['查词汇','解释机制','用对词']},
  {id:'W07', zh:'目标推进', ch:1, path:[1,2,5,6,7],    names:['设定目标','拆待办','执行','汇报']},
  {id:'W08', zh:'自我进化', ch:3, path:[13,9,8],       names:['走神','睡前反思','活出新样子']},
  {id:'W09', zh:'睡眠周期', ch:4, path:[9,10],         names:['醒着','疲惫','入睡','回放']},
  {id:'W10', zh:'遗忘与复苏', ch:0, path:[1,13,7],     names:['淡忘','沉睡','唤醒','复燃']},
  {id:'W11', zh:'心境光色', ch:1, path:[10,3,7],       names:['平和','低落','很好','不错']}
];"""
    t = patch_neural(t, wf_old, wf_new, 'WF → 认知流程')

    # ---------- CH：6 频道 → 记忆/情绪/工具/心境/睡眠/词库 ----------
    ch_old = ("const CH = [{zh:'视频', en:'VIDEO', col:'#ff4458'}, {zh:'图文', en:'POST', col:'#ffd23f'}, {zh:'官网', en:'WEB', col:'#3b7cff'},\n"
              "            {zh:'私域', en:'PRIVATE', col:'#2fd27a'}, {zh:'广告', en:'ADS', col:'#ff5cae'}, {zh:'知识', en:'KB', col:'#9aa6ff'}];")
    ch_new = ("const CH = [{zh:'记忆', en:'MEM', col:'#ff4458'}, {zh:'情绪', en:'FEEL', col:'#ffd23f'}, {zh:'工具', en:'TOOL', col:'#3b7cff'},\n"
              "            {zh:'心境', en:'MOOD', col:'#2fd27a'}, {zh:'睡眠', en:'SLEEP', col:'#ff5cae'}, {zh:'词库', en:'KB', col:'#9aa6ff'}];")
    t = patch_neural(t, ch_old, ch_new, 'CH → 维度')

    # ---------- 顶部标注：诚实说明（改标题副行，不卸水印） ----------
    sub_old = '<div class="sub">CHIEF 拆单 · 12 个智能体接力 · CRAWLER 巡检</div>'
    sub_new = '<div class="sub">宥枢 · 记忆神经网络 · 模拟回放（真实指标稍后由右下角条注入）</div>'
    t = patch(t, sub_old, sub_new, '副标题')

    # ---------- 注入运行指标条（LIVE 真实优先 / SIMULATED 兜底） ----------
    metrics_script = '''
<script>
/* ===== 宥枢 · 运行指标条（LIVE 优先 / SIMULATED 兜底，字段与 AgentLoop 采集一致） ===== */
(function () {
  const runs = [
    {model:'deepseek-flash', steps:3, elapsedMs:15400, prompt_tokens:4210, completion_tokens:860, prompt_cache_hit_tokens:3020, prompt_cache_miss_tokens:1190},
    {model:'deepseek-flash', steps:5, elapsedMs:26800, prompt_tokens:8930, completion_tokens:1340, prompt_cache_hit_tokens:7110, prompt_cache_miss_tokens:1820},
    {model:'deepseek-flash', steps:8, elapsedMs:41200, prompt_tokens:14260, completion_tokens:2030, prompt_cache_hit_tokens:12140, prompt_cache_miss_tokens:2120},
    {model:'deepseek-flash', steps:12, elapsedMs:57400, prompt_tokens:20480, completion_tokens:2980, prompt_cache_hit_tokens:17860, prompt_cache_miss_tokens:2620},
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
    $('ym-model').textContent = r.model + ' · ' + r.steps + ' 步';
    $('ym-rate').textContent = rate.toFixed(1) + ' tok/s';
    $('ym-cache').textContent = '模拟';
    $('ym-tok').textContent = total + ' tok';
    $('ym-steps').textContent = r.steps;
    $('ym-bar-i').style.width = Math.min(100, (r.steps / 12) * 100) + '%';
    $('ym-note').textContent = 'SIMULATED METRICS';
    if (!$('ym-hist').dataset.live) { $('ym-hist').innerHTML = ''; $('ym-hist-note').textContent = '等待融合链路真实指标…'; }
  };
  const renderHist = (rates) => {
    const h = $('ym-hist'); h.dataset.live = '1'; h.innerHTML = '';
    const max = Math.max.apply(null, rates.concat([600]));
    for (const r of rates) {
      const bar = document.createElement('div');
      bar.style.cssText = 'flex:1;height:' + Math.max(3, Math.round((r / max) * 30)) + 'px;' +
        'background:linear-gradient(180deg,#7ee2a8,#3d8f76);border-radius:2px;min-width:6px;opacity:.9';
      bar.title = r.toFixed(0) + ' tok/s'; h.appendChild(bar);
    }
    $('ym-hist-note').textContent = '历史 ' + rates.length + ' 轮 · 每轮速率 (tok/s) · 真实';
  };
  const tryLive = () => {
    fetch('http://127.0.0.1:7788/api/fusion/status')
      .then((resp) => resp.json()).then((st) => {
        const mem = (st && st.memory) || []; const rates = []; let live = null;
        for (let k = mem.length - 1; k >= 0; k--) {
          const text = String(mem[k] && mem[k].text || '');
          if (text.indexOf('智能体本轮') === 0) {
            const calls = (text.match(/(\\d+) 次调用/) || [])[1] || '?';
            const tok = (text.match(/·\\s*(\\d+) tok/) || [])[1] || '?';
            const rateS = (text.match(/·\\s*([\\d.]+) tok\\/s/) || [])[1] || '0';
            const cache = (text.match(/缓存命中\\s*([^…。]*)/) || [])[1] || '—';
            rates.push(isFinite(parseFloat(rateS)) ? parseFloat(rateS) : 0);
            if (live === null) live = {calls: calls, tok: tok, rate: rateS, cache: cache.trim()};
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
      }).catch(() => {});
  };
  stepMetrics();
  setInterval(stepMetrics, 2400);
  setInterval(tryLive, 4000);
})();
</script>
</body></html>'''
    t = t.replace('</body></html>', '''
<script>%%METRICS%%</script>
</body></html>'''.replace('%%METRICS%%', '/* 宥枢指标条注入见下 */'), 1)
    # 更稳：直接在 </body></html> 前插入整段脚本
    t = t.replace('</body></html>', metrics_script, 1)
    assert '宥枢 · 运行指标' in t, '[metrics] 注入失败'
    print('  [metrics] ok')

    with io.open(OUT, 'w', encoding='utf-8') as f:
        f.write(t)
    print(f'写出 {OUT}（{os.path.getsize(OUT)} bytes）')


if __name__ == '__main__':
    main()