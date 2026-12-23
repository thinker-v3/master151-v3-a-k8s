# thinker-v3 / master151-v3-a-k8s

`10.20.50.151` ~ `10.20.50.154` 四节点 Kubernetes 集群交付仓库。

| 目录 | 内容 |
| --- | --- |
| `k8s/` | Kubernetes 集群安装脚本、配置、文档与验证记录 |
| `k9s/` | k9s 安装与白色背景主题配置 |
| `cilium/` | Cilium CNI 安装与 NodePort 暴露 |
| `istio/` | Istio ambient（无边车）+ Prometheus + Kiali |
| `metrics/` | metrics-server 与 `kubectl top` |
| `nfs/` | NFS 服务端、客户端与默认动态 StorageClass |
| `argocd/` | Argo CD GitOps 控制器 |
| `flagger/` | Flagger 金丝雀发布控制器 |
| `gitea/` | Gitea 代码仓库 |

## 访问入口

| 服务 | 地址 |
| --- | --- |
| Kiali | <http://10.20.50.151:30081/kiali/> |
| Argo CD | <https://10.20.50.151:30083> |
| Gitea | <http://10.20.50.151:30085/> |

- Gitee: https://gitee.com/thinker-v3/master151-v3-a-k8s
- GitHub: https://github.com/thinker-v3/master151-v3-a-k8s
- Tomcat-1 实验仓库：https://gitee.com/thinker-v3/master151-v3-a-tomcat-1
