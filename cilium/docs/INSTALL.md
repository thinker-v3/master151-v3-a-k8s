# Cilium 安装与 Hubble UI 说明

## 安装命令

```bash
helm repo add cilium https://helm.cilium.io/
helm repo update
helm upgrade --install cilium cilium/cilium --version 1.20.6 \
  --namespace kube-system --wait --timeout 8m \
  --set k8sServiceHost=10.20.50.151 \
  --set k8sServicePort=6443 \
  --set operator.replicas=1 \
  --set cni.exclusive=false \
  --set cni.customConf=true \
  --set hubble.enabled=true \
  --set hubble.relay.enabled=true \
  --set hubble.ui.enabled=true \
  --set hubble.ui.service.type=NodePort \
  --set hubble.ui.service.nodePort=31234 \
  --set prometheus.enabled=true \
  --set operator.prometheus.enabled=true
```

## 与 Istio ambient 共存的关键点

Istio ambient 的 `istio-cni-node` 会向主 CNI 配置文件 `/etc/cni/net.d/05-cilium.conflist` 追加 `istio-cni` 链式插件。Cilium 默认开启 CNI 配置文件 watcher，会覆盖该修改，导致 `istio-cni-node` 就绪探针持续 503。

- `cni.exclusive=false`：允许存在其他 CNI 配置/插件。
- `cni.customConf=true`：让 Cilium 跳过运行时 CNI 配置文件写入与监听（首次安装已由 Cilium 生成基础 `05-cilium.conflist`）。

设置后需重启 `cilium` DaemonSet 使 ConfigMap 中的 `custom-cni-conf: "true"` 生效。最终 `05-cilium.conflist` 的 `plugins` 包含 `cilium-cni` 和 `istio-cni` 两项，4 个 `istio-cni-node` Pod 均 `1/1 Running`。

## Hubble UI

- Service: `kube-system/hubble-ui`，NodePort `31234`
- 入口: `http://10.20.50.151:31234/`（任一节点 IP + 31234 均可达），免登录
