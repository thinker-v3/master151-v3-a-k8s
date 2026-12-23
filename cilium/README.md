# Cilium 1.20.6 CNI + Hubble UI

基于 Helm Chart `cilium/cilium` 1.20.6 安装，作为 `10.20.50.151–154` 集群的 CNI（podSubnet `10.244.0.0/16`），与 kubeadm 自带的 kube-proxy（iptables 模式）共存。

为兼容 Istio ambient 的链式 CNI 插件，已设置 `cni.exclusive=false` 与 `cni.customConf=true`（否则 Cilium 的文件监听会不断覆盖 `05-cilium.conflist` 中 istio-cni 的链式配置）。

## 访问入口（NodePort）

| 服务 | 地址 | 说明 |
| --- | --- | --- |
| Hubble UI | `http://10.20.50.151:31234/` | Cilium 网络流量可视化，NodePort 31234，4 节点均可达 |

## 组件

- `cilium` DaemonSet（4 个 Pod，每节点一个）
- `cilium-envoy` DaemonSet
- `cilium-operator`（1 副本）
- `hubble-relay` + `hubble-ui`（NodePort 31234）
- Prometheus metrics 已开启（`prometheus.enabled=true`、`operator.prometheus.enabled=true`）

## 交付文件

- `scripts/install.sh` — Helm 安装脚本
- `manifests/` — Helm 值文件与导出的 Service 清单
- `docs/` — 安装与访问说明
- `logs/` — 安装日志

## 重装

```bash
bash scripts/install.sh
```
