#!/usr/bin/env bash
# 添加 Kubernetes 1.38 apt 源并安装 kubelet / kubeadm / kubectl
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
K8S_MINOR="${K8S_MINOR:-v1.38}"
echo "=== 02-kube-tools ($K8S_MINOR) on $(hostname) ==="
apt-get install -y -qq apt-transport-https ca-certificates curl gnupg >/dev/null
mkdir -p /etc/apt/keyrings
KEY_URL="https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/deb/Release.key"
# 强制 IPv4：CloudFront CDN 的 IPv6 地址在部分节点不可达
if ! curl -4 -fsSL --retry 2 --max-time 30 "$KEY_URL" | gpg --batch --yes --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg; then
  echo "direct key fetch failed, retry via proxy http://10.20.50.4:10809"
  curl -4 -fsSL --retry 2 --max-time 30 -x http://10.20.50.4:10809 "$KEY_URL" \
    | gpg --batch --yes --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
fi
chmod 0644 /etc/apt/keyrings/kubernetes-apt-keyring.gpg
cat > /etc/apt/sources.list.d/kubernetes.list <<EOF
deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/deb/ /
EOF
if ! apt-get -o Acquire::ForceIPv4=true update -qq; then
  echo "direct apt update failed, retry via proxy"
  apt-get -o Acquire::ForceIPv4=true -o Acquire::http::Proxy="http://10.20.50.4:10809" -o Acquire::https::Proxy="http://10.20.50.4:10809" update -qq
fi
apt-get install -y -qq kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl
echo "kubeadm=$(kubeadm version -o short) kubelet=$(kubelet --version)"
