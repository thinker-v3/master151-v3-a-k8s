# NFS 动态存储

NFS 服务端部署在 `10.20.50.151`，导出 `/srv/nfs/k8s`，仅允许 `10.20.50.0/24` 网段访问。

- Provisioner：`nfs-subdir-external-provisioner v4.0.2`
- 命名空间：`nfs-provisioner`
- 默认 StorageClass：`nfs-client`
- Provisioner 名称：`thinker-v3/nfs`
- 回收策略：`Delete`

安装：

```bash
bash scripts/install-nfs-server.sh
bash scripts/install-nfs-client.sh   # 四台节点分别执行
kubectl apply -f manifests/nfs-client-provisioner.yaml
kubectl get storageclass
```

Prometheus 使用该 StorageClass 持久化数据。
