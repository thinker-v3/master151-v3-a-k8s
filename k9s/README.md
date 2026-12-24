# k9s v0.60.0（白色背景）

在 4 台节点（master151-v3、node152/153/154-v3）均安装 k9s v0.60.0，并部署纯白背景皮肤。

## 皮肤

- 生效文件：`skins/light.yaml`（k9s v0.60 新皮肤格式），部署位置每台节点 `/root/.config/k9s/skins/light.yaml`，由 `config.yaml` 的 `k9s.ui.skin: light` 启用
- 旧格式参考：`config/skin.yml`（v0.60 之前路径，仅留档）
- 效果：纯白背景 `#ffffff`、深炭灰正文 `#22252a`（非纯黑）、蓝色主题 `#2160d3`、橙色快捷键 `#c18401`、紫色标题 `#a626a4`、青色排序列 `#0184bc`、绿色就绪状态 `#067647`、光标行蓝底白字

## 使用

```bash
ssh root@10.20.50.151
k9s
```

## 安装脚本

`scripts/install.sh` 会自动下载（失败回退至代理 `http://10.20.50.4:10809`）、安装 `/usr/local/bin/k9s` 并复制白色皮肤配置。
