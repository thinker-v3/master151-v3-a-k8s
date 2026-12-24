# k9s v0.60.0（白色背景）

在 4 台节点（master151-v3、node152/153/154-v3）均安装 k9s v0.60.0，并部署纯白背景皮肤。

## 皮肤

- 生效文件：`skins/light.yaml`（k9s v0.60 新皮肤格式），部署位置每台节点 `/root/.config/k9s/skins/light.yaml`，由 `config.yaml` 的 `k9s.ui.skin: light` 启用
- 旧格式参考：`config/skin.yml`（v0.60 之前路径，仅留档）
- 效果：纯白背景 `#ffffff` 不变；字体全部使用标准 ANSI 彩色名（正文/标题/信息 `blue`、快捷键/面包屑高亮 `magenta`、错误/YAML key `red`、就绪状态 `green`），16 色 / 256 色 / 真彩终端均可显示彩色，避免 `#RRGGBB` 在部分终端降级为默认黑字；蓝底高亮行配黑字保证对比度

## 使用

```bash
ssh root@10.20.50.151
k9s
```

## 安装脚本

`scripts/install.sh` 会自动下载（失败回退至代理 `http://10.20.50.4:10809`）、安装 `/usr/local/bin/k9s` 并复制白色皮肤配置。

## 终端颜色兼容

网页终端常不解析 24 位真彩序列（`38;2;R;G;B`），导致 k9s 前景色退化为默认黑字。安装脚本会把二进制移到 `/usr/local/bin/k9s.bin`，并创建 `/usr/local/bin/k9s` wrapper 强制 `TERM=xterm` + `unset COLORTERM`，使 k9s 输出最通用的标准 ANSI 16 色序列（蓝字 `34` + 白底 `47`），同时在 `/root/.bashrc` 中做同样设置。安装或更新皮肤后需退出并重新运行 `k9s` 才会生效。
