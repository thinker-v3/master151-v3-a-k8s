#!/usr/bin/env bash
# 在每个 K8s 节点安装 nfs-common（否则 Pod 挂载 NFS 报 wrong fs type）
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get install -y nfs-common
echo "OK: nfs-common on $(hostname)"
