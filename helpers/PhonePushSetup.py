import getpass
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path


CONFIG = Path.home() / ".config/apriell/phone-push.json"


def api(token, method, params=None):
    url = "https://api.telegram.org/bot" + token + "/" + method
    data = urllib.parse.urlencode(params).encode("utf-8") if params is not None else None
    request = urllib.request.Request(url, data=data)
    with urllib.request.urlopen(request, timeout=15) as response:
        value = json.load(response)
    if value.get("ok") is not True:
        raise ValueError("Telegram rejected the request")
    return value.get("result")


def private_chat(updates):
    chats = set()
    for update in updates:
        message = update.get("message") or {}
        chat = message.get("chat") or {}
        if chat.get("type") == "private" and isinstance(chat.get("id"), int) and chat["id"] > 0:
            chats.add(chat["id"])
    return next(iter(chats)) if len(chats) == 1 else None


def clear_token_clipboard(token):
    if not token:
        return
    try:
        current = subprocess.run(["wl-paste", "--no-newline", "--type", "text"], capture_output=True, timeout=2, check=False)
        if current.returncode == 0 and token.encode("utf-8") in current.stdout:
            subprocess.run(["wl-copy", "--clear"], capture_output=True, timeout=2, check=False)
    except (OSError, subprocess.SubprocessError):
        pass


def main():
    if CONFIG.exists():
        print("Phone push is already configured. No file was changed.")
        return 1
    token = getpass.getpass("Paste the BotFather token here (hidden): ").strip()
    clear_token_clipboard(token)
    if not re.fullmatch(r"[0-9]+:[A-Za-z0-9_-]{20,}", token):
        print("The token format is invalid.")
        return 1
    bot = api(token, "getMe")
    if not isinstance(bot, dict) or not bot.get("is_bot"):
        print("Telegram did not recognize a bot account.")
        return 1
    username = bot.get("username")
    if not isinstance(username, str) or not re.fullmatch(r"[A-Za-z0-9_]{5,32}", username):
        print("Telegram did not return a usable bot username.")
        return 1
    print(f"Open https://t.me/{username} on your phone, tap Start, and send /start if prompted. Waiting up to 60 seconds.", flush=True)
    deadline = time.monotonic() + 60
    chat_id = None
    while time.monotonic() < deadline:
        updates = api(token, "getUpdates", {"timeout": 10})
        if isinstance(updates, list):
            chat_id = private_chat(updates)
        if chat_id is not None:
            break
    if chat_id is None:
        print(f"No single private chat was found. Open https://t.me/{username}, tap Start, then run this setup again. No file was written.")
        return 1
    CONFIG.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    os.chmod(CONFIG.parent, 0o700)
    temporary = CONFIG.with_suffix(".new")
    descriptor = os.open(temporary, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as stream:
            json.dump({"provider": "telegram", "token": token, "chat_id": chat_id}, stream)
            stream.write("\n")
        os.replace(temporary, CONFIG)
    except BaseException:
        temporary.unlink(missing_ok=True)
        raise
    api(token, "sendMessage", {"chat_id": chat_id, "text": "Apriell phone alerts are configured. A long command will notify this chat when the desktop is idle."})
    print("Configured. A test message was sent to your private chat.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, urllib.error.URLError):
        print("Setup could not reach Telegram or save the private config. No token was printed.")
        sys.exit(1)
