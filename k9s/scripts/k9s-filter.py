#!/usr/bin/env python3
"""k9s output filter: replace tview's default blue selected-row background (44/104)
with pure white background (47/107) plus a colorful foreground (magenta 35/95).

Reason: k9s v0.60 may not apply views.table.cursorBgColor on startup, leaving the
tview default selected style SGR 44 (blue background). Filtering at the PTY layer
guarantees a pure white background on every terminal.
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


def patch(data: bytes) -> bytes:
    def repl(m):
        parts = m.group(1).decode("ascii", "ignore").split(";") if m.group(1) else []
        out = []
        for p in parts:
            if p == "44":
                out.extend(["35", "47"])
            elif p == "104":
                out.extend(["95", "107"])
            else:
                out.append(p)
        return ("\x1b[" + ";".join(out) + "m").encode("ascii")

    return re.sub(rb"\x1b\[([0-9;]*)m", repl, data)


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
                    out = patch(safe)
                    os.write(1, out)
    finally:
        try:
            os.close(fd)
        except OSError:
            pass
        _, status = os.waitpid(pid, 0)
        sys.exit(os.waitstatus_to_exitcode(status) if hasattr(os, "waitstatus_to_exitcode") else status >> 8)


if __name__ == "__main__":
    main()
