# Argo CD

Argo CD v3.6.7，用于 GitOps 与 CI/CD 实验。

- 命名空间：`argocd`
- HTTP NodePort：`30082`（重定向入口）
- HTTPS NodePort：`30083`
- 访问：<https://10.20.50.151:30083>
- 管理员：`admin` / `huzhaofeng1234`（bcrypt 哈希保存在 `argocd-secret` 的 `admin.password`）

安装：

```bash
bash scripts/install.sh
```

安装脚本会应用官方清单、将服务修改为 NodePort，并配置固定管理员密码。生产环境请通过 Secret 或外部身份提供方管理凭据。
