// 宥枢 ECS 部署执行器（ssh2，密码经环境变量 YOSHU_SSH_PASSWORD）
// 作用：上传 yoshu-kernel.tar.gz → 远程装独立 Node22 → systemd → Nginx 8082 → 自检
// 用法：$env:YOSHU_SSH_PASSWORD='...'; node deploy-ecs.js
const { Client } = require('ssh2');
const fs = require('fs');
const path = require('path');

const HOST = process.env.YOSHU_HOST || '8.148.15.231';
const PORT = Number(process.env.YOSHU_PORT || 22);
const USER = process.env.YOSHU_USER || 'root';
const PASS = process.env.YOSHU_SSH_PASSWORD || '';
const PKG = process.env.YOSHU_PKG || path.join(__dirname, 'yoshu-kernel.tar.gz');
const REMOTE_PKG = '/tmp/yoshu-kernel.tar.gz';

function exec(conn, cmd) {
  return new Promise((resolve, reject) => {
    conn.exec(cmd, (err, stream) => {
      if (err) return reject(err);
      let out = '';
      stream.on('close', (code) => resolve({ code, out }));
      stream.on('data', (d) => { out += d.toString(); process.stdout.write(d.toString()); });
      stream.stderr.on('data', (d) => { out += d.toString(); process.stdout.write(d.toString()); });
    });
  });
}

(async () => {
  if (!PASS) { console.error('缺少 YOSHU_SSH_PASSWORD'); process.exit(1); }
  if (!fs.existsSync(PKG)) { console.error('找不到部署包: ' + PKG); process.exit(1); }

  const conn = new Client();
  conn.on('ready', async () => {
    console.log('== SSH ready (' + USER + '@' + HOST + ') ==');

    // 1) 上传部署包（sftp）
    await new Promise((resolve, reject) => {
      conn.sftp((err, sftp) => {
        if (err) return reject(err);
        console.log('sftp 上传 ' + PKG + ' -> ' + REMOTE_PKG);
        sftp.fastPut(PKG, REMOTE_PKG, (e) => e ? reject(e) : resolve());
      });
    });
    console.log('上传完成, size=' + fs.statSync(PKG).size);

    // 2) 远程部署
    const script = fs.readFileSync(path.join(__dirname, 'remote-deploy.sh'), 'utf8');
    console.log('--- 远程部署 ---');
    const r = await exec(conn, `bash -s <<'REMOTE'\n${script}\nREMOTE`);
    console.log('--- 退出码: ' + r.code + ' ---');
    conn.end();
    process.exit(r.code || 0);
  });
  conn.on('error', (e) => { console.error('SSH 失败: ' + e.message); process.exit(1); });
  conn.connect({ host: HOST, port: PORT, username: USER, password: PASS, readyTimeout: 15000 });
})();