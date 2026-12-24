#!/usr/bin/env python3
"""k9s PTY output filter (v4) — pure white background + blue font, zero input lag.

Background: k9s v0.60 ignores views.table.cursorBgColor and falls back to tview's
default 44/104 (blue background), while this web terminal renders ANSI 47 as gray
#c0c0c0 and ANSI 107 as pure white #ffffff. Filtering at the PTY layer is required.

v3 bug: os.write() was called without a full-write loop, so large redraws and
keystrokes could be silently truncated -> garbled screen / broken key handling.

v4 fixes:
  * dedicated stdin->PTY thread (keystrokes never wait on output filtering);
  * write_all() loop on every write (no partial-write byte loss);
  * hold back only an incomplete SGR escape sequence at chunk boundaries;
  * every SGR rewritten to 34;107 (blue on bright-white) preserving 0/1/22.
"""
import fcntl
import os
import pty
import re
import select
import signal
import sys
import termios
import threading

BIN = "/usr/local/bin/k9s.bin"
SGR_RE = re.compile(rb"\x1b\[([0-9;]*)m")
PARTIAL_SGR_RE = re.compile(rb"\x1b\[[0-9;]*\Z")
KEEP = {"0", "1", "22"}


def write_all(fd, data: bytes):
    mv = memoryview(data)
    while mv:
        try:
            n = os.write(fd, mv)
        except InterruptedError:
            continue
        except BlockingIOError:
            select.select([], [fd], [])
            continue
        except OSError:
            return False
        if n == 0:
            return False
        mv = mv[n:]
    return True


def patch(data: bytes) -> bytes:
    def repl(m):
        raw = m.group(1)
        parts = raw.decode("ascii", "ignore").split(";") if raw else []
        out = ["0"] if not raw else []
        i = 0
        while i < len(parts):
            p = parts[i]
            if p in ("38", "48") and i + 4 < len(parts) and parts[i + 1] == "2":
                i += 5
                continue
            if p in ("38", "48") and i + 2 < len(parts) and parts[i + 1] == "5":
                i += 3
                continue
            if p in KEEP:
                out.append(p)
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
    os.environ["TERM"] = "xterm-256color"
    os.environ.pop("COLORTERM", None)

    if not os.isatty(0) or not os.isatty(1):
        os.execv(BIN, [BIN] + sys.argv[1:])

    pid, fd = pty.fork()
    if pid == 0:
        os.execv(BIN, [BIN] + sys.argv[1:])

    sync_winsize(0, fd)
    signal.signal(signal.SIGWINCH, lambda *_: sync_winsize(0, fd))

    def input_loop():
        try:
            while True:
                data = os.read(0, 4096)
                if not data:
                    break
                if not write_all(fd, data):
                    break
        except OSError:
            pass
        finally:
            try:
                os.close(fd)
            except OSError:
                pass

    t = threading.Thread(target=input_loop, daemon=True)
    t.start()

    pending = b""
    try:
        while True:
            try:
                data = os.read(fd, 65536)
            except OSError:
                break
            if not data:
                break
            pending += data
            hold = 0
            if pending.endswith(b"\x1b"):
                hold = 1
            else:
                m = PARTIAL_SGR_RE.search(pending)
                if m:
                    hold = len(pending) - m.start()
            if hold:
                safe, pending = pending[:-hold], pending[-hold:]
            else:
                safe, pending = pending, b""
            if safe and not write_all(1, patch(safe)):
                break
    finally:
        _, status = os.waitpid(pid, 0)
        sys.exit(os.waitstatus_to_exitcode(status) if hasattr(os, "waitstatus_to_exitcode") else status >> 8)


if __name__ == "__main__":
    main()
