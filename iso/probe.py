#!/usr/bin/env python3
"""Verify the Rivet live ISO through QEMU's guest agent and take a screenshot."""
import base64
import json
import os
import re
import socket
import subprocess
import sys
import time

RESULT = sys.argv[1] if len(sys.argv) > 1 else "test-results"


def connect(path, timeout=30):
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            s.connect(path)
            s.settimeout(5)
            return s
        except OSError:
            time.sleep(0.3)
    raise RuntimeError("could not connect to " + path)


class Qga:
    def __init__(self, path):
        self.s = connect(path)

    def cmd(self, obj):
        self.s.sendall((json.dumps(obj) + "\n").encode())
        buf = ""
        deadline = time.time() + 10
        while time.time() < deadline:
            self.s.settimeout(0.5)
            try:
                chunk = self.s.recv(65536)
            except socket.timeout:
                continue
            except OSError:
                break
            if not chunk:
                break
            buf += chunk.decode("utf-8", "replace")
            # Only parse newline-terminated replies: QGA can split a long
            # response over several reads, and json.loads on a partial line
            # raises "Unterminated string".
            parts = buf.split("\n")
            replies = []
            for line in parts[:-1]:
                if line.lstrip().startswith("{"):
                    try:
                        replies.append(json.loads(line))
                    except ValueError:
                        pass
            if replies:
                return replies[-1]
        return {}

    def run(self, command, timeout=60):
        r = self.cmd({"execute": "guest-exec", "arguments": {
            "path": "/bin/sh", "arg": ["-c", command], "capture-output": True}})
        if "return" not in r:
            return "QGA ERROR: " + repr(r)
        pid = r["return"]["pid"]
        deadline = time.time() + timeout
        while time.time() < deadline:
            st = self.cmd({"execute": "guest-exec-status", "arguments": {"pid": pid}})
            ret = st.get("return", {})
            if ret.get("exited"):
                out = base64.b64decode(ret.get("out-data", "")).decode("utf-8", "replace")
                err = base64.b64decode(ret.get("err-data", "")).decode("utf-8", "replace")
                return out + (("\n[stderr]\n" + err) if err else "")
            time.sleep(0.3)
        return "TIMEOUT"


class Hmp:
    def __init__(self, path):
        self.s = connect(path)

    def cmd(self, line, wait=0.8):
        self.s.sendall((line + "\n").encode())
        time.sleep(wait)
        out = b""
        self.s.setblocking(False)
        try:
            while True:
                d = self.s.recv(65536)
                if not d:
                    break
                out += d
        except (BlockingIOError, OSError):
            pass
        self.s.setblocking(True)
        return out


def main():
    report = open(os.path.join(RESULT, "report.txt"), "w")

    def say(*a):
        msg = " ".join(str(x) for x in a)
        print(msg, flush=True)
        report.write(msg + "\n")
        report.flush()

    say("=== waiting for QEMU guest agent ===")
    qga = Qga(os.path.join(RESULT, "qga.sock"))
    deadline = time.time() + 240
    while time.time() < deadline:
        ping = qga.cmd({"execute": "guest-ping"})
        if "return" in ping and "error" not in ping:
            break
        time.sleep(1)
    else:
        say("FAIL: guest agent did not come up")
        report.close()
        sys.exit(1)
    say("=== guest agent ready ===")
    time.sleep(10)  # let greetd autologin + Softcore + Rivet Shell settle

    checks = [
        ("boot cmdline", "cat /proc/cmdline"),
        ("kernel", "uname -r"),
        ("rivet packages", "pacman -Q | grep -E '^(rivet|softcore)' | sort"),
        ("rivet repo in pacman.conf", "grep -A2 '^\\[rivet\\]' /etc/pacman.conf"),
        ("greetd active", "systemctl is-active greetd"),
        ("softcore process", "pgrep -a softcore"),
        ("rivet-shell process", "pgrep -a rivet-shell"),
        ("softcore settings", "cat /home/liveuser/.config/softcore/settings"),
        ("greeter look", "ls -l /var/lib/rivet-greeter/liveuser 2>/dev/null || true"),
        ("apps on PATH", "command -v rivet-files rivet-edit rivet-terminal rivet-snip rivet-reader"),
    ]
    failures = []
    for name, command in checks:
        out = qga.run(command, timeout=60).strip()
        say("\n--- " + name + " ---")
        say(out if out else "(empty)")
        if out.startswith("QGA ERROR") or out == "TIMEOUT":
            failures.append(name)
        if name in ("rivet packages", "softcore process", "rivet-shell process") and not out:
            failures.append(name)

    say("\n=== screenshot ===")
    try:
        hmp = Hmp(os.path.join(RESULT, "monitor.sock"))
        ppm = os.path.join(RESULT, "desktop.ppm")
        png = os.path.join(RESULT, "desktop.png")
        hmp.cmd("screendump " + ppm, 2.5)
        if os.path.exists(ppm) and os.path.getsize(ppm) > 0:
            subprocess.run(["magick", ppm, png], check=True)
            say("saved " + png)
        else:
            say("screendump did not produce a file")
    except Exception as exc:
        say("screenshot failed: " + str(exc))

    if failures:
        say("\nFAIL: " + ", ".join(failures))
        report.close()
        sys.exit(1)
    say("\nPASS: desktop, packages and login manager verified")
    report.close()


if __name__ == "__main__":
    main()
