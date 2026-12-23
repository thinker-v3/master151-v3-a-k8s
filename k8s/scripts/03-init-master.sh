#!/usr/bin/env bash
# 在 master151-v3 上执行 kubeadm init
set -euo pipefail
VER="$(kubeadm version -o short)"
echo "=== 03-init-master version=$VER ==="
sed "s/__K8S_VERSION__/$VER/" /root/kubeadm-config.yaml > /root/kubeadm-config.rendered.yaml
echo "[1/3] 预拉镜像"
kubeadm config images pull --config /root/kubeadm-config.rendered.yaml
echo "[2/3] kubeadm init"
kubeadm init --config /root/kubeadm-config.rendered.yaml --upload-certs 2>&1 | tee /root/kubeadm-init.log
echo "[3/3] 配置 kubectl 与 join 命令"
mkdir -p /root/.kube
cp -f /etc/kubernetes/admin.conf /root/.kube/config
chown root:root /root/.kube/config
kubeadm token create --print-join-command > /root/join-command.sh
chmod +x /root/join-command.sh
echo "JOIN: $(cat /root/join-command.sh)"
