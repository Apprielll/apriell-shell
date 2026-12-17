import hashlib
import json
import os
import re
import sqlite3
import subprocess
import sys
import time
from pathlib import Path


MAX_ITEMS = 100
MAX_PINNED = 30
MAX_TEXT = 128 * 1024
MAX_IMAGE = 8 * 1024 * 1024
MAX_TOTAL = 64 * 1024 * 1024


def data_directory():
    base = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    return base / "apriell" / "clipboard"


def runtime_directory():
    base = Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp")
    return base / "apriell" / "clipboard-preview"


def private_directory(path):
    path.mkdir(mode=0o700, parents=True, exist_ok=True)
    path.chmod(0o700)


def database():
    directory = data_directory()
    private_directory(directory)
    path = directory / "history.sqlite3"
    connection = sqlite3.connect(path, timeout=5)
    connection.execute("PRAGMA busy_timeout=5000")
    connection.execute("PRAGMA journal_mode=DELETE")
    connection.execute("CREATE TABLE IF NOT EXISTS entries (id INTEGER PRIMARY KEY AUTOINCREMENT, created REAL NOT NULL, mime TEXT NOT NULL, digest TEXT NOT NULL, size INTEGER NOT NULL, pinned INTEGER NOT NULL DEFAULT 0, body BLOB NOT NULL)")
    connection.execute("CREATE INDEX IF NOT EXISTS entries_created ON entries(created DESC)")
    connection.execute("CREATE INDEX IF NOT EXISTS entries_digest ON entries(digest, mime)")
    connection.execute("CREATE TABLE IF NOT EXISTS suppressed (digest TEXT NOT NULL, mime TEXT NOT NULL, expires REAL NOT NULL, PRIMARY KEY(digest, mime))")
    connection.commit()
    path.chmod(0o600)
    return connection


def offered_types():
    try:
        result = subprocess.run(["wl-paste", "--list-types"], capture_output=True, timeout=2, check=True)
        return set(result.stdout.decode("ascii", "ignore").splitlines())
    except (OSError, subprocess.SubprocessError):
        return set()


def image_mime(body):
    if body.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    if body.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if body.startswith((b"GIF87a", b"GIF89a")):
        return "image/gif"
    if body.startswith(b"RIFF") and body[8:12] == b"WEBP":
        return "image/webp"
    return None


def prune(connection):
    while True:
        count, total = connection.execute("SELECT COUNT(*), COALESCE(SUM(size), 0) FROM entries").fetchone()
        if count <= MAX_ITEMS and total <= MAX_TOTAL:
            break
        row = connection.execute("SELECT id FROM entries WHERE pinned = 0 ORDER BY created ASC, id ASC LIMIT 1").fetchone()
        if row is None:
            break
        connection.execute("DELETE FROM entries WHERE id = ?", row)


def capture(kind):
    state = os.environ.get("CLIPBOARD_STATE", "data")
    if state != "data":
        return 0
    types = offered_types()
    if not types or "x-kde-passwordManagerHint" in types:
        return 0
    limit = MAX_TEXT if kind == "text" else MAX_IMAGE
    body = sys.stdin.buffer.read(limit + 1)
    if not body or len(body) > limit:
        return 0
    if kind == "text":
        if not any(item.startswith("text/plain") for item in types) and not types.intersection({"UTF8_STRING", "STRING", "TEXT"}):
            return 0
        if b"\x00" in body:
            return 0
        try:
            body.decode("utf-8")
        except UnicodeDecodeError:
            return 0
        if re.search(rb"\b[0-9]{5,12}:[A-Za-z0-9_-]{30,}\b", body):
            return 0
        mime = "text/plain;charset=utf-8"
    else:
        mime = image_mime(body)
        if mime is None or mime not in types:
            return 0
    digest = hashlib.sha256(body).hexdigest()
    with database() as connection:
        connection.execute("DELETE FROM suppressed WHERE expires < ?", (time.time(),))
        suppressed = connection.execute("SELECT 1 FROM suppressed WHERE digest = ? AND mime = ?", (digest, mime)).fetchone()
        if suppressed:
            return 0
        row = connection.execute("SELECT id FROM entries WHERE digest = ? AND mime = ? AND body = ? LIMIT 1", (digest, mime, body)).fetchone()
        if row:
            connection.execute("UPDATE entries SET created = ? WHERE id = ?", (time.time(), row[0]))
        else:
            connection.execute("INSERT INTO entries(created, mime, digest, size, body) VALUES (?, ?, ?, ?, ?)", (time.time(), mime, digest, len(body), body))
        prune(connection)
    return 0


