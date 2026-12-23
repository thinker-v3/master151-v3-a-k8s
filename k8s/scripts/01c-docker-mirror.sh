#!/usr/bin/env bash
# Docker Hub 认证端点经代理不可达时，为 containerd 配置 docker.io 镜像加速
set -euo pipefail
MIRROR="${DOCKER_MIRROR:-https://docker.m.daocloud.io}"
mkdir -p /etc/containerd/certs.d/docker.io
cat > /etc/containerd/certs.d/docker.io/hosts.toml <<EOF
server = "https://registry-1.docker.io"

[host."$MIRROR"]
  capabilities = ["pull", "resolve"]
EOF
systemctl restart containerd
sleep 2
echo "OK: docker.io mirror=$MIRROR on $(hostname)"
systemctl is-active containerd
