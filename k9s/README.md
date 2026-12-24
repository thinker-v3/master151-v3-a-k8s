# k9s v0.60.0（纯白背景 + 蓝色字体）

在 4 台节点（master151-v3、node152/153/154-v3）均卸载重装 k9s v0.60.0：**纯白背景（#ffffff）+ 蓝色字体**，背景不动，所有按键功能正常。

## 颜色关键

用户网页终端调色板：ANSI `47`（普通白）= 灰色 `#c0c0c0`，ANSI `107`（亮白）= 纯白 `#ffffff`，ANSI `34`（蓝）= `#0000ff`。

- `TERM=xterm-256color` + `unset COLORTERM`：皮肤中 `navy` 映射为前景 `34`（蓝），`#ffffff` 映射为背景 `107`（纯白）。
- k9s v0.60 会忽略 `views.table.cursorBgColor`，光标行落回 tview 默认 `44/104`（蓝底），故仍需 PTY 输出过滤统一改写 SGR 为 `34;107`。

## v8：表头列光标可见（Shift+←/→ 选列 → Shift+O 排序）

v7 虽然让 `Shift+←/→` 正常切换表头列，但输出过滤器把选中列高亮 `38;5;117;107` 也统一改写成 `34;107`，导致看不出光标停在哪一列、像是"移不到标题行、没法排序"。v8 在 `patch()` 中识别 k9s/tview 的选中列前景 `38;5;117`，单独渲染为**粗体+下划线蓝字**（`1;4;34;107`），背景仍为纯白 `107`，其余文本仍是普通蓝字 `34;107`。实测 `Shift+→` 依次高亮 NAMESPACE→NAME→PF…，`Shift+←` 反向并可循环；按大写 `O`（即 `Shift+O`，按选中列排序，再按一次切换升/降序）后表头出现 `↑/↓` 排序箭头。快捷排序还有 `Shift+P`（Namespace）、`Shift+N`（Name）、`Shift+A`（Age）。

## v7：修复 Shift+方向键（列选择）失灵

k9s v0.60 用 tcell + `TERM=xterm-256color`，只识别标准 CSI 修改键 `\x1b[1;2A/B/C/D`（terminfo `kri/kind/kLFT/kRGT`），其中 `shift-left` = SelectPrevious Column、`shift-right` = SelectNext Column。网页终端常发非标准变体（如 `\x1b[C;2`、`\x1bO2C`、`\x1bOc`），k9s 会直接忽略。

v7 在 wrapper 的 stdin → PTY 输入层增加 `normalize_input()`，把上述变体统一归一化成 `\x1b[1;2<方向>`，并对无法独立成键的转义前缀跨读缓冲，普通方向键与其他按键原样透传。

实测 4 种变体 `\x1b[1;2C`、`\x1b[C;2`、`\x1bO2C`、`\x1bOc` 均触发列选择（表头从 NAMESPACE 切到 NAME），`\x1bO2D` 切回；普通 `\x1b[C` 不误触发；`?`、`j`、`/argocd`、Ctrl+C 回归正常；颜色仍仅 `34`/`107`。

## v6：修复所有快捷键失灵 / `^[[A` 被当成文字输入（真正根因）

wrapper 必须把**外层终端**置为 raw 模式（关 ICANON/ECHO/ISIG），否则单个按键与方向键转义序列会被外层 TTY 行规程缓冲到回车才放行，并原样回显成 `^[[A`，k9s 根本收不到热键。v4/v5 的 `make_raw()` 把 `tcgetattr()` 的返回下标写错（lflag 应是 `[3]`，误写成 `[2]` 的 cflag），raw 模式从未生效。v6 修正下标并保存/恢复原始 termios。

实测无需回车：`?` 打开/关闭帮助、`j` 与方向键移动光标、`/` 输入 `argocd` 实时过滤、Enter 确认、Ctrl+C 退出码 0；输出中 `^[[` 字面量为 0，前景仅 `34`、背景仅 `107`。

## v5：修复 Ctrl+C 导致 wrapper 崩溃

Ctrl+C 会向前台进程组（即 wrapper）发 SIGINT；Python 默认抛 `KeyboardInterrupt`，导致 wrapper 打印 traceback 并异常退出、k9s 随之乱套。v5 捕获 SIGINT 并向子进程 PTY 写入 `\x03`（VINTR），由内核向 k9s 发送 SIGINT 正常退出；同时忽略 SIGPIPE/SIGQUIT、转发 SIGTERM，`waitpid` 可重入。实测方向键、`/argocd` 过滤、Ctrl+C 退出码 0，无 traceback。

## v4：修复 v3 按键失灵 / 画面重叠

v3 的 `os.write()` 未做完整写入循环，大刷新量或连续按键时会静默丢字节，导致画面重叠、方向键和功能键失灵。v4 修复：

- 独立 stdin → PTY 转发线程，按键不再等待输出过滤；
- 所有写入使用 `write_all()` 循环，杜绝部分写入丢字节；
- 仅缓存末尾未写完的 SGR 转义序列，不破坏其他 CSI/光标序列；
- 每条 SGR 统一改写为 `34;107`（保留 `0/1/22` 属性，丢弃 dim/reverse/真彩）。

实测：`?` 帮助、`j` 移动、`/argocd` 过滤、方向键、Ctrl+C 退出均正常（退出码 0）；输出前景仅 `34`、背景仅 `107`，`47`/`44`/`104`/真彩全为 0。

## 文件与部署

- `skins/light.yaml` → `/root/.config/k9s/skins/light.yaml`（`config.yaml` 中 `k9s.ui.skin: light`）
- `scripts/k9s-filter.py` → `/usr/local/lib/k9s/k9s-filter.py`，由 `/usr/local/bin/k9s` wrapper（原二进制 `/usr/local/bin/k9s.bin`）拉起
- `/root/.bashrc`：`export TERM=xterm-256color`、`unset COLORTERM`
- `scripts/install.sh`：每次执行干净卸载重装（删除旧二进制/wrapper/过滤器/配置后重装；同版本二进制缓存到 `/tmp/k9s.bin.keep` 复用）

更新后需 **退出当前 k9s 进程** 再重新输入 `k9s`。
