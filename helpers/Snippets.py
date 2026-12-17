import hashlib
import json
import os
import re
import sqlite3
import subprocess
import sys
import time
from pathlib import Path


MAX_CONTENT = 128 * 1024
MAX_REQUEST = 512 * 1024
TERMINAL_CLASSES = {
    "foot",
    "kitty",
    "alacritty",
    "org.wezfurlong.wezterm",
    "wezterm",
    "com.mitchellh.ghostty",
    "ghostty",
    "org.gnome.terminal",
    "gnome-terminal-server",
    "konsole",
    "org.kde.konsole",
    "xfce4-terminal",
    "tilix",
    "terminator",
}


def data_directory():
    base = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    return base / "apriell" / "snippets"


def database():
    directory = data_directory()
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    directory.chmod(0o700)
    path = directory / "snippets.sqlite3"
    connection = sqlite3.connect(path, timeout=5)
    connection.execute("PRAGMA busy_timeout=5000")
    connection.execute("PRAGMA journal_mode=DELETE")
    connection.execute("CREATE TABLE IF NOT EXISTS snippets (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, category TEXT NOT NULL, content TEXT NOT NULL, created REAL NOT NULL, updated REAL NOT NULL)")
    connection.execute("CREATE INDEX IF NOT EXISTS snippets_updated ON snippets(updated DESC)")
    connection.commit()
    path.chmod(0o600)
    return connection


def listing():
    with database() as connection:
        rows = connection.execute("SELECT id, name, category, content, created, updated FROM snippets ORDER BY updated DESC, id DESC").fetchall()
    print(json.dumps([dict(zip(("id", "name", "category", "content", "created", "updated"), row)) for row in rows], ensure_ascii=False))
    return 0


def request():
    raw = sys.stdin.buffer.readline(MAX_REQUEST + 1)
    if not raw or len(raw) > MAX_REQUEST or not raw.endswith(b"\n"):
        raise ValueError("Invalid request")
    value = json.loads(raw)
    if not isinstance(value, dict):
        raise ValueError("Invalid request")
    return value


def save():
    value = request()
    identifier = value.get("id")
    name = value.get("name")
    category = value.get("category")
    content = value.get("content")
    if identifier is not None and (type(identifier) is not int or identifier <= 0):
        raise ValueError("Invalid id")
    if not isinstance(name, str) or not isinstance(category, str) or not isinstance(content, str):
        raise ValueError("Invalid fields")
    name = name.strip()
    category = category.strip() or "Text"
    if not name or not content or len(name) > 120 or len(category) > 60 or len(content.encode("utf-8")) > MAX_CONTENT or "\x00" in name + category + content:
        raise ValueError("Invalid fields")
    now = time.time()
    with database() as connection:
        if identifier is None:
            cursor = connection.execute("INSERT INTO snippets(name, category, content, created, updated) VALUES (?, ?, ?, ?, ?)", (name, category, content, now, now))
            identifier = cursor.lastrowid
        else:
            cursor = connection.execute("UPDATE snippets SET name = ?, category = ?, content = ?, updated = ? WHERE id = ?", (name, category, content, now, identifier))
            if cursor.rowcount != 1:
                raise ValueError("Missing snippet")
    print(json.dumps({"ok": True, "id": identifier}))
    return 0


def delete(identifier):
    with database() as connection:
        cursor = connection.execute("DELETE FROM snippets WHERE id = ?", (identifier,))
    if cursor.rowcount != 1:
        return 1
    print('{"ok": true}')
    return 0


def active_window():
    result = subprocess.run(["hyprctl", "activewindow", "-j"], capture_output=True, timeout=2, check=True)
    address = json.loads(result.stdout).get("address", "")
    return address if isinstance(address, str) and re.fullmatch(r"0x[0-9a-fA-F]+", address) else ""


def window_exists(address):
    result = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, timeout=2, check=True)
    return any(client.get("address") == address for client in json.loads(result.stdout))


def window_class(address):
    result = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, timeout=2, check=True)
    return next((client.get("class", "") for client in json.loads(result.stdout) if client.get("address") == address), None)


def paste_keys(window_name):
    keys = ["ydotool", "key", "-d", "10", "29:1"]
    if (window_name or "").lower() in TERMINAL_CLASSES:
        keys += ["42:1", "47:1", "47:0", "42:0"]
    else:
        keys += ["47:1", "47:0"]
    return keys + ["29:0"]


def target():
    address = active_window()
    if not address:
        return 1
    print(json.dumps({"address": address}))
    return 0


def paste(identifier, address):
    if not re.fullmatch(r"0x[0-9a-fA-F]+", address):
        return 1
    target_class = window_class(address)
    if target_class is None:
        return 1
    with database() as connection:
        row = connection.execute("SELECT content FROM snippets WHERE id = ?", (identifier,)).fetchone()
    if row is None:
        return 1
    body = row[0].encode("utf-8")
    digest = hashlib.sha256(body).digest()
    mime = "text/plain;charset=utf-8"
    provider = subprocess.Popen(["wl-copy", "--foreground", "--type", mime], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    success = False
    try:
        provider.stdin.write(body)
        provider.stdin.close()
        copied = False
        deadline = time.monotonic() + 1.5
        while time.monotonic() < deadline and provider.poll() is None:
            actual = subprocess.run(["wl-paste", "--no-newline", "--type", mime], capture_output=True, timeout=1)
            if actual.returncode == 0 and hashlib.sha256(actual.stdout).digest() == digest and actual.stdout == body:
                copied = True
                break
            time.sleep(0.05)
        if not copied or not window_exists(address):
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
        sent = subprocess.run(paste_keys(target_class), capture_output=True, timeout=3)
        if sent.returncode != 0:
            return 1
        success = True
        print('{"ok": true}')
        return 0
    except (BrokenPipeError, OSError, subprocess.SubprocessError):
        return 1
    finally:
        if not success and provider.poll() is None:
            provider.terminate()


def main():
    if len(sys.argv) < 2:
        return 2
    action = sys.argv[1]
    if action == "list" and len(sys.argv) == 2:
        return listing()
    if action == "save" and len(sys.argv) == 2:
        return save()
    if action == "delete" and len(sys.argv) == 3 and sys.argv[2].isdigit():
        return delete(int(sys.argv[2]))
    if action == "target" and len(sys.argv) == 2:
        return target()
    if action == "paste" and len(sys.argv) == 4 and sys.argv[2].isdigit():
        return paste(int(sys.argv[2]), sys.argv[3])
    return 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, sqlite3.Error, ValueError, UnicodeError, subprocess.SubprocessError):
        sys.exit(1)
