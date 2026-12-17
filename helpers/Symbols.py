import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from Snippets import active_window, paste_keys, window_class


CATALOG = Path(__file__).resolve().parents[1] / "data/symbols/catalog.json"
MAX_RECENT = 24
ADDRESS = re.compile(r"0x[0-9a-fA-F]+\Z")


def catalog():
    result = json.loads(CATALOG.read_text(encoding="utf-8"))
    return result["items"]


def recent_path():
    base = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    return base / "apriell/symbols/recent.json"


def recent():
    path = recent_path()
    if not path.exists():
        return []
    values = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(values, list):
        raise ValueError("Invalid recent symbols")
    valid = {item["symbol"] for item in catalog()}
    return [value for value in values if isinstance(value, str) and value in valid][:MAX_RECENT]


def save_recent(symbol):
    values = [symbol, *(item for item in recent() if item != symbol)][:MAX_RECENT]
    path = recent_path()
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    path.parent.chmod(0o700)
    descriptor, temporary = tempfile.mkstemp(prefix=".recent-", dir=path.parent)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as output:
            json.dump(values, output, ensure_ascii=False, separators=(",", ":"))
            output.write("\n")
        os.chmod(temporary, 0o600)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)
    return values


def request():
    raw = sys.stdin.buffer.readline(4097)
    if not raw or len(raw) > 4096 or not raw.endswith(b"\n"):
        raise ValueError("Invalid request")
    result = json.loads(raw)
    if not isinstance(result, dict):
        raise ValueError("Invalid request")
    return result


def offer(symbol):
    body = symbol.encode("utf-8")
    mime = "text/plain;charset=utf-8"
    provider = subprocess.Popen(["wl-copy", "--foreground", "--type", mime], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    provider.stdin.write(body)
    provider.stdin.close()
    deadline = time.monotonic() + 2
    while time.monotonic() < deadline and provider.poll() is None:
        actual = subprocess.run(["wl-paste", "--no-newline", "--type", mime], capture_output=True, timeout=1)
        if actual.returncode == 0 and actual.stdout == body:
            return provider
        time.sleep(0.05)
    provider.terminate()
    raise ValueError("Clipboard unavailable")


def focus(address):
    if not ADDRESS.fullmatch(address):
        return False
    target_class = window_class(address)
    if target_class is None:
        return False
    result = subprocess.run(["hyprctl", "dispatch", 'hl.dsp.focus({ window = "address:' + address + '" })'], capture_output=True, timeout=2)
    if result.returncode != 0 or result.stdout.strip() != b"ok":
        return False
    deadline = time.monotonic() + 1.5
    while time.monotonic() < deadline:
        if active_window() == address:
            time.sleep(0.12)
            return active_window() == address
        time.sleep(0.05)
    return False


def act(action):
    value = request()
    symbol = value.get("symbol")
    if not isinstance(symbol, str) or symbol not in {item["symbol"] for item in catalog()}:
        raise ValueError("Unknown symbol")
    if action == "insert":
        address = value.get("address", "")
        if not isinstance(address, str) or not ADDRESS.fullmatch(address):
            raise ValueError("Insert target unavailable")
        target_class = window_class(address)
        if target_class is None:
            raise ValueError("Insert target unavailable")
    provider = offer(symbol)
    if action == "insert":
        if not focus(address):
            provider.terminate()
            raise ValueError("Insert target unavailable")
        result = subprocess.run(paste_keys(target_class), capture_output=True, timeout=3)
        if result.returncode != 0:
            provider.terminate()
            raise ValueError("Could not insert symbol")
    print(json.dumps({"ok": True, "recent": save_recent(symbol)}, ensure_ascii=False))
    return 0


def main():
    if len(sys.argv) != 2:
        return 2
    action = sys.argv[1]
    if action == "catalog":
        sys.stdout.buffer.write(CATALOG.read_bytes())
        return 0
    if action == "recent":
        print(json.dumps(recent(), ensure_ascii=False))
        return 0
    if action == "target":
        print(json.dumps({"address": active_window()}))
        return 0
    if action in ("copy", "insert"):
        return act(action)
    return 2


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, KeyError, UnicodeError, subprocess.SubprocessError):
        print('{"ok": false, "error": "Symbol action unavailable"}')
        raise SystemExit(1)
