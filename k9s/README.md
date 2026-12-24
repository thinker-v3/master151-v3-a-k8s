# k9s v0.60.0（白底 + 多彩字体）

在 4 台节点（master151-v3、node152/153/154-v3）均卸载重装 k9s v0.60.0，背景保持原来的白色不变，字体为彩色 ANSI 16 色。

## 皮肤（v2 定版）

- 生效文件：`skins/light.yaml`，部署到每台节点 `/root/.config/k9s/skins/light.yaml`，由 `config.yaml` 的 `k9s.ui.skin: light` 启用
- 背景：所有 `bgColor` 统一 `#ffffff`（在 `TERM=xterm` 下输出 ANSI `47`，即网页终端中的白色），背景保持不动
- 前景：正文/标签蓝 `34`、快捷键/Logo/边框/面包屑品红 `35`、数字快捷键/内存/光标行绿 `32`、标题/CPU/键名红 `31`、YAML 值绿、状态红/绿/黄/青
- 关键坑：tcell 中颜色名 `magenta` 会被降级成蓝色 `34`，必须用 `fuchsia` 才输出品红 `35`；`#RRGGBB` 与 24 位真彩 `38;2;...` 在网页终端会退化为黑字，一律不用

## 使用

```bash
ssh root@10.20.50.151
k9s
```

更新皮肤/脚本后需 **退出当前 k9s 进程** 再重新输入 `k9s` 才会加载。

## 卸载重装

`scripts/install.sh` 每次执行都是干净重装：结束旧 k9s 进程，删除 `/usr/local/bin/k9s`、`k9s.bin`、`/usr/local/lib/k9s`、`/root/.config/k9s`，再从官方包（失败回退代理 `http://10.20.50.4:10809`）重装二进制并部署皮肤、配置、wrapper 与过滤器。同版本原二进制会短暂缓存到 `/tmp/k9s.bin.keep` 复用，避免四节点重复下载 139MB。

## 终端颜色兼容

`/usr/local/bin/k9s` 是 wrapper（原二进制为 `/usr/local/bin/k9s.bin`）：强制 `TERM=xterm`、`unset COLORTERM`，并经由 `scripts/k9s-filter.py`（部署于 `/usr/local/lib/k9s/k9s-filter.py`）做 PTY 输出过滤：

- 所有背景码（`40`-`46`、`100`-`106`、`48;2;...`）统一映射为 `47`/`107` → 背景永远是白色，彻底杜绝 tview 默认蓝底 `44` 或黑底
- 黑色前景 `30`/`90` 及 `38;2;...` 映射为青/蓝 → 永不出黑字
- 其余彩色前景（红/绿/黄/蓝/品红/青）原样透传，保留皮肤的彩色效果

`/root/.bashrc` 同步 `export TERM=xterm` 与 `unset COLORTERM`。实测首屏前景分布 `34/35/37/31/32`，背景仅 `47`，无任何 `44` 或真彩序列。
