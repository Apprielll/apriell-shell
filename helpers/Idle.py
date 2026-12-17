import fcntl
import json
import os
import subprocess
import sys
import time
from pathlib import Path


DEVICE = os.environ.get("APRIELL_IDLE_BACKLIGHT_DEVICE", "intel_backlight")
RUNTIME = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")) / "apriell"
STATE = RUNTIME / "idle-brightness.json"
GUARD = RUNTIME / "idle-brightness.lock"


def run(*args):
    return subprocess.run(args, capture_output=True, text=True, check=False)


def brightness(operation, value=None):
    command = ["brightnessctl", "--device", DEVICE, operation]
    if value is not None:
        command.append(str(value))
    result = run(*command)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or result.stdout.strip() or "brightnessctl failed")
    return result.stdout.strip()


def current_brightness():
    return int(brightness("get")), int(brightness("max"))


def write_state(value):
    temporary = STATE.with_suffix(".new")
    descriptor = os.open(temporary, os.O_CREAT | os.O_TRUNC | os.O_WRONLY, 0o600)
    with os.fdopen(descriptor, "w", encoding="utf-8") as stream:
        json.dump(value, stream)
    os.replace(temporary, STATE)


def dim():
    original, maximum = current_brightness()
    percent = max(1, min(100, int(os.environ.get("APRIELL_IDLE_DIM_PERCENT", "20"))))
    target = max(1, round(maximum * percent / 100))
    if STATE.exists():
        saved = json.loads(STATE.read_text(encoding="utf-8"))
        if original == saved.get("dimmed"):
            return
        STATE.unlink()
    if original <= target:
        return
    write_state({"original": original, "dimmed": target})
    try:
        brightness("set", target)
    except Exception:
        STATE.unlink(missing_ok=True)
        raise


def restore():
    if not STATE.exists():
        return
    saved = json.loads(STATE.read_text(encoding="utf-8"))
    current, unused = current_brightness()
    if current == saved["dimmed"]:
        brightness("set", saved["original"])
    STATE.unlink(missing_ok=True)


def secure():
    result = run("qs", "ipc", "-c", "apriell", "call", "lock", "secure")
    return result.returncode == 0 and result.stdout.strip() == "true"


def allow_idle():
    result = run("hyprctl", "-j", "clients")
    if result.returncode:
        return False
    try:
        clients = json.loads(result.stdout)
    except ValueError:
        return False
    if not isinstance(clients, list) or not all(isinstance(client, dict) for client in clients):
        return False
    return not any(client.get("inhibitingIdle") and client.get("mapped", True) for client in clients)


def lock():
    result = run("qs", "ipc", "-c", "apriell", "call", "lock", "lock")
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or "Apriell lock unavailable")
    for unused in range(50):
        if secure():
            return
        time.sleep(0.1)
    raise RuntimeError("Apriell lock did not become secure")


def dpms(action):
    if action == "off" and not secure():
        lock()
    result = run("hyprctl", "eval", f'hl.dsp.dpms({{ action = "{action}" }})')
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or "DPMS command failed")


def suspend():
    lock()
    result = subprocess.run(["systemctl", "suspend-then-hibernate"], check=False)
    if result.returncode:
        raise RuntimeError("Suspend failed")


def main():
    action = sys.argv[1] if len(sys.argv) == 2 else ""
    if action not in {"dim", "restore", "lock", "dpms-off", "dpms-on", "suspend", "allow-idle"}:
        raise ValueError("Unknown idle action")
    if action == "allow-idle":
        if not allow_idle():
            sys.exit(1)
        return
    RUNTIME.mkdir(mode=0o700, parents=True, exist_ok=True)
    descriptor = os.open(GUARD, os.O_CREAT | os.O_RDWR, 0o600)
    with os.fdopen(descriptor, "r+"):
        if action in {"dim", "restore"}:
            fcntl.flock(descriptor, fcntl.LOCK_EX)
        if action == "dim":
            dim()
        elif action == "restore":
            restore()
        elif action == "lock":
            lock()
        elif action == "dpms-off":
            dpms("off")
        elif action == "dpms-on":
            dpms("on")
        else:
            suspend()


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
