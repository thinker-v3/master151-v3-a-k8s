# metrics-server 安装说明

## 背景

k9s 首次启动日志报 `Fail to locate metrics-server error="No metrics api group metrics.k8s.io found on cluster"`，导致 CPU/MEM 列显示 `n/a`。

## 安装步骤

1. 从 GitHub Release 下载 v0.9.2 官方清单 `components.yaml`（保存在 `manifests/components-upstream.yaml`）。
2. 将镜像替换为 `registry.cn-hangzhou.aliyuncs.com/google_containers/metrics-server:v0.9.2`（与 131 历史环境一致，阿里云直连 5s 内拉取，避免 docker.io / registry.k8s.io 代理问题）。
3. 在容器 `args` 中增加 `--kubelet-insecure-tls`，跳过 kubeadm 自签 kubelet 证书校验。
4. `kubectl apply -f manifests/metrics-server.yaml`。

## 验证结果

`kubectl top nodes` 与 `kubectl top pods -A` 均正常出数；重启 k9s 后 CPU/MEM 列显示实时指标。详见 `logs/verify-metrics.txt`。
