#!/usr/bin/env bash
# 集群验证：节点、系统 Pod、测试工作负载
set -uo pipefail
echo "=== 06-verify on $(hostname) ==="
kubectl version 2>/dev/null | head -5
echo "--- nodes ---"
kubectl get nodes -o wide
echo "--- pods ---"
kubectl get pods -A -o wide
echo "--- cluster info ---"
kubectl cluster-info
