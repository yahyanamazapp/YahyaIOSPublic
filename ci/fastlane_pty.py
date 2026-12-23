import os
import pty
import re
import select
import subprocess
import sys
import time
import urllib.request

ansi = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")
repo = os.environ.get("GITHUB_REPOSITORY", "")
token = os.environ.get("GITHUB_TOKEN", "")


def clean(text):
    return ansi.sub("", text)


def fetch(path):
    if not repo:
        return ""
    url = f"https://api.github.com/repos/{repo}/contents/{path}?ref=main"
    req = urllib.request.Request(
        url,
        headers={
            "Authorization": f"Bearer {token}",
            "Accept": "application/vnd.github.raw",
            "User-Agent": "adam-ci",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as response:
            return response.read().decode("utf-8", "replace").strip()
    except Exception:
        return ""


def main():
    cmd = sys.argv[1:]
    if not cmd:
        print("usage: fastlane_pty.py <command...>")
        return 2

    try:
        with open("ci/apple-2fa.txt") as f:
            initial_raw = f.read().strip()
    except Exception:
        initial_raw = ""
    initial_digits = re.sub(r"\D", "", initial_raw.splitlines()[0]) if initial_raw else ""
    print(f"[ci] baseline code file: {initial_raw!r}", flush=True)
    print(f"[ci] running: {' '.join(cmd)}", flush=True)

    master, slave = pty.openpty()
    env = dict(os.environ)
    env["FASTLANE_ALLOW_PIPED_INPUT"] = "1"
    env.setdefault("FASTLANE_OPT_OUT_USAGE", "yes")
    proc = subprocess.Popen(cmd, stdin=slave, stdout=slave, stderr=slave, env=env, close_fds=True)
    os.close(slave)

    output = ""
    sent_codes = []
    deadline = time.time() + 900
    code_deadline = None
    waiting_logged = False

    while True:
        ready, _, _ = select.select([master], [], [], 1.0)
        if ready:
            try:
                data = os.read(master, 4096)
            except OSError:
                data = b""
            if not data:
                break
            text = data.decode("utf-8", "replace")
            output += text
            sys.stdout.write(clean(text))
            sys.stdout.flush()

        lower = clean(output).lower()
        asks_code = "digit code" in lower or "verification code" in lower

        if asks_code:
            if code_deadline is None:
                code_deadline = time.time() + 840
            if not waiting_logged:
                print("\n[ci] Waiting for the 2FA code in ci/apple-2fa.txt ...", flush=True)
                waiting_logged = True
            raw = fetch("ci/apple-2fa.txt")
            digits = re.sub(r"\D", "", raw.splitlines()[0]) if raw else ""
            if len(digits) == 6 and digits != initial_digits and digits not in sent_codes:
                print(f"\n[ci] Sending 2FA code {digits}", flush=True)
                os.write(master, (digits + "\n").encode())
                sent_codes.append(digits)
            elif code_deadline is not None and time.time() > code_deadline:
                print("\n[ci] No 2FA code arrived in time", flush=True)
                proc.kill()
                break

        if proc.poll() is not None and not ready:
            break

        if time.time() > deadline:
            print("\n[ci] command timed out", flush=True)
            proc.kill()
            break

    try:
        code = proc.wait(timeout=60)
    except Exception:
        proc.kill()
        code = proc.wait()
    print(f"\n[ci] exit code: {code}", flush=True)
    return code


if __name__ == "__main__":
    sys.exit(main())
