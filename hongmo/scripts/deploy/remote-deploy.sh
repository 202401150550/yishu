#!/usr/bin/env bash
# 宥枢 ECS 部署 · 服务器端执行体（由 deploy-ecs.js 经 ssh 调用）
# 独立叠加：不碰智链跨境的 80 端口 / 系统 Node / 现有 nginx conf
set -u

echo "--- 0) 建目录 + 解包 ---"
mkdir -p /opt/yoshu
cd /opt/yoshu
tar -xzf /tmp/yoshu-kernel.tar.gz -C /opt/yoshu
rm -f /tmp/yoshu-kernel.tar.gz
echo "解包完成: $(ls | tr '\n' ' ')"

echo "--- 1) 安装独立 Node 22.17（不动系统 node20）---"
if [ ! -x /opt/yoshu/node22/bin/node ]; then
  cd /tmp
  curl -fsSL -o node22.tar.xz https://nodejs.org/dist/v22.17.0/node-v22.17.0-linux-x64.tar.xz \
    || { echo "下载 Node 失败（检查出网/镜像）"; exit 1; }
  tar -xJf node22.tar.xz -C /opt/yoshu
  mv /opt/yoshu/node-v22.17.0-linux-x64 /opt/yoshu/node22
  rm -f /tmp/node22.tar.xz
fi
/opt/yoshu/node22/bin/node -v

echo "--- 2) 环境文件 + 访问令牌 ---"
if [ ! -f /opt/yoshu/kernel.env ]; then
  TOKEN="$(openssl rand -hex 16 2>/dev/null || echo "$RANDOM$RANDOM$(date +%s)")"
  cat > /opt/yoshu/kernel.env <<EOF
ALLOW_PUBLIC=1
FUSION_TOKEN=$TOKEN
GM_HOME=/opt/yoshu/data
EOF
  chmod 600 /opt/yoshu/kernel.env
  echo "$TOKEN" > /opt/yoshu/.fusion-token
  chmod 400 /opt/yoshu/.fusion-token
fi
echo "令牌: $(cat /opt/yoshu/.fusion-token)"

echo "--- 3) systemd 守护（yoshu-kernel @ 7788）---"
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
echo "systemd state: $(systemctl is-active yoshu-kernel)"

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
if nginx -t >/dev/null 2>&1; then
  systemctl reload nginx
  echo "nginx: reloaded"
else
  echo "nginx: 配置检测失败（不重载，避免影响智链跨境）"
  nginx -t 2>&1 | tail -3
fi

echo "--- 5) 本地健康检查 ---"
sleep 1
curl -s -o /dev/null -w "api/config: HTTP %{http_code}\n" http://127.0.0.1:7788/api/config || echo "内核未响应"
TOKEN="$(cat /opt/yoshu/.fusion-token)"
curl -s "http://127.0.0.1:7788/api/fusion/status" -H "x-fusion-token: $TOKEN" | head -c 120; echo
echo "--- 部署完成。App 填地址 http://8.148.15.231:8082 + 令牌 $TOKEN ---"