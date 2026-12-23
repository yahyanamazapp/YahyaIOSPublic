import glob
import os
import pty
import re
import select
import subprocess
import sys
import time
import urllib.request

repo = os.environ["GITHUB_REPOSITORY"]
token = os.environ["GITHUB_TOKEN"]
apple_id = os.environ["APPLE_ID"]
password = os.environ["APPLE_PASSWORD"]
fastlane = os.environ.get("FASTLANE_BIN", "fastlane")

ansi = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")


def fetch(path):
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


def clean(text):
    return ansi.sub("", text)


master, slave = pty.openpty()
env = dict(os.environ)
env["FASTLANE_USER"] = apple_id
env["FASTLANE_PASSWORD"] = password
env["FASTLANE_OPT_OUT_USAGE"] = "yes"
env["FASTLANE_ALLOW_PIPED_INPUT"] = "1"

print("[ci] starting fastlane spaceauth", flush=True)
proc = subprocess.Popen(
    [fastlane, "spaceauth", "-u", apple_id],
    stdin=slave,
    stdout=slave,
    stderr=slave,
    env=env,
    close_fds=True,
)
os.close(slave)

output = ""
sent_codes = []
code_deadline = None
deadline = time.time() + 1800
waiting_logged = False
initial_raw = fetch("ci/apple-2fa.txt")
initial_digits = re.sub(r"\D", "", initial_raw.splitlines()[0]) if initial_raw else ""
print(f"[ci] initial code file: {initial_raw!r}", flush=True)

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

    stdout_clean = clean(output).lower()

    asks_code = (
        "digit code" in stdout_clean
        or "verification code" in stdout_clean
        or ("enter the 6" in stdout_clean and "code" in stdout_clean)
    )

    if asks_code:
        if code_deadline is None:
            code_deadline = time.time() + 1500
        if not waiting_logged:
            print("\n[ci] Waiting for the 2FA code in ci/apple-2fa.txt ...", flush=True)
            waiting_logged = True
        raw_code = fetch("ci/apple-2fa.txt")
        digits = re.sub(r"\D", "", raw_code.splitlines()[0]) if raw_code else ""
        if len(digits) == 6 and digits not in sent_codes and digits != initial_digits:
            print(f"\n[ci] Sending 2FA code {digits}", flush=True)
            os.write(master, (digits + "\n").encode())
            sent_codes.append(digits)
        elif code_deadline is not None and time.time() > code_deadline and not sent_codes:
            print("\n[ci] No 2FA code arrived in time", flush=True)
            proc.kill()
            break

    if proc.poll() is not None and not ready:
        break

    if time.time() > deadline:
        print("\n[ci] fastlane spaceauth timed out", flush=True)
        proc.kill()
        break

try:
    proc.wait(timeout=60)
except Exception:
    proc.kill()

log = clean(output).replace("\r\n", "\n").replace("\r", "\n")
with open("/tmp/spaceauth.log", "w") as f:
    f.write(log)

session = None

sessions = re.findall(r"Session:\s*(\S+)", log)
if sessions:
    session = sessions[-1].strip().strip("'\"")

if not session:
    candidates = sorted(glob.glob(os.path.expanduser("~/.fastlane/spaceship/*/cookie")))
    candidates.append(os.path.expanduser("~/.fastlane/cookie"))
    for path in candidates:
        if os.path.isfile(path):
            content = open(path).read().strip()
            if "HTTP::Cookie" in content:
                session = content
                print(f"\n[ci] Session read from {path}", flush=True)
                break

if not session:
    match = re.search(
        r"FASTLANE_SESSION environment variable:\s*(.*?)\n\s*\n\s*Example:",
        log,
        re.S,
    )
    if match:
        session = match.group(1).strip()
        print("\n[ci] Session taken from fastlane log", flush=True)

if not session:
    print("\n[ci] No fastlane session found in output or cookie file", flush=True)
    sys.exit(1)

with open("ci/apple-session.txt", "w") as f:
    f.write(session)
print("\n[ci] Session saved", flush=True)
