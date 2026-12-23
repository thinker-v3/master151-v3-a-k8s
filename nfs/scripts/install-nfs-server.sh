#!/usr/bin/env bash
# 在存储节点 10.20.50.151 上_export_ /srv/nfs/k8s，供 K8s NFS 动态供给使用
set -euo pipefail
EXPORT_ROOT="${1:-/srv/nfs/k8s}"
ALLOW_CIDR="10.20.50.0/24"
SERVER_IP="10.20.50.151"

echo "== 1. 安装 nfs-kernel-server"
DEBIAN_FRONTEND=noninteractive apt-get install -y nfs-kernel-server nfs-common

echo "== 2. 准备导出目录"
mkdir -p "$EXPORT_ROOT"
chmod 0777 "$EXPORT_ROOT"

echo "== 3. 写 /etc/exports"
if ! grep -q "^$EXPORT_ROOT " /etc/exports 2>/dev/null; then
  cat >> /etc/exports <<EOF
# master151-v3-a-k8s NFS 存储（仅集群网段）
$EXPORT_ROOT $ALLOW_CIDR(rw,sync,no_subtree_check,no_root_squash)
EOF
fi

echo "== 4. 启动服务"
systemctl enable --now nfs-server
exportfs -ra
systemctl restart nfs-server

echo "== 5. 自检"
exportfs -v
mount -t nfs "$SERVER_IP:$EXPORT_ROOT" /mnt && echo "mount ok" && umount /mnt
echo "完成。导出目录：$SERVER_IP:$EXPORT_ROOT"
