# Istio 1.32.2 ambient（无边车）+ Kiali 2.36.1

以 Helm 官方 Chart 安装 Istio **ambient 模式**（无 sidecar / 无边车），并配套 Prometheus 与 Kiali。

## 组件

| Chart | 版本 | 说明 |
| --- | --- | --- |
| `istio/base` | 1.32.2 | CRD 与集群角色 |
| `istio/istiod` | 1.32.2 | `--set profile=ambient` 控制面 |
| `istio/cni` | 1.32.2 | `--set profile=ambient` CNI node agent |
| `istio/ztunnel` | 1.32.2 | 节点级 ztunnel DaemonSet（替代 sidecar） |
| `prometheus-community/prometheus` | latest | Kiali 指标来源 |
| `kiali/kiali-server` | 2.36.1 | 服务网格可视化，anonymous 免登录 |

## 访问入口（NodePort）

| 服务 | 地址 | 登录 |
| --- | --- | --- |
| Kiali | `http://10.20.50.151:30081/kiali/` | anonymous 免登录 |

NodePort 30081 在 4 台节点均可达。

## ambient 模式使用

加入网格（无需重启 Pod，不注入 istio-proxy）：

```bash
kubectl label namespace <ns> istio.io/dataplane-mode=ambient
kubectl get pod -n <ns>        # 只有业务容器，无 istio-proxy 边车
```

## 镜像加速说明

`auth.docker.io` 经代理 `10.20.50.4:10809` TLS 握手失败，Istio 各 Chart 通过 `--set global.hub=docker.m.daocloud.io/istio` 直接使用加速站镜像；Prometheus 通过 `global.imageRegistry=docker.m.daocloud.io`；各节点 containerd 也配置了 `certs.d/docker.io/hosts.toml` 兜底。

## 交付文件

- `scripts/install.sh` — 一键安装/升级
- `manifests/` — 导出的 Service/Helm values 清单
- `docs/` — 安装说明
- `logs/` — 安装日志
