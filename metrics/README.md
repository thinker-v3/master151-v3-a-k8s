# metrics-server v0.9.2

为集群提供 `metrics.k8s.io` API，使 `kubectl top nodes/pods` 与 k9s 的 CPU/MEM 列正常显示。

- 版本: **v0.9.2**（2026-12-18 发布）
- 镜像: `registry.cn-hangzhou.aliyuncs.com/google_containers/metrics-server:v0.9.2`（阿里云直连，免代理）
- 关键参数: `--kubelet-insecure-tls`（kubelet 自签证书）
- 命名空间: `kube-system`，Deployment `metrics-server`

## 安装

```bash
kubectl apply -f manifests/metrics-server.yaml
kubectl -n kube-system rollout status deployment/metrics-server
kubectl top nodes
kubectl top pods -A
```

## 交付文件

- `manifests/components-upstream.yaml` — 官方上游清单（未修改）
- `manifests/metrics-server.yaml` — 替换为阿里云镜像并加入 `--kubelet-insecure-tls` 的部署清单
- `scripts/install.sh` — 安装与验证脚本
- `logs/` — 验证输出
