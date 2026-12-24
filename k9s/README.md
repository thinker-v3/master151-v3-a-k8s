# k9s v0.60.0（纯白背景 + 蓝色字体）

在 4 台节点（master151-v3、node152/153/154-v3）均卸载重装 k9s v0.60.0：**纯白背景（#ffffff）+ 蓝色字体**，背景不动。

## 关键：为什么之前一直是灰色背景

用户网页终端的 ANSI 调色板里：
- ANSI `47`（white / 普通白）= 灰色 `#c0c0c0` ← 之前一直用这个，所以背景发灰
- ANSI `107`（bright white / 亮白）= 纯白 `#ffffff` ← 正确语义
- ANSI `34`（blue）= 蓝色 `#0000ff`

因此最终版在 PTY 输出层把所有背景强制改写为 `107`、所有前景强制改写为 `34`；皮肤文件 `skins/light.yaml` 也全设为蓝字白底，二者一致。

## 文件与部署

- `skins/light.yaml` → `/root/.config/k9s/skins/light.yaml`，由 `config.yaml` 的 `k9s.ui.skin: light` 启用
- `scripts/k9s-filter.py` → `/usr/local/lib/k9s/k9s-filter.py`，由 `/usr/local/bin/k9s` wrapper（原二进制 `/usr/local/bin/k9s.bin`）拉起，强制 `TERM=xterm`、`unset COLORTERM`
- `/root/.bashrc` 同步 `export TERM=xterm`、`unset COLORTERM`
- 过滤器 v3：每条 SGR 序列末尾统一追加 `34;107`，忽略 dim(`2`) 与 reverse(`7`)，丢弃 24 位真彩与 256 色序列，彻底杜绝灰底、蓝底、黑字、杂色字

## 使用与重装

```bash
ssh root@10.20.50.151
k9s
```

更新后需 **退出当前 k9s 进程** 再重新输入 `k9s`。

`scripts/install.sh` 每次执行都是干净卸载重装：结束旧进程、删除 `/usr/local/bin/k9s`、`k9s.bin`、`/usr/local/lib/k9s`、`/root/.config/k9s`，再全新部署（同版本二进制短暂缓存到 `/tmp/k9s.bin.keep` 复用，避免四节点重复下载 139MB）。

实测首屏：前景仅 `34`（478 次），背景仅 `107`（478 次），`47`/`44`/真彩序列均为 0。
