#!/usr/bin/env bash
# NFS 服务端 + 客户端 + 动态供给一键安装（在 master151-v3 上执行）
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROXY="http://10.20.50.4:10809"

bash "${SCRIPT_DIR}/install-nfs-server.sh"

for ip in 10.20.50.151 10.20.50.152 10.20.50.153 10.20.50.154; do
  echo "=== nfs-common on $ip ==="
  if [ "$ip" = "10.20.50.151" ]; then
    bash "${SCRIPT_DIR}/install-nfs-client.sh"
  else
    bash -c "export http_proxy=$PROXY https_proxy=$PROXY; \
      curl -fsSL --max-time 20 -x $PROXY http://10.20.50.151:22 >/dev/null 2>&1 || true"
    # 节点免密不可用时由外部编排脚本分发；这里只做本机提示
    echo "请在 $ip 上执行 bash install-nfs-client.sh"
  fi
done

echo "=== 部署动态供给 ==="
kubectl apply -f "${SCRIPT_DIR}/../manifests/nfs-client-provisioner.yaml"
kubectl -n nfs-provisioner rollout status deploy/nfs-client-provisioner --timeout=300s
kubectl get sc
