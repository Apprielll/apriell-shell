import hashlib
import json
import os
import re
import sqlite3
import subprocess
import sys
import tempfile
from pathlib import Path

from ClipboardHistory import database


MAX_QR_BYTES = 320
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
SENSITIVE = re.compile(r"(?:-----BEGIN [^-]*PRIVATE KEY-----|(?:password|passwd|api[_ -]?key|secret|access[_ -]?token)\s*[:=]|otpauth://)", re.IGNORECASE)


class QrError(Exception):
    pass


def runtime_directory():
    base = Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "apriell" / "clipboard-qr"
    base.mkdir(parents=True, mode=0o700, exist_ok=True)
    base.chmod(0o700)
    return base


def clear(keep=None):
    directory = runtime_directory()
    for path in directory.glob("qr-*.png"):
        if path.is_file() and path != keep:
            path.unlink()
    return 0


def encode(identifier):
    with database() as connection:
        row = connection.execute("SELECT mime, size, digest, body FROM entries WHERE id = ?", (identifier,)).fetchone()
    if row is None:
        raise QrError("Clipboard entry is no longer available")
    mime, size, digest, body = row
    if not mime.startswith("text/plain"):
        raise QrError("QR is available for text and links only")
    if size > MAX_QR_BYTES or len(body) > MAX_QR_BYTES:
        raise QrError("Text exceeds the 320-byte QR preview limit")
    if not body or b"\x00" in body or hashlib.sha256(body).hexdigest() != digest:
        raise QrError("Clipboard entry is unavailable")
    try:
        value = body.decode("utf-8")
    except UnicodeDecodeError:
        raise QrError("Text is not valid Unicode")
    if not value.strip():
        raise QrError("Empty text cannot be shown as QR")
    if SENSITIVE.search(value):
        raise QrError("Sensitive text cannot be shown as QR")
    result = subprocess.run(["qrencode", "-t", "PNG", "-l", "M", "-m", "4", "-s", "6", "-o", "-"], input=body, capture_output=True, timeout=6)
    if result.returncode != 0 or not result.stdout.startswith(PNG_SIGNATURE):
        raise QrError("Local QR encoder unavailable")
    directory = runtime_directory()
    descriptor, temporary = tempfile.mkstemp(prefix=".qr-", suffix=".png", dir=directory)
    path = directory / ("qr-" + str(identifier) + ".png")
    try:
        with os.fdopen(descriptor, "wb") as output:
            output.write(result.stdout)
        os.chmod(temporary, 0o600)
        os.replace(temporary, path)
        clear(path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)
    print(json.dumps({"ok": True, "id": identifier, "path": path.as_uri(), "bytes": size}))
    return 0


def main():
    if len(sys.argv) == 2 and sys.argv[1] == "clear":
        return clear()
    if len(sys.argv) == 3 and sys.argv[1] == "encode" and sys.argv[2].isdigit():
        return encode(int(sys.argv[2]))
    return 2


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except QrError as error:
        print(json.dumps({"ok": False, "error": str(error)}))
        raise SystemExit(1)
    except (OSError, ValueError, sqlite3.Error, subprocess.SubprocessError):
        print('{"ok": false, "error": "QR preview unavailable"}')
        raise SystemExit(1)
