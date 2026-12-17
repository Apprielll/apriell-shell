import os
import subprocess
import tempfile


def ask(prompt):
    command = ["codex", "exec", "--sandbox", "read-only", "--ephemeral", "--ignore-user-config", "--skip-git-repo-check", "--config", "approval_policy=never", "--config", "model_reasoning_effort=low", "-"]
    model = os.environ.get("APRIELL_COMMAND_MODEL", "")
    if model:
        command[2:2] = ["--model", model]
    environment = {key: value for key, value in os.environ.items() if key in ("HOME", "PATH", "CODEX_HOME", "LANG", "LC_ALL", "TERM", "XDG_RUNTIME_DIR")}
    try:
        with tempfile.TemporaryDirectory(prefix="apriell-command-") as directory:
            result = subprocess.run(command, input=prompt, text=True, capture_output=True, timeout=60, cwd=directory, env=environment, check=False)
    except (OSError, subprocess.TimeoutExpired) as error:
        raise RuntimeError("Codex unavailable or timed out.") from error
    if result.returncode:
        raise RuntimeError("Codex request failed.")
    return result.stdout.strip()
