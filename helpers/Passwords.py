import hashlib
import getpass
import json
import os
import re
import secrets
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import gi

gi.require_version("Secret", "1")
from gi.repository import Secret


COLLECTION = "Login"
KIND = "apriell-password-v1"
ADDRESS = re.compile(r"0x[0-9a-fA-F]+\Z")


def service():
    return Secret.Service.get_sync(Secret.ServiceFlags.LOAD_COLLECTIONS, None)


def collection(svc):
    svc.load_collections_sync(None)
    return next((item for item in svc.get_collections() if item.get_label() == COLLECTION), None)


def matching_items(svc, vault):
    vault.load_items_sync(None)
    tagged = svc.search_sync(None, {"application": KIND}, Secret.SearchFlags.ALL, None)
    prefix = vault.get_object_path() + "/"
    candidates = {item.get_object_path(): item for item in vault.get_items() + tagged if item.get_object_path().startswith(prefix)}
    return [item for item in candidates.values() if item.get_attributes().get("application") == KIND or (item.get_attributes().get("xdg:schema") == "org.freedesktop.Secret.Generic" and (item.get_attributes().get("username") or item.get_label().startswith("Password for ")))]


def entries(svc, vault):
    result = []
    for item in matching_items(svc, vault):
        attrs = item.get_attributes()
        result.append({"id": item.get_object_path(), "name": item.get_label(), "username": attrs.get("username", ""), "website": attrs.get("website", attrs.get("service", ""))})
    return sorted(result, key=lambda item: item["name"].casefold())


def state():
    svc = service()
    vault = collection(svc)
    if vault is None:
        print(json.dumps({"status": "missing", "entries": [], "autoType": auto_type_sequence()}))
    elif vault.get_locked():
        print(json.dumps({"status": "locked", "entries": [], "autoType": auto_type_sequence()}))
    else:
        print(json.dumps({"status": "unlocked", "entries": entries(svc, vault), "autoType": auto_type_sequence()}, ensure_ascii=False))
    return 0


def set_lock(locked):
    svc = service()
    vault = collection(svc)
    if vault is None:
        return 1
    if locked:
        svc.lock_sync([vault], None)
    else:
        svc.unlock_sync([vault], None)
    return state()


def add():
    value = json.loads(sys.stdin.buffer.readline(65537))
    if not isinstance(value, dict):
        return 1
    name = value.get("name")
    username = value.get("username")
    website = value.get("website")
    password = value.get("password")
    if not all(isinstance(item, str) for item in (name, username, website, password)) or not name.strip() or not password or any(len(item) > 4096 for item in (name, username, website, password)):
        return 1
    vault = collection(service())
    if vault is None or vault.get_locked():
        return 1
    attrs = {"application": KIND, "username": username, "website": website}
    secret = Secret.Value.new(password, -1, "text/plain")
    Secret.Item.create_sync(vault, None, attrs, name.strip(), secret, Secret.ItemCreateFlags.NONE, None)
    return 0


def add_interactive():
    name = input("Entry name: ")
    username = input("Username: ")
    website = input("Website: ")
    password = getpass.getpass("Password: ")
    vault = collection(service())
    if vault is None or vault.get_locked() or not name.strip() or not password:
        return 1
    attrs = {"application": KIND, "username": username, "website": website}
    Secret.Item.create_sync(vault, None, attrs, name.strip(), Secret.Value.new(password, -1, "text/plain"), Secret.ItemCreateFlags.NONE, None)
    return 0


def reveal(text):
    gi.require_version("Gtk", "4.0")
    from gi.repository import Gtk, GLib
    application = Gtk.Application(application_id="local.apriell.password.reveal")

    def activate(app):
        window = Gtk.ApplicationWindow(application=app)
        window.set_title("Apriell Password")
        window.set_default_size(380, 110)
        label = Gtk.Label(label=text)
        label.set_selectable(False)
        window.set_child(label)
        window.present()
        GLib.timeout_add_seconds(10, window.close)

    application.connect("activate", activate)
    application.run([])
    return 0


def active_window():
    result = subprocess.run(["hyprctl", "activewindow", "-j"], capture_output=True, timeout=2, check=True)
    address = json.loads(result.stdout).get("address", "")
    return address if isinstance(address, str) and ADDRESS.fullmatch(address) else ""


