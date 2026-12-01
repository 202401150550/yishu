#!/usr/bin/env node
/**
 * mock-llm.mjs —— 模拟 OpenAI 兼容端点的「假模型」，只用于验证宥枢·智能体的工具回路。
 *
 * 用途（不是给用户用的真模型，是开发/答辩前的链路自检）：
 *   在没有真实 API Key 时，把 App「智能体」的 Base URL 指到这里，
 *   走一遍真实请求：模型要工具 → App 执行 → 结果回填 → 模型收尾。
 *   它不认识任何内容，只按「收到几条 tool 结果」依次抛出预设的工具调用：
 *     第 0 轮 → workspace_list
 *     第 1 轮 → workspace_read README.md
 *     第 2 轮 → workspace_write notes/summary.md   （App 会在这里弹「允许/拒绝」）
 *     之后   → 一段最终文字回复
 *
 * 用法：
 *   node scripts/mock-llm.mjs [port=7799]
 * 然后在 App「智能体 → 配置」里填：
 *   Base URL = http://127.0.0.1:7799
 *   API Key  = sk-mock（随便填）
 *   模型名   = mock-agent
 * 并在电脑上把设备 7799 反向映射到本机：
 *   hdc rport tcp:7799 tcp:7799
 */
'use strict';

import http from 'node:http';

const PORT = Number(process.argv[2] || 7799);

function toolCall(id, name, argsJson) {
  return {
    id: id,
    type: 'function',
    function: { name: name, arguments: argsJson },
  };
}

const server = http.createServer((req, res) => {
  let body = '';
  req.on('data', (c) => { body += c; });
  req.on('end', () => {
    res.setHeader('Content-Type', 'application/json');
    let reqObj = {};
    try {
      reqObj = JSON.parse(body || '{}');
    } catch (e) {
      reqObj = {};
    }
    const messages = Array.isArray(reqObj.messages) ? reqObj.messages : [];
    const auth = String(req.headers.authorization || '');
    // 数一数已经回填了几条 tool 结果
    let toolResults = 0;
    const names = [];
    for (const m of messages) {
      if (m && m.role === 'tool') {
        toolResults += 1;
        names.push(String((m.content || '').slice(0, 40)));
      }
    }
    const round = toolResults;
    let message;
    if (round === 0) {
      message = { role: 'assistant', content: '', tool_calls: [toolCall('call_list', 'workspace_list', '{"path":""}')] };
    } else if (round === 1) {
      message = { role: 'assistant', content: '', tool_calls: [toolCall('call_read', 'workspace_read', '{"path":"README.md"}')] };
    } else if (round === 2) {
      message = { role: 'assistant', content: '', tool_calls: [toolCall('call_write', 'workspace_write', '{"path":"notes/summary.md","content":"# 总结\\n\\n- 已列出工作区文件\\n- 已读 README\\n- 这是 mock 写入的内容\\n"}')] };
    } else {
      message = {
        role: 'assistant',
        content: '完成。我做了三件事：1) 列出了工作区文件；2) 读了 README.md；3) 在 notes 里写了 summary.md（你批准之后）。整个工具回路是通的。',
      };
    }
    console.log(`[mock] round=${round} auth=${auth.slice(0, 20)}... toolResults=${toolResults} -> ${JSON.stringify(message).slice(0, 90)}`);
    res.end(JSON.stringify({
      id: 'mock-' + Date.now().toString(),
      object: 'chat.completion',
      created: Math.floor(Date.now() / 1000),
      model: String(reqObj.model || 'mock-agent'),
      choices: [{ index: 0, message: message, finish_reason: round >= 3 ? 'stop' : 'tool_calls' }],
    }));
  });
});

server.listen(PORT, '127.0.0.1', () => {
  console.log(`mock-llm 已启动: http://127.0.0.1:${PORT}/chat/completions`);
  console.log('设备侧记得反向映射：hdc rport tcp:' + PORT + ' tcp:' + PORT);
});