def listing():
    with database() as connection:
        rows = connection.execute("SELECT id, created, mime, size, pinned, CASE WHEN mime LIKE 'text/%' THEN substr(body, 1, 240) ELSE NULL END, CASE WHEN mime LIKE 'text/%' THEN length(CAST(body AS TEXT)) ELSE NULL END FROM entries ORDER BY pinned DESC, created DESC, id DESC").fetchall()
    result = []
    for identifier, created, mime, size, pinned, excerpt, characters in rows:
        summary = "Image" if mime.startswith("image/") else bytes(excerpt or b"").decode("utf-8", "replace").splitlines()[0][:160] if excerpt else ""
        result.append({"id": identifier, "created": created, "mime": mime, "size": size, "pinned": bool(pinned), "summary": summary, "characters": characters})
    print(json.dumps(result, ensure_ascii=False))
    return 0


def clear_preview():
    directory = runtime_directory()
    if directory.exists():
        for path in directory.glob("preview-*"):
            if path.is_file():
                path.unlink()
    return 0


def preview(identifier):
    with database() as connection:
        row = connection.execute("SELECT mime, size, body FROM entries WHERE id = ?", (identifier,)).fetchone()
    if row is None:
        print("{}")
        return 1
    mime, size, body = row
    if mime.startswith("text/"):
        print(json.dumps({"id": identifier, "mime": mime, "size": size, "text": body.decode("utf-8")}, ensure_ascii=False))
        return 0
    directory = runtime_directory()
    private_directory(directory)
    clear_preview()
    suffix = {"image/png": ".png", "image/jpeg": ".jpg", "image/gif": ".gif", "image/webp": ".webp"}.get(mime)
    if suffix is None:
        print("{}")
        return 1
    path = directory / ("preview-" + str(identifier) + suffix)
    descriptor = os.open(path, os.O_CREAT | os.O_WRONLY | os.O_TRUNC, 0o600)
    with os.fdopen(descriptor, "wb") as stream:
        stream.write(body)
    print(json.dumps({"id": identifier, "mime": mime, "size": size, "path": path.as_uri()}))
    return 0


def remove(identifier):
    with database() as connection:
        cursor = connection.execute("DELETE FROM entries WHERE id = ?", (identifier,))
    clear_preview()
    print(json.dumps({"ok": cursor.rowcount == 1}))
    return 0 if cursor.rowcount == 1 else 1


def pin(identifier, enabled):
    with database() as connection:
        row = connection.execute("SELECT pinned FROM entries WHERE id = ?", (identifier,)).fetchone()
        if row is None:
            print('{"ok": false}')
            return 1
        if enabled and not row[0]:
            count = connection.execute("SELECT COUNT(*) FROM entries WHERE pinned = 1").fetchone()[0]
            if count >= MAX_PINNED:
                print('{"ok": false}')
                return 1
        connection.execute("UPDATE entries SET pinned = ? WHERE id = ?", (int(enabled), identifier))
    print('{"ok": true}')
    return 0


def active_window():
    result = subprocess.run(["hyprctl", "activewindow", "-j"], capture_output=True, timeout=2, check=True)
    address = json.loads(result.stdout).get("address", "")
    return address if isinstance(address, str) and re.fullmatch(r"0x[0-9a-fA-F]+", address) else ""


