import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path


CATALOG = Path(__file__).resolve().parents[1] / "data/emoji/catalog.json"
MAX_RECENT = 24


def recent_path():
    base = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    return base / "apriell/emoji/recent.json"


def catalog():
    return json.loads(CATALOG.read_text(encoding="utf-8"))["items"]


def recent():
    path = recent_path()
    if not path.exists():
        return []
    values = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(values, list):
        raise ValueError("Invalid recent emoji data")
    return [value for value in values if isinstance(value, str)][:MAX_RECENT]


def select(value):
    if value not in {item["emoji"] for item in catalog()}:
        return 1
    values = [value, *(item for item in recent() if item != value)][:MAX_RECENT]
    path = recent_path()
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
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
    print(json.dumps(values, ensure_ascii=False))
    return 0


def copy(value):
    if value not in {item["emoji"] for item in catalog()}:
        return 1
    payload = value.encode("utf-8")
    result = subprocess.run(["wl-copy", "--type", "text/plain;charset=utf-8"], input=payload, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=3)
    if result.returncode != 0:
        return 1
    result = subprocess.run(["wl-paste", "--no-newline", "--type", "text/plain;charset=utf-8"], capture_output=True, timeout=3)
    if result.returncode != 0 or result.stdout != payload:
        return 1
    return select(value)


def main():
    if len(sys.argv) == 2 and sys.argv[1] == "catalog":
        sys.stdout.buffer.write(CATALOG.read_bytes())
        return 0
    if len(sys.argv) == 2 and sys.argv[1] == "recent":
        print(json.dumps(recent(), ensure_ascii=False))
        return 0
    if len(sys.argv) == 3 and sys.argv[1] == "select":
        return select(sys.argv[2])
    if len(sys.argv) == 3 and sys.argv[1] == "copy":
        return copy(sys.argv[2])
    return 2


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, KeyError, json.JSONDecodeError, subprocess.SubprocessError):
        raise SystemExit(1)
