#!/usr/bin/env bash
# =============================================================
# 宥枢 · ECS 部署 —— 第一步：只读探测（不动服务器任何东西）
# -------------------------------------------------------------
# 用法（Git Bash 或 WSL 终端里运行）：
#   1) 先改下面 SSH_* 两个变量（或用环境变量覆盖）
#   2) bash scripts/deploy/01-probe-ecs.sh
# 运行时会提示输入 root 密码（仅本次 ssh/scp 使用，不落盘、不进聊天）
# =============================================================
set -uo pipefail

SSH_HOST="${ECS_HOST:-8.148.15.231}"
SSH_USER="${ECS_USER:-root}"
SSH_PORT="${ECS_PORT:-22}"

echo "==> 探测 $SSH_USER@$SSH_HOST (端口 $SSH_PORT)"
echo "    （提示输入密码时，输入 root 密码后回车）"

ssh -p "$SSH_PORT" -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 "$SSH_USER@$SSH_HOST" 'bash -s' <<'REMOTE'
echo "--- 系统与 Node ---"
cat /etc/os-release | head -2
node -v 2>/dev/null || echo "node: 未安装"
npm -v 2>/dev/null || echo "npm: 未安装"
which openssl tar gzip 2>/dev/null

echo "--- 80 端口占用（谁在托管现有站点）---"
ss -tlnp | grep -E ':80|:443' || echo "(80/443 无监听？)"
ps -ef | grep -iE 'nginx|httpd|caddy' | grep -v grep | head -5 || echo "无 nginx/httpd/caddy 进程"

echo "--- Nginx 配置结构（若有）---"
if [ -d /etc/nginx ]; then
  ls /etc/nginx/conf.d/ /etc/nginx/sites-enabled/ 2>/dev/null
  echo "--- 现有 server_name / location 概览 ---"
  grep -rEn 'server_name|proxy_pass|listen ' /etc/nginx/conf.d /etc/nginx/sites-enabled 2>/dev/null | head -40
else
  echo "无 /etc/nginx 目录"
fi

echo "--- 目录可用性 ---"
ls -ld /opt 2>/dev/null || echo "/opt 不存在"
df -h / | tail -1

echo "--- 宥枢是否已部署过 ---"
ls -la /opt/yoshu 2>/dev/null && echo "(发现 /opt/yoshu，可能已部署)" || echo "(/opt/yoshu 不存在，干净)"
REMOTE

echo "==> 探测完成。把以上输出发给我，我据此定 Nginx 叠加方式（保证不动智链跨境）。"