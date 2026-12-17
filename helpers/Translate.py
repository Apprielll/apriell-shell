import hashlib
import html
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from functools import lru_cache
from html.parser import HTMLParser
from pathlib import Path
from ClipboardHistory import database


MYMEMORY = "https://api.mymemory.translated.net/get"
APERTIUM = "https://apertium.org/apy"
DICTIONARY = "https://api.dictionaryapi.dev/api/v2/entries"
WIKTIONARY = "https://en.wiktionary.org/api/rest_v1/page/definition"
ADDRESS = re.compile(r"0x[0-9a-fA-F]+\Z")
CODE = re.compile(r"[a-z]{2,3}(?:[-_][a-z0-9]{1,20}){0,3}\Z", re.IGNORECASE)
ISO_FILE = Path("/usr/share/iso-codes/json/iso_639-3.json")
MAX_SELECTION = 4000
MAX_REQUEST = 16000


class PublicError(Exception):
    pass


class PlainText(HTMLParser):
    def __init__(self):
        super().__init__()
        self.parts = []

    def handle_data(self, data):
        self.parts.append(data)

    def result(self):
        return html.unescape("".join(self.parts)).strip()


def plain(value):
    parser = PlainText()
    parser.feed(value if isinstance(value, str) else "")
    return parser.result()


@lru_cache(maxsize=1)
def iso_languages():
    rows = json.loads(ISO_FILE.read_text(encoding="utf-8"))["639-3"]
    by_two = {item["alpha_2"]: item for item in rows if item.get("alpha_2")}
    by_three = {item["alpha_3"]: item for item in rows}
    return by_two, by_three


def code_two(code):
    by_two, by_three = iso_languages()
    return by_three.get(code, {}).get("alpha_2", code) if code not in by_two else code


def code_three(code):
    by_two, _ = iso_languages()
    return by_two.get(code, {}).get("alpha_3", code)


def http_json(url, form=None, limit=1200000):
    data = urllib.parse.urlencode(form).encode("utf-8") if form is not None else None
    headers = {"User-Agent": "ApriellShell/0.1 (personal desktop translator)", "Accept": "application/json"}
    request = urllib.request.Request(url, data=data, headers=headers)
    with urllib.request.urlopen(request, timeout=8) as response:
        body = response.read(limit + 1)
    if len(body) > limit:
        raise PublicError("Provider response too large")
    return json.loads(body)


def cache_path():
    base = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "apriell" / "translate"
    base.mkdir(parents=True, mode=0o700, exist_ok=True)
    base.chmod(0o700)
    return base / "languages.json"


def fetch_languages():
    path = cache_path()
    if path.is_file() and time.time() - path.stat().st_mtime < 24 * 3600:
        cached = json.loads(path.read_text(encoding="utf-8"))
        if cached.get("version") == 2:
            return cached
    try:
        pairs_response = http_json(APERTIUM + "/listPairs")
        names_response = http_json(APERTIUM + "/listLanguageNames?locale=en")
        pairs = pairs_response.get("responseData", [])
        names = names_response if isinstance(names_response, dict) else {}
        if not isinstance(pairs, list) or not pairs:
            raise PublicError("Language list unavailable")
        by_two, by_three = iso_languages()
        listed = set()
        clean_pairs = []
        for pair in pairs:
            source = pair.get("sourceLanguage", "")
            target = pair.get("targetLanguage", "")
            if isinstance(source, str) and isinstance(target, str) and CODE.fullmatch(source) and CODE.fullmatch(target):
                clean_pairs.append([source, target])
                listed.add(target)
        languages = []
        for code, info in by_two.items():
            languages.append({"code": code, "name": info["name"], "apertium": info["alpha_3"] in listed})
        for code in listed:
            if code in by_three and not by_three[code].get("alpha_2"):
                languages.append({"code": code, "name": names.get(code, by_three[code]["name"]), "apertium": True})
            elif code not in by_three and code not in by_two:
                languages.append({"code": code, "name": names.get(code, code.replace("_", " ")), "apertium": True})
        languages.sort(key=lambda row: row["name"].casefold())
        result = {"languages": languages, "pairs": clean_pairs, "stale": False, "version": 2}
        temporary = path.with_suffix(".tmp")
        temporary.write_text(json.dumps(result, ensure_ascii=False), encoding="utf-8")
        temporary.chmod(0o600)
        temporary.replace(path)
        return result
    except (OSError, ValueError, urllib.error.URLError, json.JSONDecodeError, PublicError):
        if path.is_file():
            result = json.loads(path.read_text(encoding="utf-8"))
            result["stale"] = True
            return result
        by_two, _ = iso_languages()
        languages = sorted(({"code": code, "name": item["name"], "apertium": False} for code, item in by_two.items()), key=lambda row: row["name"].casefold())
        return {"languages": languages, "pairs": [], "stale": True}


