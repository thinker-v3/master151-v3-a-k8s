# k9s v0.60.0（白色背景）

在 4 台节点（master151-v3、node152/153/154-v3）均安装 k9s v0.60.0，并部署纯白背景皮肤。

## 皮肤

- 交付文件：`config/skin.yml`（基于官方 `one-light` 调整，所有背景色统一为 `#ffffff`）
- 部署位置：每台节点 `/root/.config/k9s/skin.yml`
- 效果：白色背景、深色文字（`#22252a`）、蓝色主题色（`#2160d3`）、光标行蓝底白字

## 使用

```bash
ssh root@10.20.50.151
k9s
```

## 安装脚本

`scripts/install.sh` 会自动下载（失败回退至代理 `http://10.20.50.4:10809`）、安装 `/usr/local/bin/k9s` 并复制白色皮肤配置。
