#!/usr/bin/env python3
"""Best-effort calendar sync for Apriell; manual events remain QML-owned."""
import datetime as dt
import json
import os
import re
import subprocess
import sys
import urllib.request

DATA = os.path.join(os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share")), "topbar")
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "topbar")
HOLIDAYS = os.path.join(CACHE, "holidays.json")
HOLIDAY_URL = "https://calendar.google.com/calendar/ical/id.indonesian%23holiday%40group.v.calendar.google.com/public/basic.ics"


def unescape(value):
    return value.replace(r"\n", " ").replace(r"\,", ",").replace(r"\;", ";").replace(r"\\", "\\")


def parse_ics(source):
    lines = re.sub(r"\r?\n[ \t]", "", source).splitlines()
    events, current = [], None
    for line in lines:
        if line == "BEGIN:VEVENT":
            current = {}
        elif line == "END:VEVENT" and current is not None:
            try:
                raw_start = current["DTSTART"]
                date_only = len(raw_start) == 8
                start = dt.datetime.strptime(raw_start[:8] if date_only else raw_start[:15], "%Y%m%d" if date_only else "%Y%m%dT%H%M%S")
                raw_end = current.get("DTEND", "")
                end = dt.datetime.strptime(raw_end[:8] if len(raw_end) == 8 else raw_end[:15], "%Y%m%d" if len(raw_end) == 8 else "%Y%m%dT%H%M%S") if raw_end else start + dt.timedelta(days=1)
                events.append({"title": unescape(current.get("SUMMARY", "Holiday")), "start": start.isoformat(timespec="minutes"), "end": end.isoformat(timespec="minutes"), "allDay": date_only, "kind": "holiday"})
            except (KeyError, ValueError):
                pass
            current = None
        elif current is not None and ":" in line:
            key, value = line.split(":", 1)
            if key.startswith("DTSTART"):
                current["DTSTART"] = value
            elif key.startswith("DTEND"):
                current["DTEND"] = value
            elif key == "SUMMARY":
                current["SUMMARY"] = value
    return events


def load_holidays():
    os.makedirs(CACHE, exist_ok=True)
    try:
        if os.path.getmtime(HOLIDAYS) > __import__("time").time() - 86400:
            with open(HOLIDAYS, encoding="utf-8") as f:
                return json.load(f)
    except (OSError, ValueError):
        pass
    try:
        request = urllib.request.Request(HOLIDAY_URL, headers={"User-Agent": "ApriellTopbar/1.0"})
        with urllib.request.urlopen(request, timeout=8) as response:
            result = parse_ics(response.read().decode("utf-8", "replace"))
        with open(HOLIDAYS, "w", encoding="utf-8") as f:
            json.dump(result, f, ensure_ascii=False)
        return result
    except Exception as error:
        print("calendar: holiday refresh failed: " + str(error), file=sys.stderr)
        try:
            with open(HOLIDAYS, encoding="utf-8") as f:
                return json.load(f)
        except (OSError, ValueError):
            return []


def load_google(days):
    executable = __import__("shutil").which("gcalcli")
    if not executable:
        return []
    today = dt.date.today()
    end = today + dt.timedelta(days=days)
    try:
        result = subprocess.run(
            [executable, "--tsv", "--military", "--no-colors", "agenda", today.isoformat(), end.isoformat()],
            capture_output=True, text=True, timeout=20, check=True,
        )
    except (OSError, subprocess.SubprocessError) as error:
        print("calendar: Google Calendar refresh failed: " + str(error), file=sys.stderr)
        return []
    events = []
    for row in result.stdout.splitlines():
        cols = row.split("\t")
        if len(cols) < 6:
            continue
        try:
            start_date = dt.date.fromisoformat(cols[0].strip())
            end_date = dt.date.fromisoformat(cols[2].strip())
            start_time_text = cols[1].strip()
            end_time_text = cols[3].strip()
            all_day = not start_time_text or start_time_text.lower() == "all day"
            start_time = dt.time.fromisoformat(start_time_text) if not all_day else dt.time.min
            end_time = dt.time.fromisoformat(end_time_text) if end_time_text and end_time_text.lower() != "all day" else dt.time.min
            start = dt.datetime.combine(start_date, start_time)
            end = dt.datetime.combine(end_date, end_time)
            title = cols[5].strip()
        except (IndexError, ValueError):
            continue
        if end <= start and all_day:
            end = start + dt.timedelta(days=1)
        elif end <= start:
            end = start + dt.timedelta(hours=1)
        events.append({"title": title, "start": start.isoformat(timespec="minutes"), "end": end.isoformat(timespec="minutes"), "allDay": all_day, "kind": "google"})
    return events


def main():
    os.makedirs(DATA, exist_ok=True)
    os.makedirs(CACHE, exist_ok=True)
    manual = os.path.join(DATA, "manual-events.json")
    if not os.path.exists(manual):
        with open(manual, "w", encoding="utf-8") as f:
            f.write("[]\n")
    if len(sys.argv) > 1 and sys.argv[1] == "--init":
        return
    days = int(sys.argv[1]) if len(sys.argv) > 1 else 90
    print(json.dumps(load_holidays() + load_google(days), ensure_ascii=False))


if __name__ == "__main__":
    main()
