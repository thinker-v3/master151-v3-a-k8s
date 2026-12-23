#!/usr/bin/env bash
# 安装 Cilium 1.20.6 CNI + Hubble UI（NodePort 31234）
set -euo pipefail
VERSION="${CILIUM_VERSION:-1.20.6}"
HUBBLE_UI_NODEPORT="${HUBBLE_UI_NODEPORT:-31234}"

echo "=== install Cilium $VERSION (Hubble UI NodePort $HUBBLE_UI_NODEPORT) ==="
helm repo add cilium https://helm.cilium.io/ >/dev/null 2>&1 || true
helm repo update cilium

helm upgrade --install cilium cilium/cilium \
  --version "$VERSION" \
  --namespace kube-system \
  --wait --timeout 8m \
  --set k8sServiceHost=10.20.50.151 \
  --set k8sServicePort=6443 \
  --set operator.replicas=1 \
  --set cni.exclusive=false \
  --set cni.customConf=true \
  --set hubble.enabled=true \
  --set hubble.relay.enabled=true \
  --set hubble.ui.enabled=true \
  --set hubble.ui.service.type=NodePort \
  --set hubble.ui.service.nodePort="$HUBBLE_UI_NODEPORT" \
  --set prometheus.enabled=true \
  --set operator.prometheus.enabled=true

echo "--- cilium status ---"
cilium status --wait 2>/dev/null || true
kubectl -n kube-system get pods -l 'k8s-app=cilium' -o wide
kubectl -n kube-system get svc hubble-ui
