import re
import shutil
import sys

from CodexPrompt import ask


def fail(message):
    print(message, file=sys.stderr)
    raise SystemExit(1)


def main():
    request = sys.stdin.read(4097)
    if not request.strip() or len(request) > 4096:
        fail("Enter a request of at most 4096 characters.")
    if re.search(r"(?i)password|passwd|api[_ -]?key|secret|token|private[_ -]?key", request):
        fail("Remove credentials from the request.")

    available = ", ".join(name for name in ("dust", "ncdu", "rg") if shutil.which(name))
    prompt = "Return one short, efficient Linux Zsh command only. No prose, markdown, variables, conditionals, fallback branches, or helper scripts. Do not use tools, inspect files, or run the command. Keep cwd unchanged. Search the current directory unless the request explicitly asks about the whole device/system. Avoid sudo and destructive actions unless requested. For bulk work, use native bulk options, safe filenames, and no per-file subprocesses. Use readable output for direct terminal display; use NUL delimiters only when piping filenames. For whole-device folder sizes, use installed dust on / for a concise top-level overview; avoid -x because it may omit /home on a separate mount. A full size scan still takes time. Installed optional tools: " + available + ". Prefer the simplest correct command under 180 characters.\nRequest: " + request.strip()
    try:
        command = ask(prompt)
    except RuntimeError:
        fail("Codex command generation unavailable or timed out.")

    if command.startswith("```"):
        lines = command.splitlines()
        if len(lines) == 3 and lines[2].strip() == "```":
            command = lines[1].strip()
    if not command or len(command) > 2048 or any(ord(char) < 32 or ord(char) == 127 for char in command) or command.startswith(("$ ", "?? ")):
        fail("Provider did not return one safe editable command line.")
    if re.search(r"(^|[;&| ])(cd|pushd|popd)(\s|$)", command):
        fail("Provider returned a command that changes the working directory.")
    if re.search(r"(?i)(password|passwd|api[_ -]?key|secret|token|private[_ -]?key)\s*[:=]\s*\S+", command):
        fail("Provider returned credential-like text.")

    warnings = []
    if re.search(r"(^|[;&| ])(sudo|doas)(\s|$)", command):
        warnings.append("ELEVATED")
    risk_text = re.sub(r"\(\(.*?\)\)", "", command)
    if re.search(r"(^|[;&| ])(rm|rmdir|dd|mkfs(?:\.[\w]+)?|wipefs|shred|truncate|pacman)(\s|$)|\b(git\s+(?:reset|clean|push\s+--force))\b|\s>\s*[^&]", risk_text):
        warnings.append("DESTRUCTIVE")
    if re.search(r"(^|[;&| ])(du|dust|ncdu)(\s|$)", command):
        warnings.append("DISK_SCAN")
    print(",".join(warnings) or "REVIEW")
    print(command)


if __name__ == "__main__":
    main()
