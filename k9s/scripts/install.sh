#!/usr/bin/env bash
# 卸载并重新安装 k9s v0.60.0 + 白色背景多彩 ANSI 字体皮肤 + PTY 输出过滤
# 每次执行都是干净重装：彻底清除旧二进制/wrapper/过滤器/配置，再全新部署。
set -euo pipefail
VERSION="${K9S_VERSION:-v0.60.0}"
PROXY="http://10.20.50.4:10809"
URL="https://github.com/derailed/k9s/releases/download/${VERSION}/k9s_Linux_amd64.tar.gz"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKIN_SRC="${SCRIPT_DIR}/../skins/light.yaml"
FILTER_SRC="${SCRIPT_DIR}/k9s-filter.py"

echo "=== clean uninstall k9s on $(hostname) ==="
pkill -f '^/usr/bin/python3 /usr/local/lib/k9s/k9s-filter.py' >/dev/null 2>&1 || true
pkill -x k9s.bin >/dev/null 2>&1 || true
pkill -x k9s >/dev/null 2>&1 || true
# 保留同版本原二进制到临时目录，避免四节点重复下载 139MB
KEEP=0
if [ -x /usr/local/bin/k9s.bin ] && /usr/local/bin/k9s.bin version 2>/dev/null | grep -q "${VERSION}"; then
  cp -f /usr/local/bin/k9s.bin /tmp/k9s.bin.keep
  KEEP=1
fi
rm -f /usr/local/bin/k9s /usr/local/bin/k9s.bin /usr/local/bin/k9s.wrapper
rm -rf /usr/local/lib/k9s /root/.config/k9s

if [ "$KEEP" = "1" ]; then
  echo "=== reinstall k9s $VERSION from cached binary ==="
  install -m 755 /tmp/k9s.bin.keep /usr/local/bin/k9s.bin
  rm -f /tmp/k9s.bin.keep
else
  echo "=== download fresh k9s $VERSION ==="
  cd /tmp
  rm -f /tmp/k9s /tmp/k9s.tar.gz
  if ! curl -4 -fL --retry 2 --max-time 120 "$URL" -o /tmp/k9s.tar.gz; then
    echo "direct download failed, using proxy $PROXY"
    curl -4 -fL --retry 2 --max-time 180 -x "$PROXY" "$URL" -o /tmp/k9s.tar.gz
  fi
  tar -xzf /tmp/k9s.tar.gz k9s
  install -m 755 /tmp/k9s /usr/local/bin/k9s.bin
  rm -f /tmp/k9s /tmp/k9s.tar.gz
fi

echo "=== deploy skin / config / wrapper / filter ==="
mkdir -p /root/.config/k9s/skins /usr/local/lib/k9s
[ -f "$SKIN_SRC" ] || SKIN_SRC="/root/light.yaml"
[ -f "$FILTER_SRC" ] || FILTER_SRC="/root/k9s-filter.py"
cp -f "$SKIN_SRC" /root/.config/k9s/skins/light.yaml
cp -f "$FILTER_SRC" /usr/local/lib/k9s/k9s-filter.py
chmod 755 /usr/local/lib/k9s/k9s-filter.py

cat > /root/.config/k9s/config.yaml <<'EOF'
k9s:
  ui:
    skin: light
  skipLatestRevCheck: true
EOF

sed -i '/^export TERM=/d; /^export COLORTERM=/d; /^unset COLORTERM$/d' /root/.bashrc
echo 'export TERM=xterm-256color' >> /root/.bashrc
echo 'unset COLORTERM' >> /root/.bashrc

cat > /usr/local/bin/k9s <<'EOF'
#!/usr/bin/env bash
exec /usr/bin/python3 /usr/local/lib/k9s/k9s-filter.py "$@"
EOF
chmod 755 /usr/local/bin/k9s

echo "--- verify ---"
k9s version | head -4
grep -c '"#ffffff"' /root/.config/k9s/skins/light.yaml
grep -n "skin:" /root/.config/k9s/config.yaml
ls -l /usr/local/bin/k9s /usr/local/bin/k9s.bin /usr/local/lib/k9s/k9s-filter.py
