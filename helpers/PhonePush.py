import fcntl
import json
import os
import re
import stat
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path


CONFIG = Path(os.environ.get("APRIELL_PHONE_PUSH_CONFIG", str(Path.home() / ".config/apriell/phone-push.json")))
RUNTIME = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")) / "apriell"
SEEN = RUNTIME / "phone-push-seen.json"
LOCK = RUNTIME / "phone-push.lock"
LABELS = {"npm", "pnpm", "yarn", "bun", "cargo", "make", "ninja", "cmake", "git", "pacman", "paru", "yay", "docker", "podman", "python", "python3", "pytest", "pip", "pip3", "uv", "go", "rustc", "gcc", "g++", "clang", "curl", "xh", "wget", "rsync", "scp", "ssh", "ffmpeg", "node", "mvn", "gradle"}


def load_config():
    if not CONFIG.exists():
        return None
    info = CONFIG.stat()
    if info.st_uid != os.getuid() or stat.S_IMODE(info.st_mode) != 0o600:
        return None
    with CONFIG.open(encoding="utf-8") as stream:
        value = json.load(stream)
    return value if isinstance(value, dict) else None


def away():
    state = subprocess.run(["qs", "ipc", "-c", "apriell", "call", "idle", "phoneState"], capture_output=True, text=True, timeout=3, check=False)
    if state.returncode or state.stdout.strip() != "away":
        return False
    inhibitor = subprocess.run([sys.executable, str(Path(__file__).with_name("Idle.py")), "allow-idle"], capture_output=True, timeout=3, check=False)
    return inhibitor.returncode == 0


def request(url, data=None, headers=None):
    item = urllib.request.Request(url, data=data, headers=headers or {}, method="POST" if data is not None else "GET")
    with urllib.request.urlopen(item, timeout=6) as response:
        return response.status, response.read(4096)


def send_ntfy(config, body):
    server = config.get("server")
    topic = config.get("topic")
    token = config.get("token")
    if not isinstance(server, str) or not isinstance(topic, str) or not isinstance(token, str):
        return False
    parsed = urllib.parse.urlsplit(server)
    if parsed.scheme != "https" or not parsed.hostname or parsed.username or parsed.password or parsed.query or parsed.fragment:
        return False
    if not re.fullmatch(r"[A-Za-z0-9_-]{8,128}", topic) or not token or "\r" in token or "\n" in token:
        return False
    target = server.rstrip("/") + "/" + topic
    try:
        request(target + "/json?poll=1")
        return False
    except urllib.error.HTTPError as error:
        if error.code not in (401, 403):
            return False
    status, unused = request(target, body.encode("utf-8"), {"Authorization": "Bearer " + token, "Title": "Command Completed", "Content-Type": "text/plain; charset=utf-8"})
    return 200 <= status < 300


def send_telegram(config, body):
    token = config.get("token")
    chat_id = config.get("chat_id")
    if not isinstance(token, str) or not re.fullmatch(r"[0-9]+:[A-Za-z0-9_-]{20,}", token):
        return False
    if not isinstance(chat_id, int) or isinstance(chat_id, bool) or chat_id <= 0:
        return False
    data = urllib.parse.urlencode({"chat_id": chat_id, "text": "Command Completed\n" + body}).encode("utf-8")
    status, response = request("https://api.telegram.org/bot" + token + "/sendMessage", data, {"Content-Type": "application/x-www-form-urlencoded"})
    return 200 <= status < 300 and json.loads(response).get("ok") is True


def record_attempt(event_id, config, body):
    RUNTIME.mkdir(mode=0o700, parents=True, exist_ok=True)
    descriptor = os.open(LOCK, os.O_CREAT | os.O_RDWR, 0o600)
    with os.fdopen(descriptor, "r+"):
        fcntl.flock(descriptor, fcntl.LOCK_EX)
        try:
            seen = json.loads(SEEN.read_text(encoding="utf-8")) if SEEN.exists() else {}
        except (OSError, ValueError):
            seen = {}
        if not isinstance(seen, dict):
            seen = {}
        now = time.time()
        seen = {key: value for key, value in seen.items() if isinstance(value, (int, float)) and now - value < 86400}
        if event_id in seen:
            return True
        seen[event_id] = now
        temporary = SEEN.with_suffix(".new")
        output = os.open(temporary, os.O_CREAT | os.O_TRUNC | os.O_WRONLY, 0o600)
        with os.fdopen(output, "w", encoding="utf-8") as stream:
            json.dump(seen, stream)
        os.replace(temporary, SEEN)
        if config.get("provider") == "ntfy":
            return send_ntfy(config, body)
        if config.get("provider") == "telegram":
            return send_telegram(config, body)
        return False


def main():
    if len(sys.argv) != 5:
        return 2
    event_id, label, seconds_text, exit_text = sys.argv[1:]
    if not re.fullmatch(r"[0-9]+:[0-9]+(?:\.[0-9]+)?", event_id):
        return 2
    try:
        seconds = int(seconds_text)
        exit_code = int(exit_text)
    except ValueError:
        return 2
    if seconds < 0 or not 0 <= exit_code <= 255:
        return 2
    config = load_config()
    if config is None or not away():
        return 0
    safe_label = label if label in LABELS else "Terminal command"
    duration = f"{seconds // 60}m {seconds % 60}s" if seconds >= 60 else f"{seconds}s"
    result = "Successful" if exit_code == 0 else "Failed"
    body = f"Command: {safe_label}\nDuration: {duration}\nStatus: {result}\nExit Code: {exit_code}"
    return 0 if record_attempt(event_id, config, body) else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, TypeError, urllib.error.URLError, subprocess.TimeoutExpired):
        sys.exit(1)
