#!/usr/bin/env node
/**
 * echo-llm.mjs —— 把收到的请求头打印出来（诊断 App 实际发送的 Authorization）。
 * 用法：node scripts/echo-llm.mjs [port=7799]
 */
import http from 'node:http';

const PORT = Number(process.argv[2] || 7799);

const server = http.createServer((req, res) => {
  let body = '';
  req.on('data', (c) => { body += c; });
  req.on('end', () => {
    console.log('=== 收到请求 ===');
    console.log('URL   :', req.method, req.url);
    console.log('AUTH  :', req.headers.authorization || '(无)');
    console.log('UA    :', req.headers['user-agent'] || '(无)');
    console.log('BODY  :', body.slice(0, 200));
    console.log('==================');
    res.setHeader('Content-Type', 'application/json');
    // 故意返回 401，让 App 把这次请求完整走完（我们只关心出站头）
    res.statusCode = 401;
    res.end(JSON.stringify({ error: { message: 'echo-llm 故意 401，用于诊断出站 Authorization 头' } }));
  });
});

server.listen(PORT, '127.0.0.1', () => {
  console.log('echo-llm 已启动，等待 App 请求: http://127.0.0.1:' + PORT + '/chat/completions');
});