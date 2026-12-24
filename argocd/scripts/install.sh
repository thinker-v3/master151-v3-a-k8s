#!/usr/bin/env bash
# 安装 Argo CD v3.6.7 + NodePort 30082/30083 + 固定 admin 密码
set -euo pipefail
VERSION="${ARGOCD_VERSION:-v3.6.7}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MANIFEST="${SCRIPT_DIR}/../manifests/argocd-${VERSION}.yaml"
PATCH="${SCRIPT_DIR}/../manifests/argocd-patch-nodeport.yaml"
ADMIN_PASS_HASH="${ADMIN_PASS_HASH:-\$2a\$10\$zKTyeJyi.ln8wJyLtGAV/OF1u8iWn/qOxKgP5IJN.wfJMOyHu2PWa}"
PROXY="http://10.20.50.4:10809"

echo "=== install Argo CD $VERSION on $(hostname) ==="
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply --server-side -n argocd -f "$MANIFEST"
kubectl apply -n argocd -f "$PATCH"

# 固定管理员密码 huzhaofeng1234（bcrypt 哈希写入 argocd-secret）
kubectl -n argocd patch secret argocd-secret \
  --type=merge -p "{\"stringData\":{\"admin.password\":\"${ADMIN_PASS_HASH}\",\"admin.passwordMtime\":\"$(date -u +%FT%TZ)\"}}"
kubectl -n argocd rollout restart deploy/argocd-server
kubectl -n argocd rollout status deploy/argocd-server --timeout=180s

echo "=== 等待组件 ==="
for d in argocd-server argocd-repo-server argocd-redis argocd-applicationset-controller argocd-dex-server argocd-notifications-controller; do
  kubectl -n argocd rollout status deploy/"$d" --timeout=300s
done
kubectl -n argocd rollout status sts/argocd-application-controller --timeout=300s

echo "=== 安装 argocd CLI ==="
if ! command -v argocd >/dev/null 2>&1; then
  URL="https://github.com/argoproj/argo-cd/releases/download/${VERSION}/argocd-linux-amd64"
  # GitHub release 直连在本环境不稳定，优先走代理。
  curl -4 -fL --retry 2 --max-time 180 -x "$PROXY" "$URL" -o /tmp/argocd-cli
  install -m 0755 /tmp/argocd-cli /usr/local/bin/argocd
  rm -f /tmp/argocd-cli
fi
argocd version --client --short

echo "=== 验证 ==="
kubectl -n argocd get pods -o wide
kubectl -n argocd get svc argocd-server
argocd login 10.20.50.151:30083 --insecure --grpc-web --username admin --password huzhaofeng1234