def active_window():
    result = subprocess.run(["hyprctl", "activewindow", "-j"], capture_output=True, timeout=2, check=True)
    address = json.loads(result.stdout).get("address", "")
    return address if isinstance(address, str) and ADDRESS.fullmatch(address) else ""


def window_exists(address):
    result = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, timeout=2, check=True)
    return any(item.get("address") == address for item in json.loads(result.stdout))


def focused(address):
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


def primary_text():
    result = subprocess.run(["wl-paste", "--primary", "--no-newline", "--type", "text/plain"], capture_output=True, timeout=2)
    if result.returncode != 0 or not result.stdout:
        return ""
    if len(result.stdout) > MAX_SELECTION or b"\x00" in result.stdout:
        raise PublicError("Selection is too long or unsupported")
    return result.stdout.decode("utf-8")


def selection_via_copy(address):
    if not address or active_window() != address:
        return ""
    snapshot = clipboard_snapshot()
    started = time.time()
    marker = os.urandom(24).hex().encode("ascii")
    sentinel = offer(marker)
    body = b""
    try:
        sent = subprocess.run(["ydotool", "key", "-d", "10", "29:1", "46:1", "46:0", "29:0"], capture_output=True, timeout=3)
        if sent.returncode != 0:
            raise PublicError("Selection capture unavailable")
        time.sleep(0.18)
        current = subprocess.run(["wl-paste", "--no-newline", "--type", "text/plain"], capture_output=True, timeout=2)
        body = current.stdout if current.returncode == 0 and current.stdout != marker else b""
        if len(body) > MAX_SELECTION or b"\x00" in body:
            body = b""
    finally:
        if snapshot is None:
            subprocess.run(["wl-copy", "--clear"], capture_output=True, timeout=2)
        else:
            suppress_history(snapshot[1], started)
            offer(snapshot[1], snapshot[0])
        if body:
            suppress_history(body, started)
        if sentinel.poll() is None:
            sentinel.terminate()
    return body.decode("utf-8") if body else ""


def suppress_history(body, started):
    digest = hashlib.sha256(body).hexdigest()
    with database() as connection:
        connection.execute("INSERT OR REPLACE INTO suppressed(digest, mime, expires) VALUES (?, ?, ?)", (digest, "text/plain;charset=utf-8", time.time() + 10))
        connection.execute("DELETE FROM entries WHERE digest = ? AND mime = ? AND created >= ? AND pinned = 0", (digest, "text/plain;charset=utf-8", started))


def capture():
    address = active_window()
    try:
        selected = primary_text()
    except (UnicodeError, PublicError):
        selected = ""
    if not selected and address:
        try:
            selected = selection_via_copy(address)
        except (UnicodeError, PublicError, OSError, subprocess.SubprocessError):
            selected = ""
    print(json.dumps({"address": address, "text": selected, "selected": bool(selected.strip()), "error": "" if selected.strip() else "Select text in an app or paste text here"}, ensure_ascii=False))
    return 0


def detect(value):
    text = selected_text(value.get("text"))
    source = identify_apertium(text)
    print(json.dumps({"ok": True, "detected": code_two(source)}))
    return 0


def request():
    raw = sys.stdin.buffer.readline(MAX_REQUEST + 1)
    if not raw or len(raw) > MAX_REQUEST or not raw.endswith(b"\n"):
        raise PublicError("Invalid request")
    value = json.loads(raw)
    if not isinstance(value, dict):
        raise PublicError("Invalid request")
    return value


def selected_text(value, maximum=MAX_SELECTION):
    if not isinstance(value, str) or not value.strip() or "\x00" in value or len(value.encode("utf-8")) > maximum:
        raise PublicError("Text is empty or too long")
    return value


def provider_code(value, allow_auto=False):
    if allow_auto and value == "auto":
        return value
    if not isinstance(value, str) or not CODE.fullmatch(value.lower()):
        raise PublicError("Invalid language code")
    return value.lower()


def mymemory(text, source, target):
    if len(text.encode("utf-8")) > 500:
        raise PublicError("MyMemory accepts at most 500 UTF-8 bytes")
    source_code = "autodetect" if source == "auto" else code_two(source)
    target_code = code_two(target)
    url = MYMEMORY + "?" + urllib.parse.urlencode({"q": text, "langpair": source_code + "|" + target_code})
    result = http_json(url)
    if result.get("responseStatus") != 200:
        raise PublicError("MyMemory did not support this request")
    response = result.get("responseData", {})
    translated = html.unescape(response.get("translatedText", ""))
    if not isinstance(translated, str) or not translated.strip():
        raise PublicError("MyMemory returned no translation")
    detected = response.get("detectedLanguage", "") if source == "auto" else source_code
    return {"text": translated, "detected": detected or "", "provider": "MyMemory"}


