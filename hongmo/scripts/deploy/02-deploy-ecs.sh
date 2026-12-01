#!/usr/bin/env bash
# =============================================================
# 宥枢 · ECS 部署 —— 第二步：上传并一键部署（独立叠加，不动智链跨境）
# -------------------------------------------------------------
# 用法（本机 Git Bash）：
#   ECS_PASSWORD='你的 root 密码' bash scripts/deploy/02-deploy-ecs.sh
# 说明：
#   - 用 ssh/scp 以 root 登录（密码只经环境变量，不落盘）；
#   - 宥枢用「独立 Node 22 + systemd + Nginx 新端口 8082」完全并行，
#     不碰智链跨境的 80 端口 / nginx 配置 / 系统 Node；
#   - 全程可重复执行（幂等）。
# =============================================================
set -uo pipefail

HOST="${ECS_HOST:-8.148.15.231}"
USER="${ECS_USER:-root}"
PASS="${ECS_PASSWORD:-}"
PORT="${ECS_PORT:-22}"
PKG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/yoshu-kernel.tar.gz"
REMOTE_PKG="/tmp/yoshu-kernel.tar.gz"
SSHOPTS="-p $PORT -o StrictHostKeyChecking=accept-new -o ConnectTimeout=15"

if [ -z "$PASS" ]; then echo "请设 ECS_PASSWORD"; exit 1; fi
[ -f "$PKG" ] || { echo "找不到部署包: $PKG"; exit 1; }

echo "==> 上传部署包到 $HOST"
SSHPASS_OK=0
command -v sshpass >/dev/null 2>&1 && SSHPASS_OK=1

up() {
  if [ "$SSHPASS_OK" = "1" ]; then
    export SSHPASS="$PASS"
    sshpass -e scp $SSHOPTS "$PKG" "$USER@$HOST:$REMOTE_PKG"
  else
    scp $SSHOPTS "$PKG" "$USER@$HOST:$REMOTE_PKG"
  fi
}
up || { echo "上传失败"; exit 1; }

echo "==> 远程部署（解包 + Node22 + systemd + nginx8082 + 令牌）"
run_remote() {
  if [ "$SSHPASS_OK" = "1" ]; then
    export SSHPASS="$PASS"
    sshpass -e ssh $SSHOPTS "$USER@$HOST" 'bash -s'
  else
    ssh $SSHOPTS "$USER@$HOST" 'bash -s'
  fi
}

run_remote <<'REMOTE'
set -e
echo "--- 0) 建目录 ---"
mkdir -p /opt/yoshu
cd /opt/yoshu
tar -xzf /tmp/yoshu-kernel.tar.gz -C /opt/yoshu
rm -f /tmp/yoshu-kernel.tar.gz
echo "解包完成: $(ls | tr '\n' ' ')"

echo "--- 1) 安装独立 Node 22（不动系统 node20）---"
if [ ! -x /opt/yoshu/node22/bin/node ]; then
  cd /tmp
  curl -fsSL -o node22.tar.xz https://nodejs.org/dist/v22.17.0/node-v22.17.0-linux-x64.tar.xz \
    || { echo "下载 Node 失败（服务器可能无外网 curl，或需镜像）"; exit 1; }
  tar -xJf node22.tar.xz -C /opt/yoshu
  mv /opt/yoshu/node-v22.17.0-linux-x64 /opt/yoshu/node22
  rm -f /tmp/node22.tar.xz
fi
/opt/yoshu/node22/bin/node -v

echo "--- 2) 生成访问令牌 + 环境文件 ---"
if [ ! -f /opt/yoshu/kernel.env ]; then
  TOKEN="$(openssl rand -hex 16)"
  cat > /opt/yoshu/kernel.env <<EOF
ALLOW_PUBLIC=1
FUSION_TOKEN=$TOKEN
GM_HOME=/opt/yoshu/data
EOF
  chmod 600 /opt/yoshu/kernel.env
  echo "$TOKEN" > /opt/yoshu/.fusion-token
  chmod 400 /opt/yoshu/.fusion-token
fi
# 假使没装 openssl：降级随机
if [ ! -s /opt/yoshu/.fusion-token ]; then
  echo "$RANDOM$RANDOM$RANDOM$(date +%s)" > /opt/yoshu/.fusion-token
  chmod 400 /opt/yoshu/.fusion-token
fi
echo "令牌: $(cat /opt/yoshu/.fusion-token)"

echo "--- 3) systemd 单元 ---"
cat > /etc/systemd/system/yoshu-kernel.service <<'UNIT'
[Unit]
Description=Yoshu Kernel (虚穹枢记忆内核 + 融合链路, port 7788)
After=network.target

[Service]
WorkingDirectory=/opt/yoshu
EnvironmentFile=/opt/yoshu/kernel.env
ExecStart=/opt/yoshu/node22/bin/node start.js --no-open --port 7788
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable yoshu-kernel >/dev/null 2>&1 || true
systemctl restart yoshu-kernel
sleep 3
systemctl is-active yoshu-kernel

echo "--- 4) Nginx 独立 conf（8082 -> 127.0.0.1:7788，不碰智链 80）---"
cat > /etc/nginx/conf.d/yoshu.conf <<'NGINX'
server {
    listen 8082;
    server_name 8.148.15.231 _;

    client_max_body_size 2m;

    location / {
        proxy_pass http://127.0.0.1:7788;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_buffering off;
        proxy_read_timeout 300s;
    }
}
NGINX
nginx -t && systemctl reload nginx || echo "nginx 检测失败，请查配置"

echo "--- 5) 本地健康检查 ---"
sleep 1
curl -s -o /dev/null -w "api/config: HTTP %{http_code}\n" http://127.0.0.1:7788/api/config || echo "内核未响应"
curl -s http://127.0.0.1:7788/api/fusion/status -H "x-fusion-token: $(cat /opt/yoshu/.fusion-token)" | head -c 120; echo
echo "--- 部署完成。请到阿里云安全组放行 TCP 8082 入方向。 ---"
REMOTE

echo "==> 部署脚本执行完毕。若上面显示 api/config HTTP 200，则内核已在 8082 对外可访问（等安全组放行）。"