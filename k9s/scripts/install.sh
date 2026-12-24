#!/usr/bin/env bash
# 安装 k9s 并部署与历史环境一致的白色背景皮肤（skins/light.yaml + ui.skin: light + TERM=xterm-256color）
set -euo pipefail
VERSION="${K9S_VERSION:-v0.60.0}"
PROXY="http://10.20.50.4:10809"
URL="https://github.com/derailed/k9s/releases/download/${VERSION}/k9s_Linux_amd64.tar.gz"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKIN_SRC="${SCRIPT_DIR}/../skins/light.yaml"

echo "=== install k9s $VERSION on $(hostname) ==="
if ! command -v k9s >/dev/null 2>&1 || [ "${FORCE_INSTALL:-0}" = "1" ]; then
  cd /tmp
  if ! curl -4 -fL --retry 2 --max-time 120 "$URL" -o /tmp/k9s.tar.gz; then
    echo "direct download failed, using proxy $PROXY"
    curl -4 -fL --retry 2 --max-time 180 -x "$PROXY" "$URL" -o /tmp/k9s.tar.gz
  fi
  tar -xzf /tmp/k9s.tar.gz k9s
  install -m 755 /tmp/k9s /usr/local/bin/k9s
  rm -f /tmp/k9s /tmp/k9s.tar.gz
fi

# 1) 皮肤文件（k9s v0.60 从 ~/.config/k9s/skins/ 读取 .yaml）
mkdir -p /root/.config/k9s/skins
[ -f "$SKIN_SRC" ] || SKIN_SRC="/root/light.yaml"
cp -f "$SKIN_SRC" /root/.config/k9s/skins/light.yaml
# 兼容旧路径
rm -f /root/.config/k9s/skin.yml

# 2) config.yaml 中启用 ui.skin: light
CFG=/root/.config/k9s/config.yaml
if [ ! -f "$CFG" ]; then
  printf 'k9s:\n  ui:\n    skin: light\n' > "$CFG"
else
  /usr/bin/python3 - "$CFG" <<'PY'
import sys, re
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
if re.search(r'(?m)^(\s*)skin:\s*.*$', text):
    text = re.sub(r'(?m)^(\s*)skin:\s*.*$', r'\1skin: light', text, count=1)
elif re.search(r'(?m)^  ui:\s*$', text):
    text = re.sub(r'(?m)^(  ui:\s*)$', r'\1\n    skin: light', text, count=1)
else:
    text = text.rstrip("\n") + "\n  ui:\n    skin: light\n"
open(path, "w", encoding="utf-8").write(text)
PY
fi

# 3) 强制标准 ANSI 16 色：避免网页终端不解析 38;2;R;G;B 真彩序列导致前景全黑
sed -i '/^export TERM=/d; /^export COLORTERM=/d; /^unset COLORTERM$/d' /root/.bashrc
echo 'export TERM=xterm' >> /root/.bashrc
echo 'unset COLORTERM' >> /root/.bashrc

# 4) wrapper + 输出过滤器：强制 TERM=xterm 清除 COLORTERM，并把 tview 默认蓝底(44/104)替换为纯白底+品红粗体字
if [ -f /usr/local/bin/k9s ] && [ ! -f /usr/local/bin/k9s.bin ]; then
  mv /usr/local/bin/k9s /usr/local/bin/k9s.bin
fi
if [ -f /usr/local/bin/k9s.bin ]; then
  FILTER_SRC="${SCRIPT_DIR}/k9s-filter.py"
  [ -f "$FILTER_SRC" ] || FILTER_SRC="/root/k9s-filter.py"
  mkdir -p /usr/local/lib/k9s
  cp -f "$FILTER_SRC" /usr/local/lib/k9s/k9s-filter.py
  chmod 755 /usr/local/lib/k9s/k9s-filter.py
  cat > /usr/local/bin/k9s <<'EOF'
#!/usr/bin/env bash
exec /usr/bin/python3 /usr/local/lib/k9s/k9s-filter.py "$@"
EOF
  chmod 755 /usr/local/bin/k9s
fi

echo "--- k9s version ---"
k9s version
echo "--- skin ---"
grep -E '^(fg|bg):|bgColor: "#ffffff"|cursorBgColor' /root/.config/k9s/skins/light.yaml | head -8
grep -n "skin:" "$CFG"
grep -n "TERM\|COLORTERM" /root/.bashrc