def window_exists(address):
    result = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, timeout=2, check=True)
    return any(client.get("address") == address for client in json.loads(result.stdout))


def focus(address):
    if not ADDRESS.fullmatch(address) or not window_exists(address):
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


def typed(text):
    result = subprocess.run(["ydotool", "type", "--file", "-"], input=text.encode("utf-8"), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=8)
    return result.returncode == 0


def tab():
    result = subprocess.run(["ydotool", "key", "15:1", "15:0"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2)
    return result.returncode == 0


def enter():
    result = subprocess.run(["ydotool", "key", "28:1", "28:0"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2)
    return result.returncode == 0


def token_path():
    base = Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "apriell" / "passwords"
    base.mkdir(parents=True, mode=0o700, exist_ok=True)
    base.chmod(0o700)
    return base / "clipboard-token"


def set_token(token):
    path = token_path()
    descriptor, temporary = tempfile.mkstemp(prefix="clipboard-", dir=path.parent)
    try:
        with os.fdopen(descriptor, "w", encoding="ascii") as stream:
            stream.write(token)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def current_token(token):
    try:
        return token_path().read_text(encoding="ascii") == token
    except OSError:
        return False


def auto_type_sequence():
    sequence = os.environ.get("APRIELL_PASSWORD_AUTOTYPE", "username,tab,password").split(",")
    return sequence if 0 < len(sequence) <= 10 and all(step in ("username", "password", "tab", "enter") for step in sequence) else []


def clear_after(digest, token):
    time.sleep(30)
    if not current_token(token):
        return 0
    current = subprocess.run(["wl-paste", "--no-newline", "--type", "text/plain"], capture_output=True, timeout=3)
    if current_token(token) and current.returncode == 0 and hashlib.sha256(current.stdout).hexdigest() == digest:
        subprocess.run(["wl-copy", "--clear"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=3)
    if current_token(token):
        token_path().unlink(missing_ok=True)
    return 0


def copy(text):
    body = text.encode("utf-8")
    result = subprocess.run(["wl-copy", "--sensitive", "--type", "text/plain;charset=utf-8"], input=body, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=3)
    if result.returncode != 0:
        return False
    digest = hashlib.sha256(body).hexdigest()
    token = secrets.token_hex(16)
    set_token(token)
    subprocess.Popen([sys.executable, __file__, "clear-after", digest, token], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    return True


def act(identifier, action, address):
    svc = service()
    vault = collection(svc)
    if vault is None or vault.get_locked():
        return 1
    match = next((item for item in matching_items(svc, vault) if item.get_object_path() == identifier), None)
    if match is None or not match.load_secret_sync(None):
        return 1
    password = match.get_secret().get_text()
    username = match.get_attributes().get("username", "")
    if action == "reveal":
        return reveal(password)
    if action == "copy-user":
        return 0 if copy(username) else 1
    if action == "copy-pass":
        return 0 if copy(password) else 1
    if not focus(address):
        return 1
    if action == "user":
        return 0 if typed(username) else 1
    if action == "pass":
        return 0 if typed(password) else 1
    if action == "auto":
        sequence = auto_type_sequence()
        if not sequence:
            return 1
        for step in sequence:
            if not (tab() if step == "tab" else enter() if step == "enter" else typed(username if step == "username" else password)):
                return 1
        return 0
    return 2


def main():
    args = sys.argv[1:]
    if args == ["state"]:
        return state()
    if args == ["unlock"]:
        return set_lock(False)
    if args == ["lock"]:
        return set_lock(True)
    if args == ["target"]:
        print(json.dumps({"address": active_window()}))
        return 0
    if args == ["add"]:
        return add()
    if args == ["add-interactive"]:
        return add_interactive()
    if len(args) == 4 and args[0] == "act" and args[2] in ("user", "pass", "auto", "copy-user", "copy-pass", "reveal"):
        return act(args[1], args[2], args[3])
    if len(args) == 3 and args[0] == "clear-after" and re.fullmatch(r"[0-9a-f]{64}", args[1]) and re.fullmatch(r"[0-9a-f]{32}", args[2]):
        return clear_after(args[1], args[2])
    return 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, TypeError, subprocess.SubprocessError, gi.repository.GLib.Error):
        sys.exit(1)
