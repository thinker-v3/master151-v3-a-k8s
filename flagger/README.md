# Flagger

Flagger v1.45.0，使用 Istio provider，指标来自 `istio-system` 命名空间中的 Prometheus。

- 命名空间：`istio-system`
- Deployment：`flagger`
- Canary CRD：`canaries.flagger.app`

安装：

```bash
bash scripts/install.sh
kubectl -n istio-system get pods -l app.kubernetes.io/name=flagger
kubectl get crd canaries.flagger.app
```

后续可在 `tomcat-1` 命名空间创建 Canary 资源，实现基于 Istio 流量切分和 Prometheus 指标的金丝雀发布。
