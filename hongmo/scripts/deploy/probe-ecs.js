// 宥枢 ECS 只读探测（不修改服务器任何东西）
// 密码从环境变量 YOSHU_SSH_PASSWORD 传入，进程只在本机内存中用一次，不落盘
const { Client } = require('ssh2');

const HOST = process.env.YOSHU_HOST || '8.148.15.231';
const PORT = Number(process.env.YOSHU_PORT || 22);
const USER = process.env.YOSHU_USER || 'liu';
const PASS = process.env.YOSHU_SSH_PASSWORD || '';

function run(conn, cmd) {
  return new Promise((resolve, reject) => {
    conn.exec(cmd, (err, stream) => {
      if (err) return reject(err);
      let out = '';
      stream.on('close', (code) => resolve({ code, out }));
      stream.on('data', (d) => { out += d.toString(); });
      stream.stderr.on('data', (d) => { out += d.toString(); });
    });
  });
}

(async () => {
  const conn = new Client();
  conn.on('ready', async () => {
    console.log('== SSH 连接成功 ==');
    const who = await run(conn, 'whoami; id; uname -a | head -1; cat /etc/os-release | head -2');
    console.log('-- whoami/id/系统 --\n' + who.out.trim());

    const node = await run(conn, 'node -v 2>/dev/null; npm -v 2>/dev/null; which node npm openssl tar gzip 2>/dev/null; echo done');
    console.log('-- node/npm/tools --\n' + node.out.trim());

    const sudo = await run(conn, 'echo "" | sudo -S -p "" whoami 2>&1 | tail -1');
    console.log('-- sudo 可用性 --\n' + sudo.out.trim());

    const ports = await run(conn, "ss -tlnp 2>/dev/null | grep -E ':80|:443|:7788' || echo '(80/443/7788 无监听)'");
    console.log('-- 端口监听 --\n' + ports.out.trim());

    const nginx = await run(conn, 'ls /etc/nginx/conf.d /etc/nginx/sites-enabled 2>/dev/null; grep -rEn "server_name|proxy_pass|listen " /etc/nginx/conf.d /etc/nginx/sites-enabled 2>/dev/null | head -40 || echo "(无 nginx 配置)"');
    console.log('-- nginx 配置 --\n' + nginx.out.trim());

    const optYoshu = await run(conn, 'ls -la /opt/yoshu 2>/dev/null && echo "(已存在 yoshu 目录)" || echo "(/opt/yoshu 不存在)"; df -h / | tail -1');
    console.log('-- /opt/yoshu 与磁盘 --\n' + optYoshu.out.trim());

    conn.end();
    process.exit(0);
  });
  conn.on('error', (e) => { console.error('SSH 失败: ' + e.message); process.exit(1); });
  conn.connect({ host: HOST, port: PORT, username: USER, password: PASS, readyTimeout: 15000 });
})();