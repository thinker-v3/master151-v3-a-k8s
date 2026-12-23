#!/usr/bin/env bash
# 安装 metrics-server v0.9.2（阿里云镜像 + --kubelet-insecure-tls）
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MANIFEST="${SCRIPT_DIR}/../manifests/metrics-server.yaml"
[ -f "$MANIFEST" ] || MANIFEST="/root/metrics-server.yaml"

echo "=== install metrics-server on $(hostname) ==="
kubectl apply -f "$MANIFEST"
kubectl -n kube-system rollout status deployment/metrics-server --timeout=180s
echo "--- pods ---"
kubectl -n kube-system get pods -l k8s-app=metrics-server -o wide
echo "--- top nodes ---"
sleep 15
kubectl top nodes
echo "--- top pods ---"
kubectl top pods -A | head -20
