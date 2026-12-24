#!/usr/bin/env python3
"""k9s PTY output filter (v8) — pure white + blue font, Shift+arrows & column cursor.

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
v5 fixes:
  * SIGINT/SIGTERM forwarding: Ctrl+C no longer raises KeyboardInterrupt in the
    Python wrapper (which previously crashed with traceback and broke k9s).
v6 fixes:
  * put BOTH the outer terminal and child PTY into raw mode (ICANON/ECHO/ISIG
    off) and restore on exit. Previously the outer TTY's canonical mode buffered
    single keys until Enter and echoed arrow keys literally as ^[[A, so no
    hotkey ever reached k9s.
v7 fixes:
  * normalize non-standard Shift+arrow encodings emitted by web terminals
    (\\x1b[C;2, \\x1bO2C, \\x1bOc, ...) into k9s/tcell's expected \\x1b[1;2C form.
v8 fixes:
  * preserve the selected-column header highlight (k9s uses 256-color 38;5;117)
    as bold+underline blue (1;4;34;107) instead of flattening it to plain blue,
    so Shift+Left/Right visibly moves the column cursor for Shift+O sorting.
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
# Web terminals disagree on Shift+arrow encoding. k9s (tcell with
# TERM=xterm-256color / terminfo kLFT,kRGT,kri,kind) ONLY understands
# CSI 1;2 <A/B/C/D>. Normalize the other common variants on input.
IN_SHIFT_ARROW_RE = re.compile(
    rb"\x1b(?:\[1;2([ABCD])|\[([ABCD]);2|O2([ABCD])|O([abcd]))"
)
# Prefixes that cannot be a complete keystroke on their own -> hold across reads.
IN_HOLD_PREFIXES = (
    b"\x1b", b"\x1bO", b"\x1bO2",
    b"\x1b[", b"\x1b[1", b"\x1b[1;", b"\x1b[1;2",
)


def normalize_input(data: bytes) -> bytes:
    def repl(m):
        d = m.group(1) or m.group(2) or m.group(3) or m.group(4)
        return b"\x1b[1;2" + d.upper()
    return IN_SHIFT_ARROW_RE.sub(repl, data)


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
        bold = False
        selected_col = False
        i = 0
        while i < len(parts):
            p = parts[i]
            if p in ("38", "48") and i + 4 < len(parts) and parts[i + 1] == "2":
                i += 5
                continue
            if p in ("38", "48") and i + 2 < len(parts) and parts[i + 1] == "5":
                # tview/k9s highlights the column selected by Shift+Left/Right
                # with 256-color 38;5;117. Keep it distinguishable as bold+underline
                # while staying strictly blue-on-white.
                if p == "38" and parts[i + 2] == "117":
                    selected_col = True
                i += 3
                continue
            if p == "1":
                bold = True
            i += 1
        out = []
        if selected_col:
            out.extend(["1", "4"])
        elif bold:
            out.append("1")
        out.extend(["34", "107"])
        return ("\x1b[" + ";".join(out) + "m").encode("ascii")

    return SGR_RE.sub(repl, data)


def sync_winsize(src, dst):
    try:
        fcntl.ioctl(dst, termios.TIOCSWINSZ, fcntl.ioctl(src, termios.TIOCGWINSZ, b"\0" * 8))
    except OSError:
        pass


def make_raw(fd):
    """Put a TTY into raw mode: no ICANON/ECHO/ISIG, pass every byte immediately.
    Returns the original attrs so the caller can restore them on exit."""
    orig = termios.tcgetattr(fd)
    attrs = list(orig)
    attrs[6] = list(orig[6])
    attrs[0] &= ~(termios.IGNBRK | termios.BRKINT | termios.PARMRK |
                  termios.ISTRIP | termios.INLCR | termios.IGNCR |
                  termios.ICRNL | termios.IXON)
    attrs[1] &= ~termios.OPOST
    # tcgetattr() layout: [0]=iflag [1]=oflag [2]=cflag [3]=lflag
    attrs[3] &= ~(termios.ECHO | termios.ECHONL | termios.ICANON |
                  termios.ISIG | termios.IEXTEN)
    attrs[2] &= ~(termios.CSIZE | termios.PARENB)
    attrs[2] |= termios.CS8
    attrs[6][termios.VMIN] = 1
    attrs[6][termios.VTIME] = 0
    termios.tcsetattr(fd, termios.TCSADRAIN, attrs)
    return orig


def main():
    os.environ["TERM"] = "xterm-256color"
    os.environ.pop("COLORTERM", None)

    if not os.isatty(0) or not os.isatty(1):
        os.execv(BIN, [BIN] + sys.argv[1:])

    # CRITICAL: the outer terminal is in canonical mode (ICANON|ECHO) by default.
    # Without raw mode, single keystrokes and arrow escape sequences are buffered
    # until Enter and echoed literally as ^[[A, so k9s never sees any hotkey.
    saved_attrs = make_raw(0)

    pid, fd = pty.fork()
    if pid == 0:
        make_raw(0)
        os.execv(BIN, [BIN] + sys.argv[1:])

    sync_winsize(0, fd)
    signal.signal(signal.SIGWINCH, lambda *_: sync_winsize(0, fd))
    signal.signal(signal.SIGPIPE, signal.SIG_IGN)
    signal.signal(signal.SIGQUIT, signal.SIG_IGN)

    # Ctrl+C in the user's terminal sends SIGINT to the outer foreground group
    # (this wrapper). If unhandled, Python raises KeyboardInterrupt and crashes
    # with a traceback instead of letting k9s exit cleanly. Forward VINTR (\x03)
    # into the child's PTY so the kernel sends SIGINT to k9s's foreground group.
    def on_sigint(_signum, _frame):
        try:
            os.write(fd, b"\x03")
        except OSError:
            pass

    signal.signal(signal.SIGINT, on_sigint)
    signal.signal(signal.SIGTERM, lambda *_: os.kill(pid, signal.SIGTERM))

    def input_loop():
        held = b""
        try:
            while True:
                data = os.read(0, 4096)
                if not data:
                    break
                held += data
                hold = next((p for p in IN_HOLD_PREFIXES if held.endswith(p)), b"")
                safe = held[:-len(hold)] if hold else held
                held = hold
                if safe and not write_all(fd, normalize_input(safe)):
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
        try:
            termios.tcsetattr(0, termios.TCSADRAIN, saved_attrs)
        except (OSError, termios.error):
            pass
        while True:
            try:
                _, status = os.waitpid(pid, 0)
                break
            except InterruptedError:
                continue
        sys.exit(os.waitstatus_to_exitcode(status) if hasattr(os, "waitstatus_to_exitcode") else status >> 8)


if __name__ == "__main__":
    main()
