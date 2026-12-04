import datetime
import os
import subprocess
import sys


def main():
    screenshot_dir = os.path.expanduser("~/Pictures/Screenshots")
    os.makedirs(screenshot_dir, exist_ok=True)
    timestamp = datetime.datetime.now().strftime("%H%M%S%d%m%y")
    path = os.path.join(screenshot_dir, "screenshot-" + timestamp + ".png")

    command = ["grim"]
    if len(sys.argv) > 1 and sys.argv[1]:
        command.extend(["-o", sys.argv[1]])
    command.append(path)
    result = subprocess.run(command, check=False)
    if result.returncode != 0:
        return result.returncode

    try:
        with open(path, "rb") as image:
            copied = subprocess.run(["wl-copy", "--type", "image/png"], stdin=image, check=False)
    except OSError as error:
        print("screenshot: could not read captured image: " + str(error), file=sys.stderr)
        return 1

    if copied.returncode != 0:
        print("screenshot: image saved, but clipboard copy failed", file=sys.stderr)
        return copied.returncode

    notify = subprocess.run(
        [
            "notify-send",
            "-a", "Apriell",
            "-i", "image-x-generic-symbolic",
            "--action=open=Open",
            "--action=folder=Show in folder",
            "Screenshot taken",
            "Saved in Screenshots and copied to clipboard",
        ],
        capture_output=True,
        text=True,
        check=False,
    )

    if notify.returncode == 0:
        action = notify.stdout.strip()
        if action == "open":
            subprocess.Popen(["swappy", "-f", path], start_new_session=True)
        elif action == "folder":
            subprocess.Popen(["xdg-open", screenshot_dir], start_new_session=True)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
