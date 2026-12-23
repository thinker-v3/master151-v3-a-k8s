# Gitea

Gitea 28.5.0，单副本、SQLite 数据库，数据保存在 `node152-v3` 的 `/data/gitea`。

- 命名空间：`gitea`
- HTTP NodePort：`30085`
- Git SSH NodePort：`30086`
- 访问：<http://10.20.50.151:30085/>
- 管理员：`giteaadmin`

部署：

```bash
bash scripts/deploy.sh
```

脚本会等待 Gitea 就绪并创建管理员账号。生产环境建议改用外部 PostgreSQL、PVC 和对象存储。
