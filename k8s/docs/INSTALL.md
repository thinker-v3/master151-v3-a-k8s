# 安装记录与关键问题处理

## 安装顺序

1. `00-prep.sh`：关闭 swap、加载 `overlay`/`br_netfilter`、写入 sysctl（ip_forward=1、bridge-nf-call-iptables=1）、写入 4 节点 `/etc/hosts`、启用 systemd-timesyncd、关闭 ufw。
2. `01-containerd.sh`：安装 Ubuntu 24.04 自带 containerd 2.2.1，开启 `SystemdCgroup = true`，sandbox 指向 `registry.aliyuncs.com/google_containers/pause:3.10.2`。
3. `01b-containerd-proxy.sh`：为 containerd 服务注入 `HTTP_PROXY`/`HTTPS_PROXY=http://10.20.50.4:10809`，`NO_PROXY` 包含 `10.20.50.0/24`、`.svc`、`.cluster.local`、`registry.aliyuncs.com`。
4. `01c-docker-mirror.sh`：为 `docker.io` 配置 containerd hosts.toml 镜像 `https://docker.m.daocloud.io`（见下方踩坑）。
5. `02-kube-tools.sh`：添加 `https://pkgs.k8s.io/core:/stable:/v1.38/deb/` 源，安装 kubelet/kubeadm/kubectl 1.38.0 并 `apt-mark hold`。
6. `03-init-master.sh`：在 151 上用 `configs/kubeadm-config.yaml` 执行 `kubeadm config images pull` + `kubeadm init --upload-certs`，配置 `/root/.kube/config` 并生成 `/root/join-command.sh`。
7. 安装 Cilium（`../cilium/scripts/install.sh`，带 Hubble UI NodePort 31234）。
8. `05-join-worker.sh`：152/153/154 加入集群。
9. `06-verify.sh`：节点、Pod、网络验证。

## 关键问题处理

### 1. pkgs.k8s.io CDN 的 IPv6 不可达

152/153 解析 `prod-cdn.packages.k8s.io` 只返回 CloudFront IPv6 地址，直连超时。
处理：`02-kube-tools.sh` 中对 `curl` 加 `-4`、对 `apt-get` 加 `-o Acquire::ForceIPv4=true`，并保留代理回退。

### 2. gpg --dearmor 覆盖已有文件时卡住

失败重试时 `/etc/apt/keyrings/kubernetes-apt-keyring.gpg` 已存在，`gpg` 在非交互终端尝试读 `/dev/tty` 报 `cannot open '/dev/tty'`。
处理：加 `--batch --yes`。

### 3. Docker Hub 认证端点经代理 EOF

`auth.docker.io` 经 `10.20.50.4:10809` CONNECT 后 TLS 握手失败，导致 `docker.io/istio/pilot` 等镜像 `ImagePullBackOff`，而 `registry-1.docker.io` 与 `docker.m.daocloud.io` 可达。
处理：在所有节点创建 `/etc/containerd/certs.d/docker.io/hosts.toml`，将 `docker.io` 的 pull/resolve 指向 `https://docker.m.daocloud.io`，containerd 2.2 的 `config_path` 已包含 `/etc/containerd/certs.d`。

### 4. 单控制面 taint

Cilium 初装时只有 151 一个节点，control-plane 污点导致 hubble-relay/hubble-ui 处于 Pending；worker 加入后自动调度到 worker 并 Running，无需额外容忍。