def identify_apertium(text):
    result = http_json(APERTIUM + "/identifyLang?" + urllib.parse.urlencode({"q": text}))
    if not isinstance(result, dict) or not result:
        raise PublicError("Source language could not be detected")
    code, score = max(result.items(), key=lambda item: item[1] if isinstance(item[1], (int, float)) else -1)
    if not isinstance(score, (int, float)) or score < 0.5:
        raise PublicError("Source language uncertain; choose it manually")
    return code


def apertium(text, source, target):
    source_code = identify_apertium(text) if source == "auto" else code_three(source)
    target_code = code_three(target)
    pairs = fetch_languages()["pairs"]
    pair = next((item for item in pairs if item[0].lower() == source_code.lower() and item[1].lower() == target_code.lower()), None)
    if pair is None:
        raise PublicError("Apertium has no pair for these languages")
    result = http_json(APERTIUM + "/translate", {"q": text, "langpair": pair[0] + "|" + pair[1], "markUnknown": "no"})
    if result.get("responseStatus") != 200:
        raise PublicError("Apertium translation unavailable")
    translated = result.get("responseData", {}).get("translatedText", "")
    if not isinstance(translated, str) or not translated.strip():
        raise PublicError("Apertium returned no translation")
    return {"text": translated, "detected": code_two(source_code), "provider": "Apertium"}


def translate(value):
    text = selected_text(value.get("text"))
    target = provider_code(value.get("target"))
    source = provider_code(value.get("source", "auto"), True)
    provider = value.get("provider", "auto")
    if provider not in ("auto", "mymemory", "apertium"):
        raise PublicError("Unknown translation provider")
    attempts = ("mymemory", "apertium") if provider == "auto" else (provider,)
    failures = []
    for candidate in attempts:
        try:
            result = mymemory(text, source, target) if candidate == "mymemory" else apertium(text, source, target)
            print(json.dumps({"ok": True, **result}, ensure_ascii=False))
            return 0
        except (PublicError, OSError, ValueError, urllib.error.URLError, TimeoutError):
            failures.append(candidate)
    print(json.dumps({"ok": False, "error": "No free provider could translate this text for the selected pair", "attempted": failures}))
    return 0


def dictionary_api(word):
    result = http_json(DICTIONARY + "/en/" + urllib.parse.quote(word, safe=""))
    if not isinstance(result, list) or not result:
        raise PublicError("No dictionary entry")
    first = result[0]
    meanings = []
    synonyms = []
    antonyms = []
    for entry in result:
        for meaning in entry.get("meanings", []):
            pos = meaning.get("partOfSpeech", "")
            synonyms.extend(meaning.get("synonyms", []))
            antonyms.extend(meaning.get("antonyms", []))
            for definition in meaning.get("definitions", []):
                if len(meanings) >= 12:
                    break
                meanings.append({"partOfSpeech": pos, "definition": definition.get("definition", ""), "example": definition.get("example", "")})
                synonyms.extend(definition.get("synonyms", []))
                antonyms.extend(definition.get("antonyms", []))
    if not meanings:
        raise PublicError("No dictionary entry")
    return {"ok": True, "provider": "Dictionary API", "word": first.get("word", word), "phonetic": first.get("phonetic", "") or next((item.get("text", "") for item in first.get("phonetics", []) if item.get("text")), ""), "meanings": meanings, "synonyms": list(dict.fromkeys(synonyms))[:12], "antonyms": list(dict.fromkeys(antonyms))[:12]}


def wiktionary(word, source):
    result = http_json(WIKTIONARY + "/" + urllib.parse.quote(word, safe=""))
    code = code_two(source)
    groups = result.get(code, [])
    if not groups:
        raise PublicError("No dictionary entry for this language")
    meanings = []
    for group in groups:
        for definition in group.get("definitions", []):
            if len(meanings) >= 12:
                break
            examples = definition.get("parsedExamples", []) or definition.get("examples", [])
            first_example = examples[0] if examples else ""
            example = plain(first_example.get("example", "")) if isinstance(first_example, dict) else plain(first_example)
            meanings.append({"partOfSpeech": group.get("partOfSpeech", ""), "definition": plain(definition.get("definition", "")), "example": example})
    if not meanings:
        raise PublicError("No dictionary entry")
    return {"ok": True, "provider": "Wiktionary", "word": word, "phonetic": "", "meanings": meanings, "synonyms": [], "antonyms": []}


