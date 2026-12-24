#!/usr/bin/env python3
"""k9s PTY output filter (v3): force PURE WHITE background + BLUE foreground.

Why: in the user's web terminal ANSI 47 (white) renders as GRAY #c0c0c0, while
ANSI 107 (bright white) renders as PURE WHITE #ffffff. Every SGR sequence is
rewritten so that:
  * background is always 107 (bright white -> #ffffff), never 47/44/40/48;
  * foreground is always 34 (blue -> #0000ff), never black/magenta/green/red;
  * only bold(1)/normal-intensity(22) are kept, dim(2) and reverse(7) dropped.
"""
import fcntl
import os
import pty
import re
import select
import signal
import sys
import termios

BIN = "/usr/local/bin/k9s.bin"
SGR_RE = re.compile(rb"\x1b\[([0-9;]*)m")
KEEP = {"0", "1", "22"}


def patch(data: bytes) -> bytes:
    def repl(m):
        raw = m.group(1)
        parts = raw.decode("ascii", "ignore").split(";") if raw else []
        out = ["0"] if not raw else []
        i = 0
        while i < len(parts):
            p = parts[i]
            # extend 24-bit / 256-color foreground or background sequences
            if p in ("38", "48") and i + 4 < len(parts) and parts[i + 1] == "2":
                i += 5
                continue
            if p in ("38", "48") and i + 2 < len(parts) and parts[i + 1] == "5":
                i += 3
                continue
            if p in KEEP:
                out.append(p)
            # all other fg/bg codes are overridden by the forced 34;107 below
            i += 1
        out.extend(["34", "107"])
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