def target_window():
    address = active_window()
    if not address:
        return 1
    print(json.dumps({"address": address}))
    return 0


def window_exists(address):
    result = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, timeout=2, check=True)
    return any(client.get("address") == address for client in json.loads(result.stdout))


def paste(identifier, address):
    if not re.fullmatch(r"0x[0-9a-fA-F]+", address) or not window_exists(address):
        return 1
    with database() as connection:
        row = connection.execute("SELECT mime, digest, body FROM entries WHERE id = ?", (identifier,)).fetchone()
        if row is None:
            return 1
        mime, digest, body = row
        if hashlib.sha256(body).hexdigest() != digest:
            return 1
        connection.execute("INSERT OR REPLACE INTO suppressed(digest, mime, expires) VALUES (?, ?, ?)", (digest, mime, time.time() + 10))
    provider = subprocess.Popen(["wl-copy", "--foreground", "--type", mime], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    success = False
    try:
        provider.stdin.write(body)
        provider.stdin.close()
        copied = False
        deadline = time.monotonic() + 1.5
        while time.monotonic() < deadline and provider.poll() is None:
            expected = subprocess.run(["wl-paste", "--no-newline", "--type", mime], capture_output=True, timeout=1)
            if expected.returncode == 0 and expected.stdout == body:
                copied = True
                break
            time.sleep(0.05)
        if not copied:
            provider.terminate()
            return 1
        time.sleep(0.15)
        if not window_exists(address):
            return 1
        focus = subprocess.run(["hyprctl", "dispatch", 'hl.dsp.focus({ window = "address:' + address + '" })'], capture_output=True, timeout=2)
        if focus.returncode != 0 or focus.stdout.strip() != b"ok":
            return 1
        deadline = time.monotonic() + 1.5
        while time.monotonic() < deadline:
            if active_window() == address:
                time.sleep(0.12)
                break
            time.sleep(0.05)
        else:
            return 1
        if active_window() != address:
            return 1
        sent = subprocess.run(["ydotool", "key", "-d", "10", "29:1", "47:1", "47:0", "29:0"], capture_output=True, timeout=3)
        if sent.returncode != 0:
            return 1
        with database() as connection:
            connection.execute("UPDATE entries SET created = ? WHERE id = ?", (time.time(), identifier))
        success = True
        print('{"ok": true}')
        return 0
    except (BrokenPipeError, OSError, subprocess.SubprocessError):
        return 1
    finally:
        if not success and provider.poll() is None:
            provider.terminate()


def quick_paste():
    address = active_window()
    if not address:
        return 1
    with database() as connection:
        row = connection.execute("SELECT id FROM entries ORDER BY created DESC, id DESC LIMIT 1").fetchone()
    return paste(row[0], address) if row else 1


def main():
    if len(sys.argv) < 2:
        return 2
    action = sys.argv[1]
    if action == "capture" and len(sys.argv) == 3 and sys.argv[2] in ("text", "image"):
        return capture(sys.argv[2])
    if action == "list" and len(sys.argv) == 2:
        return listing()
    if action == "preview" and len(sys.argv) == 3 and sys.argv[2].isdigit():
        return preview(int(sys.argv[2]))
    if action == "clear-preview" and len(sys.argv) == 2:
        return clear_preview()
    if action == "delete" and len(sys.argv) == 3 and sys.argv[2].isdigit():
        return remove(int(sys.argv[2]))
    if action == "pin" and len(sys.argv) == 4 and sys.argv[2].isdigit() and sys.argv[3] in ("0", "1"):
        return pin(int(sys.argv[2]), sys.argv[3] == "1")
    if action == "target" and len(sys.argv) == 2:
        return target_window()
    if action == "paste" and len(sys.argv) == 4 and sys.argv[2].isdigit():
        return paste(int(sys.argv[2]), sys.argv[3])
    if action == "quick-paste" and len(sys.argv) == 2:
        return quick_paste()
    return 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, sqlite3.Error, ValueError):
        sys.exit(1)
