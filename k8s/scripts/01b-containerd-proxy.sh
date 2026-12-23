#!/usr/bin/env bash
# 镜像拉不动时为 containerd 配置 HTTP/HTTPS 代理 10.20.50.4:10809
set -euo pipefail
PROXY="${PROXY:-http://10.20.50.4:10809}"
mkdir -p /etc/systemd/system/containerd.service.d
cat > /etc/systemd/system/containerd.service.d/proxy.conf <<EOF
[Service]
Environment="HTTP_PROXY=$PROXY"
Environment="HTTPS_PROXY=$PROXY"
Environment="NO_PROXY=localhost,127.0.0.1,10.20.50.0/24,10.96.0.0/12,.svc,.cluster.local,registry.aliyuncs.com"
EOF
systemctl daemon-reload
systemctl restart containerd
sleep 2
echo "OK: containerd proxy=$PROXY"
systemctl is-active containerd
