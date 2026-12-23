#!/usr/bin/env bash
# worker 从 /root/join-command.sh 读取 kubeadm join 命令
set -euo pipefail
JOIN_FILE="${JOIN_FILE:-/root/join-command.sh}"
[ -f "$JOIN_FILE" ] || { echo "缺少 $JOIN_FILE" >&2; exit 2; }
JOIN="$(cat "$JOIN_FILE")"
case "$JOIN" in
  "kubeadm join "*) ;;
  *) echo "join 命令格式错误" >&2; exit 2 ;;
esac
echo "=== 05-join-worker on $(hostname) ==="
bash -c "$JOIN"
