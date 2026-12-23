#!/usr/bin/env bash
# 节点通用预处理：swap、内核模块、sysctl、hosts、时间同步
set -euo pipefail
echo "=== 00-prep on $(hostname) ==="
swapoff -a || true
sed -i -E '/[[:space:]]swap[[:space:]]/ s/^([^#])/#\1/' /etc/fstab || true

cat > /etc/modules-load.d/k8s.conf <<'EOF'
overlay
br_netfilter
EOF
modprobe overlay
modprobe br_netfilter

cat > /etc/sysctl.d/99-kubernetes-cri.conf <<'EOF'
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sysctl --system >/dev/null

while read -r ip host; do
  grep -qE "[[:space:]]${host}([[:space:]]|$)" /etc/hosts || echo "$ip $host" >> /etc/hosts
done <<'EOF'
10.20.50.151 master151-v3
10.20.50.152 node152-v3
10.20.50.153 node153-v3
10.20.50.154 node154-v3
EOF

systemctl enable --now systemd-timesyncd >/dev/null 2>&1 || true
if systemctl is-active --quiet ufw 2>/dev/null; then ufw disable; fi
echo "OK: swap=$(free -m | awk '/Swap:/{print $2}')M ip_forward=$(sysctl -n net.ipv4.ip_forward)"