def dictionary(value):
    word = selected_text(value.get("text"), 200).strip()
    source = provider_code(value.get("source", "auto"), True)
    if len(word.split()) > 3:
        raise PublicError("Select a word or short phrase")
    if source == "auto":
        try:
            result = dictionary_api(word)
            result["detected"] = "en"
            print(json.dumps(result, ensure_ascii=False))
            return 0
        except (PublicError, OSError, ValueError, urllib.error.URLError, TimeoutError):
            try:
                source = identify_apertium(word)
            except (PublicError, OSError, ValueError, urllib.error.URLError, TimeoutError):
                raise PublicError("Choose the source language for this dictionary lookup")
    attempts = (dictionary_api, lambda item: wiktionary(item, source)) if code_two(source) == "en" else (lambda item: wiktionary(item, source),)
    for candidate in attempts:
        try:
            result = candidate(word)
            result["detected"] = code_two(source)
            print(json.dumps(result, ensure_ascii=False))
            return 0
        except (PublicError, OSError, ValueError, urllib.error.URLError, urllib.error.HTTPError, TimeoutError):
            continue
    print(json.dumps({"ok": False, "error": "No dictionary entry found or provider unavailable"}))
    return 0


def offer(body, mime="text/plain;charset=utf-8"):
    provider = subprocess.Popen(["wl-copy", "--foreground", "--sensitive", "--type", mime], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    provider.stdin.write(body)
    provider.stdin.close()
    deadline = time.monotonic() + 2
    while time.monotonic() < deadline and provider.poll() is None:
        actual = subprocess.run(["wl-paste", "--no-newline", "--type", mime], capture_output=True, timeout=1)
        if actual.returncode == 0 and actual.stdout == body:
            return provider
        time.sleep(0.05)
    provider.terminate()
    raise PublicError("Clipboard unavailable")


def copy(value):
    text = selected_text(value.get("text"))
    offer(text.encode("utf-8"))
    print('{"ok": true}')
    return 0


def clipboard_snapshot():
    types = subprocess.run(["wl-paste", "--list-types"], capture_output=True, timeout=2)
    if types.returncode != 0:
        return None
    offered = types.stdout.decode("ascii", "ignore").splitlines()
    mime = next((item for item in ("text/plain;charset=utf-8", "text/plain", "image/png", "image/jpeg") if item in offered), None)
    if mime is None:
        raise PublicError("Current clipboard type cannot be restored")
    content = subprocess.run(["wl-paste", "--no-newline", "--type", mime], capture_output=True, timeout=2)
    if content.returncode != 0 or len(content.stdout) > 8 * 1024 * 1024:
        raise PublicError("Current clipboard cannot be restored")
    return mime, content.stdout


def replace(value):
    text = selected_text(value.get("text"))
    original = selected_text(value.get("original"))
    address = value.get("address", "")
    if not isinstance(address, str) or not ADDRESS.fullmatch(address) or not window_exists(address):
        raise PublicError("Original window unavailable")
    if not focused(address):
        raise PublicError("Original window unavailable")
    primary = primary_text()
    if primary != original and selection_via_copy(address) != original:
        raise PublicError("Original selection changed; replacement cancelled")
    snapshot = clipboard_snapshot()
    body = text.encode("utf-8")
    provider = offer(body)
    try:
        result = subprocess.run(["ydotool", "key", "-d", "10", "29:1", "47:1", "47:0", "29:0"], capture_output=True, timeout=3)
        if result.returncode != 0:
            raise PublicError("Could not replace selection")
        time.sleep(0.25)
        current = subprocess.run(["wl-paste", "--no-newline", "--type", "text/plain"], capture_output=True, timeout=2)
        if current.returncode == 0 and current.stdout == body:
            if snapshot is None:
                subprocess.run(["wl-copy", "--clear"], capture_output=True, timeout=2)
            else:
                offer(snapshot[1], snapshot[0])
    finally:
        if provider.poll() is None:
            provider.terminate()
    print('{"ok": true}')
    return 0


def main():
    if len(sys.argv) != 2:
        return 2
    action = sys.argv[1]
    if action == "languages":
        print(json.dumps(fetch_languages(), ensure_ascii=False))
        return 0
    if action == "capture":
        return capture()
    if action == "translate":
        return translate(request())
    if action == "detect":
        return detect(request())
    if action == "dictionary":
        return dictionary(request())
    if action == "copy":
        return copy(request())
    if action == "replace":
        return replace(request())
    return 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except PublicError as error:
        print(json.dumps({"ok": False, "error": str(error)}))
        sys.exit(1)
    except (OSError, ValueError, TypeError, KeyError, UnicodeError, urllib.error.URLError, subprocess.SubprocessError):
        print('{"ok": false, "error": "Operation unavailable"}')
        sys.exit(1)
