#!/usr/bin/env bash
# 部署 Gitea 28.5.0 并创建管理员账号
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MANIFEST="${SCRIPT_DIR}/../manifests/01-gitea.yaml"
ADMIN_USER="${GITEA_ADMIN_USER:-giteaadmin}"
ADMIN_PASS="${GITEA_ADMIN_PASS:-Gitea@2026}"
ADMIN_MAIL="${GITEA_ADMIN_MAIL:-giteaadmin@master151.local}"

echo "=== deploy Gitea on $(hostname) ==="
kubectl create namespace gitea --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f "$MANIFEST"
kubectl -n gitea rollout status deploy/gitea --timeout=600s

for i in $(seq 1 30); do
  if kubectl -n gitea exec deploy/gitea -- test -f /data/gitea/conf/app.ini 2>/dev/null; then break; fi
  sleep 3
done

LIST_CMD="gitea admin user list --config /data/gitea/conf/app.ini"
if kubectl -n gitea exec deploy/gitea -- su git -s /bin/sh -c "$LIST_CMD" 2>/dev/null | grep -qw "$ADMIN_USER"; then
  echo "管理员 $ADMIN_USER 已存在，跳过创建"
else
  CREATE_CMD="gitea admin user create --admin --username $ADMIN_USER --password $ADMIN_PASS --email $ADMIN_MAIL --config /data/gitea/conf/app.ini"
  kubectl -n gitea exec deploy/gitea -- su git -s /bin/sh -c "$CREATE_CMD"
  echo "管理员 $ADMIN_USER 已创建"
fi

echo "=== 验证 ==="
kubectl -n gitea get pods -o wide
kubectl -n gitea get svc gitea
curl -sI --max-time 10 http://10.20.50.151:30085/ | head -6
