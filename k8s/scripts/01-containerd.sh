#!/usr/bin/env bash
# 安装并配置 containerd（systemd cgroup driver + aliyun pause 镜像）
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
echo "=== 01-containerd on $(hostname) ==="
apt-get update -qq
apt-get install -y -qq containerd apt-transport-https ca-certificates curl gnupg >/dev/null

mkdir -p /etc/containerd
if [ ! -s /etc/containerd/config.toml ]; then
  containerd config default > /etc/containerd/config.toml
fi
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sed -i -E "s#sandbox = '[^']+'#sandbox = 'registry.aliyuncs.com/google_containers/pause:3.10.2'#" /etc/containerd/config.toml
sed -i -E 's#sandbox_image = "[^"]+"#sandbox_image = "registry.aliyuncs.com/google_containers/pause:3.10.2"#' /etc/containerd/config.toml

systemctl daemon-reload
systemctl enable containerd
systemctl restart containerd
sleep 2
echo "--- containerd $(ctr version | awk '/Version:/{print $2; exit}') ---"
grep -E 'SystemdCgroup|sandbox_image|sandbox =' /etc/containerd/config.toml | head -5
systemctl is-active containerd
