#!/usr/bin/env node
/**
 * proxy-llm.mjs —— 转发代理：把 App 发来的请求原样转发到真实端点，打印真实响应。
 * 用于诊断「App 直连 tokenrhythm 401」问题：到底是 App 请求的问题还是端点的问题。
 * 用法：node scripts/proxy-llm.mjs [listenPort=7801] [upstream=https://tokenrhythm.studio/v1]
 */
import http from 'node:http';
import https from 'node:https';

const PORT = Number(process.argv[2] || 7801);
const UPSTREAM = process.argv[3] || 'https://tokenrhythm.studio/v1';

function forward(req, body) {
  const url = new URL(UPSTREAM + req.url);
  return new Promise((resolve) => {
    const lib = url.protocol === 'https:' ? https : http;
    const headers = { ...req.headers, host: url.host, connection: 'close' };
    const preq = lib.request(url, { method: req.method, headers }, (pres) => {
      let data = '';
      pres.on('data', (c) => { data += c; });
      pres.on('end', () => resolve({ status: pres.statusCode, headers: pres.headers, body: data }));
    });
    preq.on('error', (e) => resolve({ status: 0, headers: {}, body: 'PROXY_ERR: ' + e.message }));
    preq.write(body);
    preq.end();
  });
}

const server = http.createServer((req, res) => {
  let body = '';
  req.on('data', (c) => { body += c; });
  req.on('end', async () => {
    const started = Date.now();
    const r = await forward(req, body);
    const ms = Date.now() - started;
    console.log(`[proxy] ${req.method} ${req.url} -> upstream ${r.status} in ${ms}ms`);
    console.log(`  AUTH : ${req.headers.authorization ? req.headers.authorization.slice(0, 30) + '...(' + req.headers.authorization.length + ')' : '(无)'}`);
    console.log(`  BODY : ${body.slice(0, 120).replace(/\n/g, '\\n')}...`);
    console.log(`  UP   : ${String(r.body).slice(0, 300).replace(/\n/g, '\\n')}`);
    console.log('  ----');
    res.writeHead(r.status, { 'Content-Type': 'application/json' });
    res.end(r.body || JSON.stringify({ error: { message: 'proxy empty upstream' } }));
  });
});

server.listen(PORT, '127.0.0.1', () => {
  console.log(`proxy-llm 已启动: http://127.0.0.1:${PORT} -> ${UPSTREAM}`);
});