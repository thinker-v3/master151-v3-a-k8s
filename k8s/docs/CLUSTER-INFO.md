# 集群参数与访问

## 集群参数

- 集群名: `thinker-v3`
- 控制面端点: `10.20.50.151:6443`
- Kubernetes: `v1.38.0`（最新稳定版，2026-12-24 确认）
- 容器运行时: `containerd://2.2.1`
- Pod 网段: `10.244.0.0/16`
- Service 网段: `10.96.0.0/12`
- DNS 域: `cluster.local`
- CNI: Cilium 1.20.6（详见 `../cilium/`）
- 服务网格: Istio 1.32.2 ambient / 无边车（详见 `../istio/`）

## 登录信息

| 项目 | 值 |
| --- | --- |
| SSH 用户 | `root` |
| SSH 密码 | `remanco` |
| 主机 | `10.20.50.151` ~ `10.20.50.154` |
| master | `10.20.50.151` (`master151-v3`) |
| kubectl | 在 `master151-v3` 上直接执行；或 `ssh root@10.20.50.151 kubectl ...` |
| kubeconfig | `/etc/kubernetes/admin.conf`（不入库） |

## 常用命令

```bash
ssh root@10.20.50.151
kubectl get nodes -o wide
kubectl get pods -A
k9s                       # 白色背景皮肤
cilium status             # 需先安装 cilium CLI；或 kubectl -n kube-system get pods -l k8s-app=cilium
```
