#!/bin/bash

set -e

echo "🚀 初始化 Debian 11 系统中..."

# ----------------------------
# 基础设置与软件安装
# ----------------------------
echo "🔧 更新系统 & 安装必要软件..."
apt update && apt -y upgrade
apt install -y curl wget ufw git unzip htop vim socat gnupg2 lsb-release \
  ca-certificates apt-transport-https software-properties-common debian-keyring debian-archive-keyring

# ----------------------------
# 添加 Swap（2GB）
# ----------------------------
echo "🧠 添加 2GB Swap..."
SWAP_FILE="/swapfile"
if [ ! -f "$SWAP_FILE" ]; then
  fallocate -l 2G $SWAP_FILE || dd if=/dev/zero of=$SWAP_FILE bs=1M count=2048
  chmod 600 $SWAP_FILE
  mkswap $SWAP_FILE
  swapon $SWAP_FILE
  echo "$SWAP_FILE none swap sw 0 0" >> /etc/fstab
  echo "✅ Swap 创建成功"
else
  echo "⚠️ Swap 已存在，跳过创建"
fi

# ----------------------------
# 开启防火墙 UFW
# ----------------------------
echo "🛡️ 设置防火墙规则..."
ufw allow OpenSSH
ufw allow 80
ufw allow 443
ufw --force enable
echo "✅ 防火墙已启用"

# ----------------------------
# 安装 Caddy（使用 signed-by 修复 GPG 错误）
# ----------------------------
echo "🌐 安装 Caddy Web Server..."
mkdir -p /etc/apt/keyrings
curl -fsSL https://dl.cloudsmith.io/public/caddy/stable/gpg.key \
  | gpg --dearmor -o /etc/apt/keyrings/caddy.gpg

chmod o+r /etc/apt/keyrings/caddy.gpg

echo "deb [signed-by=/etc/apt/keyrings/caddy.gpg] https://dl.cloudsmith.io/public/caddy/stable/deb/debian any-version main" \
  > /etc/apt/sources.list.d/caddy.list

apt update
apt install -y caddy
echo "✅ Caddy 安装完成"

# ----------------------------
# 启用 BBR（可选）
# ----------------------------
echo "📶 启用 TCP BBR 加速..."
if ! sysctl net.ipv4.tcp_congestion_control | grep -q bbr; then
  echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
  echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
  sysctl -p
  echo "✅ BBR 已启用"
else
  echo "⚠️ BBR 已启用，跳过"
fi

# ----------------------------
# 完成提示
# ----------------------------
echo -e "\n✅ 系统初始化完成，请手动添加你的 Caddyfile 配置并重启 Caddy 服务"
echo "📂 配置路径：/etc/caddy/Caddyfile"
echo "🔄 重启命令：systemctl restart caddy"
