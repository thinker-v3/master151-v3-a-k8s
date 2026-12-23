# Kubernetes 1.38.0 集群交付（10.20.50.151–154）

4 节点 Kubernetes 集群：1 个控制面 + 3 个 worker，containerd 2.2.1（systemd cgroup），Cilium 1.20.6 CNI。

| 节点 | 角色 | IP | 系统 / 内核 |
| --- | --- | --- | --- |
| master151-v3 | control-plane | 10.20.50.151 | Ubuntu 24.04.3 / 6.8.0-163-generic |
| node152-v3 | worker | 10.20.50.152 | Ubuntu 24.04.3 / 6.8.0-163-generic |
| node153-v3 | worker | 10.20.50.153 | Ubuntu 24.04.3 / 6.8.0-163-generic |
| node154-v3 | worker | 10.20.50.154 | Ubuntu 24.04.3 / 6.8.0-163-generic |

- Kubernetes: **v1.38.0**（`https://dl.k8s.io/release/stable.txt` 当前最新稳定版）
- 容器运行时: containerd **2.2.1**，systemd cgroup driver
- CNI: **Cilium 1.20.6**（见 `../cilium/`），podSubnet `10.244.0.0/16`
- serviceSubnet: `10.96.0.0/12`，kube-proxy 模式: iptables
- 控制面镜像源: `registry.aliyuncs.com/google_containers`
- 代理: `http://10.20.50.4:10809`（containerd systemd drop-in，NODE_PROXY 覆盖内网与阿里云镜像源）
- Docker Hub 加速: `https://docker.m.daocloud.io`（containerd `certs.d/docker.io/hosts.toml`，因 auth.docker.io 经代理 EOF）

## 目录

- `scripts/` — 分阶段安装脚本（00-prep、01-containerd、01b-proxy、01c-docker-mirror、02-kube-tools、03-init-master、05-join-worker、06-verify）
- `configs/` — kubeadm 配置模板、containerd 代理配置
- `docs/INSTALL.md` — 安装步骤与问题处理记录
- `docs/CLUSTER-INFO.md` — 集群参数与访问方式

## 登录

```bash
ssh root@10.20.50.151        # 密码 remanco（4 台节点通用）
kubectl get nodes            # 在 master151-v3 上执行
k9s                          # 白色背景皮肤已部署到所有节点 ~/.config/k9s/skin.yml
```

管理员 kubeconfig 位于 `10.20.50.151:/etc/kubernetes/admin.conf`，不入库。

## 重新部署

```bash
# 在具备 4 台节点 root SSH 登录的机器上，对每台节点依次执行：
bash scripts/00-prep.sh
bash scripts/01-containerd.sh
bash scripts/01b-containerd-proxy.sh
bash scripts/01c-docker-mirror.sh
bash scripts/02-kube-tools.sh
# master151-v3:
bash scripts/03-init-master.sh
# 先将 kubeadm-config.yaml 复制到 master 的 /root/kubeadm-config.yaml
# 再将 master 上生成的 /root/join-command.sh 分发到 3 台 worker：
bash scripts/05-join-worker.sh
# 之后安装 Cilium（../cilium/scripts/install.sh），再执行：
bash scripts/06-verify.sh
```
