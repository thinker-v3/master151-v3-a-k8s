#!/usr/bin/env bash
# 安装 Istio 1.32.2 ambient（无边车模式）+ Prometheus + Kiali 2.36.1
# Kiali NodePort: 30081，访问路径 /kiali/
set -euo pipefail
ISTIO_VERSION="${ISTIO_VERSION:-1.32.2}"
KIALI_VERSION="${KIALI_VERSION:-2.36.1}"
KIALI_NODEPORT="${KIALI_NODEPORT:-30081}"
PROXY="http://10.20.50.4:10809"

echo "=== [1/5] Istio base + ambient control plane + ztunnel ($ISTIO_VERSION) ==="
helm repo add istio https://blob.istio.io/istio-release/charts >/dev/null 2>&1 || true
helm repo update istio >/dev/null

helm upgrade --install istio-base istio/base -n istio-system --create-namespace --version "$ISTIO_VERSION" --wait --timeout 15m
# auth.docker.io 经代理不可达，直接用 docker.io 镜像加速站作为 hub
IMAGE_HUB="${IMAGE_HUB:-docker.m.daocloud.io/istio}"
helm upgrade --install istiod istio/istiod -n istio-system --version "$ISTIO_VERSION" \
  --set profile=ambient --set global.hub="$IMAGE_HUB" --wait --timeout 15m
helm upgrade --install istio-cni istio/cni -n istio-system --version "$ISTIO_VERSION" \
  --set profile=ambient --set global.hub="$IMAGE_HUB" --wait --timeout 15m
helm upgrade --install ztunnel istio/ztunnel -n istio-system --version "$ISTIO_VERSION" \
  --set global.hub="$IMAGE_HUB" --wait --timeout 15m

echo "=== [2/5] Gateway API CRDs (optional) ==="
GW_URL="https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.7.0/experimental-install.yaml"
if ! curl -4 -fsSL --max-time 60 "$GW_URL" | kubectl apply --server-side -f - >/dev/null 2>&1; then
  echo "direct gateway-api CRDs failed, retry with proxy"
  curl -4 -fsSL --max-time 120 -x "$PROXY" "$GW_URL" | kubectl apply --server-side -f - || echo "WARN: Gateway API CRDs skipped"
fi

echo "=== [3/5] Prometheus (for Kiali metrics) ==="
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null 2>&1 || true
helm repo update prometheus-community >/dev/null
cat > /root/prometheus-istio-values.yaml <<'EOF'
server:
  service:
    type: ClusterIP
  persistence:
    enabled: true
    storageClass: nfs-client
    size: 2Gi
alertmanager:
  enabled: false
pushgateway:
  enabled: false
kube-state-metrics:
  enabled: false
extraScrapeConfigs: |
  - job_name: 'istio-mesh'
    kubernetes_sd_configs:
      - role: pod
    relabel_configs:
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
        action: keep
        regex: "true"
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_path]
        action: replace
        target_label: __metrics_path__
        regex: (.+)
      - source_labels: [__address__, __meta_kubernetes_pod_annotation_prometheus_io_port]
        action: replace
        regex: ([^:]+)(?::\d+)?;(\d+)
        replacement: $1:$2
        target_label: __address__
      - action: labelmap
        regex: __meta_kubernetes_pod_label_(.+)
      - source_labels: [__meta_kubernetes_namespace]
        action: replace
        target_label: kubernetes_namespace
      - source_labels: [__meta_kubernetes_pod_name]
        action: replace
        target_label: kubernetes_pod_name
EOF
helm upgrade --install prometheus prometheus-community/prometheus \
  -n istio-system -f /root/prometheus-istio-values.yaml --wait --timeout 10m

echo "=== [4/5] Kiali $KIALI_VERSION (NodePort $KIALI_NODEPORT) ==="
helm repo add kiali https://kiali.org/helm-charts/ >/dev/null 2>&1 || true
helm repo update kiali >/dev/null
helm upgrade --install kiali-server kiali/kiali-server \
  -n istio-system --version "$KIALI_VERSION" \
  --set auth.strategy=anonymous \
  --set deployment.service_type=NodePort \
  --set server.node_port="$KIALI_NODEPORT" \
  --set server.web_root=/kiali \
  --set external_services.prometheus.enabled=true \
  --set external_services.prometheus.url=http://prometheus-server.istio-system.svc.cluster.local \
  --wait --timeout 10m

echo "=== [5/5] Verify ==="
helm ls -n istio-system
kubectl -n istio-system get pods -o wide
kubectl -n istio-system get svc kiali-server
