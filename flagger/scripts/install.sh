#!/usr/bin/env bash
# 安装 Flagger v1.45.0（Istio provider，对接 istio-system 的 Prometheus）
set -euo pipefail
VERSION="${FLAGGER_VERSION:-1.45.0}"
ISTIO_NAMESPACE="${ISTIO_NAMESPACE:-istio-system}"
echo "=== install Flagger $VERSION on $(hostname) ==="
helm repo add flagger https://flagger.app >/dev/null 2>&1 || true
helm repo update flagger >/dev/null
helm upgrade --install flagger flagger/flagger \
  -n "$ISTIO_NAMESPACE" --version "$VERSION" \
  --set meshProvider=istio \
  --set metricsServer="http://prometheus-server.${ISTIO_NAMESPACE}.svc.cluster.local" \
  --wait --timeout 8m
kubectl -n "$ISTIO_NAMESPACE" rollout status deploy/flagger --timeout=300s
kubectl -n "$ISTIO_NAMESPACE" get pods -l app.kubernetes.io/name=flagger -o wide
echo "=== Canary CRD ==="
kubectl get crd canaries.flagger.app
