#!/usr/bin/env python3
"""k9s PTY output filter (v2): lock background to ANSI white (47/107) and
guarantee colorful ANSI 16-color foreground on any terminal.

Why: k9s/tview sometimes ignores cursorBgColor and emits default blue bg (44),
and some web terminals render 24-bit or black foreground as unreadable black.
This filter:
  * maps EVERY background code (40-46, 100-106, 48;2;...) to 47 / 107
    -> background stays the same white as before, forever;
  * maps black foreground (30/90) to cyan (36/96) and 38;2;... to blue (34)
    -> no black text ever;
  * keeps all other ANSI colors (31 red, 32 green, 33 yellow, 34 blue,
    35 magenta, 36 cyan, 91-96 bright) from the skin intact.
"""
import fcntl
import os
import pty
import re
import select
import signal
import struct
import sys
import termios

BIN = "/usr/local/bin/k9s.bin"
SGR_RE = re.compile(rb"\x1b\[([0-9;]*)m")

# ANSI background codes -> white (47 normal / 107 bright)
BG_MAP = {str(c): "47" for c in range(40, 47)}
BG_MAP.update({str(c): "107" for c in range(100, 107)})


def patch(data: bytes) -> bytes:
    def repl(m):
        raw = m.group(1)
        if not raw:
            return b"\x1b[m"
        parts = raw.decode("ascii", "ignore").split(";")
        out = []
        i = 0
        while i < len(parts):
            p = parts[i]
            # 24-bit foreground / background sequences
            if p in ("38", "48") and i + 4 < len(parts) and parts[i + 1] == "2":
                out.append("34" if p == "38" else "47")
                i += 5
                continue
            if p in ("38", "48") and i + 2 < len(parts) and parts[i + 1] == "5":
                out.append("34" if p == "38" else "47")
                i += 3
                continue
            if p in BG_MAP:
                out.append(BG_MAP[p])
            elif p == "30":
                out.append("36")
            elif p == "90":
                out.append("96")
            else:
                out.append(p)
            i += 1
        return ("\x1b[" + ";".join(out) + "m").encode("ascii")

    return SGR_RE.sub(repl, data)


def sync_winsize(src, dst):
    try:
        fcntl.ioctl(dst, termios.TIOCSWINSZ, fcntl.ioctl(src, termios.TIOCGWINSZ, b"\0" * 8))
    except OSError:
        pass


def main():
    os.environ["TERM"] = "xterm"
    os.environ.pop("COLORTERM", None)

    # Non-interactive invocations (e.g. `k9s version`) run the binary directly.
    if not os.isatty(0) or not os.isatty(1):
        os.execv(BIN, [BIN] + sys.argv[1:])

    pid, fd = pty.fork()
    if pid == 0:
        os.execv(BIN, [BIN] + sys.argv[1:])

    sync_winsize(0, fd)
    signal.signal(signal.SIGWINCH, lambda *_: sync_winsize(0, fd))
    pending = b""
    try:
        while True:
            r, _, _ = select.select([0, fd], [], [])
            if 0 in r:
                try:
                    data = os.read(0, 65536)
                except OSError:
                    data = b""
                if not data:
                    break
                os.write(fd, data)
            if fd in r:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    data = b""
                if not data:
                    break
                pending += data
                idx = pending.rfind(b"\x1b[")
                if idx != -1 and b"m" not in pending[idx:]:
                    safe, pending = pending[:idx], pending[idx:]
                else:
                    safe, pending = pending, b""
                if safe:
                    os.write(1, patch(safe))
    finally:
        try:
            os.close(fd)
        except OSError:
            pass
        _, status = os.waitpid(pid, 0)
        sys.exit(os.waitstatus_to_exitcode(status) if hasattr(os, "waitstatus_to_exitcode") else status >> 8)


if __name__ == "__main__":
    main()
