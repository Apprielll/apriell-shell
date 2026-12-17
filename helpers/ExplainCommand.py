import re
import sys

from CodexPrompt import ask


def fail(message):
    print(message, file=sys.stderr)
    raise SystemExit(1)


def main():
    command = sys.stdin.read(4097)
    if not command.strip() or len(command) > 4096:
        fail("Enter a command of at most 4096 characters.")
    if re.search(r"(?i)password|passwd|secret|token|api[_ -]?key|authorization|bearer|private[_ -]?key", command):
        fail("Remove credentials before requesting an explanation.")

    prompt = "Explain this Linux Zsh input for review before execution. Do not use tools, inspect files, or execute the command. Use concise plain text with sections Purpose, Parts, and Risk. Explain every meaningful flag and argument. Explain pipes, redirects, and chained commands when present, including their order and whether a failure can be masked. Identify deletion, overwrite, privilege escalation, network transfer, and other material risks. If unsure about a command or flag, say so rather than guessing. No markdown code fences.\nCommand:\n" + command
    try:
        explanation = ask(prompt)
    except RuntimeError:
        fail("Codex explanation unavailable or timed out.")
    if not explanation or len(explanation) > 4000 or len(explanation.splitlines()) > 28:
        fail("Codex returned an invalid explanation.")
    if any(ord(char) < 32 and char not in "\n\t" or ord(char) == 127 for char in explanation):
        fail("Codex returned unsafe display text.")
    print(explanation)


if __name__ == "__main__":
    main()
