# Clipboard manager and emoji picker phase record

Plan: [CLIPBOARD_EMOJI_PLAN.md](CLIPBOARD_EMOJI_PLAN.md)

Reference: [Apriell_Shell_Retro_4d_Clipboard_Emoji.html](Apriell_Shell_Retro_4d_Clipboard_Emoji.html)

## Status board

| Phase | Status | Started | Completed | Result |
| --- | --- | --- | --- | --- |
| C0 Backend and interaction contract | Done | 2026-12-16 | 2026-12-16 | Screenshots, live probes, and implementation contract below |
| C1 Clipboard history adapter | Done | 2026-12-16 | 2026-12-16 | Real text/image capture, persistence, preview, and isolated QML check |
| C2 Clipboard panel | Not started | — | — | Pending C2 |
| C3 Clipboard paste | Not started | — | — | Pending C3 |
| C4 Emoji catalog and recents | Not started | — | — | Pending C4 |
| C5 Emoji panel | Not started | — | — | Pending C5 |
| C6 Shortcuts and integrated review | Not started | — | — | Pending C6 |

## Planning baseline, 2026-12-16

- Read the HTML structure, CSS, and interaction script. Its eight clipboard items, image preview, and eight recent emoji are mock data.
- `qs --version` reports Quickshell 0.3.2, revision `9b0f339b19057f4731bf3b48293307d7ef241671`, AUR `quickshell-git`.
- `wl-copy`, `wl-paste`, `ydotool`, `qmllint`, and `qs` are available in PATH. `cliphist` and `wtype` are absent from PATH.
- The checked-in Hyprland snapshot starts cliphist watchers, while the readable host keybind file still calls Caelestia for `Super+V` and `Super+Period`. Effective bindings and running watcher processes have not yet been verified.
- The current shell has `PanelController`, a per-screen `Screen` composition, an IPC-backed launcher, and a focused overlay pattern to reuse. No QML, Hyprland binding, service, or active-shell state was changed during planning.
- No runtime panel, clipboard, paste, or visual verification has occurred for these new features.
- The HTML's CSS and script were read, but mock screenshots have not yet been captured or inspected. C0 must capture them before visual implementation begins.

## Phase log template

Copy this block for each phase when work starts and replace every pending field with evidence. Add rows to the status board as needed if a phase is split. Keep failed checks and follow-up work visible.

### Cx — phase title

| Field | Record |
| --- | --- |
| Date and status | Pending |
| Scope and files changed | Pending |
| Source of live data and persistence | Pending |
| Quickshell version and APIs checked | Pending |
| Static checks and exact commands | Pending |
| Runtime interactions and results | Pending |
| Mock screenshots, viewport, scale, and inspected states | Pending |
| QML screenshots at the same viewport and scale | Pending |
| Side-by-side visual differences, measurements, and corrections | Pending |
| Errors, deviations, and limitations | Pending |
| Commit or review identifier | Pending |
| Exit check and next phase | Pending |

## Decisions

| Date | Decision | Basis |
| --- | --- | --- |
| 2026-12-16 | Resolve backend and live shortcut state in C0 before changing bindings. | The mock is simulated, `cliphist` is missing from PATH, and existing shortcuts call Caelestia. |
| 2026-12-16 | Treat exact paste behavior as its own phase. | Restoring clipboard bytes and returning focus to the prior application require separate runtime proof, especially for images. |
| 2026-12-16 | Require actual mock and QML screenshots before completing visual phases. | The HTML's code alone cannot prove the live panel matches its rendered layout and interaction states. |

### C0 — backend and interaction contract

| Field | Record |
| --- | --- |
| Date and status | 2026-12-16, Done |
| Scope and files changed | This plan, this progress record, and seven reference screenshots in `c0-reference/`. The original HTML, live QML, clipboard history, and Hyprland configuration were not edited. |
| Source of live data and persistence | Wayland clipboard through `wl-paste` and `wl-copy`; future Apriell SQLite history under `${XDG_DATA_HOME:-$HOME/.local/share}/apriell/clipboard/`. Emoji catalog candidate: locally installed `gemoji_db.json` with 1,715 entries, including names, aliases, tags, Unicode version, and categories. C4 must select and document a redistributable dataset and its license before bundling it. |
| Quickshell version and APIs checked | `qs --version`: 0.3.2, revision `9b0f339b19057f4731bf3b48293307d7ef241671`. Installed `/usr/lib/qt6/qml/Quickshell/quickshell-core.qmltypes` exposes `clipboardText`, `clipboardTextChanged`, `dataDir`, `stateDir`, and `cacheDir`; it exposes no binary clipboard API. Installed `Quickshell.Io` types provide `Process`, `StdioCollector`, `FileViewInternal`, and `IpcHandler`. `AppDrawer.qml` demonstrates an exclusive keyboard-focus layer window and the existing `PanelController` coordinates panels. |
| Static checks and exact commands | `qs --version`; `hyprctl binds -j \| jq -c '.[] \| select((.key\|ascii_upcase)=="V" or (.key\|ascii_downcase)=="period") \| {modmask,key,dispatcher,arg}'`; `pgrep -af '^wl-paste'`; `command -v cliphist`; `command -v wtype`; `wl-paste --help`; `man wl-paste \| col -b`; `git diff --check` passed. |
| Runtime interactions and results | The effective bind list contains `Super+V` (modmask 64), `Super+Alt+V` (72), `Super+Period` (64), and the quick-paste `Ctrl+Shift+Alt+V` (13). The active host keybind source still executes Caelestia for the first three and a `cliphist` pipeline for quick paste. Two live `wl-paste --type text/image --watch cliphist store` processes exist, but `cliphist` and `wtype` are absent from PATH and no `cliphist` process is running. The clipboard was empty before and after the probe. A foreground `wl-copy --type text/plain` provided safe 26-byte text; `wl-paste --no-newline --type text/plain` returned the exact SHA-256 `03f1a163cf0ab4c06be618d1c4bdc3e2c84e8b61698bea7a273bda4bcc53fda0` and offered text MIME types. A generated 16×16 PNG provided `image/png`; `wl-paste --type image/png` returned the identical SHA-256 `c4b6d4022fee04a14764663021857c9b6e1caf9e8ae1fa3219493e597ce5fc4a`. Each foreground provider was stopped after its check. |
| Mock screenshots, viewport, scale, and inspected states | Rendered the original HTML through temporary copies with only the entry animation disabled so screenshots show the final state. Firefox headless `--window-size 1280,800` at browser scale 1 captured `c0-reference/clipboard.png`, `clipboard_selected_image.png`, `clipboard_empty_search.png`, `emoji_recent.png`, `emoji_smileys_selected.png`, and `emoji_search.png`. At 600×800, `clipboard_narrow.png` confirms the preview disappears. All seven images were opened and inspected. The desktop clipboard outer bounds are approximately x=250–1030, y=185–645 (780×460); the emoji outer bounds are x=390–890, y=197–633 (500×436). The narrow clipboard bounds are x=18–582 (564 px, 94% of 600). Clipboard list/preview split is at x≈622; selected rows invert to light, and the image preview box is 150 px high. Emoji has nine category glyph tabs, an eight-column grid, and a 232 px grid viewport. The panel is translucent, so the mock's central instruction card remains faintly visible behind it. The image gradient and recent emoji in these screenshots are demonstration data only. |
| QML screenshots at the same viewport and scale | Not applicable to C0. Required for C2 and C5. |
| Side-by-side visual differences, measurements, and corrections | Not applicable until QML panels exist. The desktop and narrow reference measurements above are the C2/C5 comparison targets. |
| Errors, deviations, and limitations | Browser automation host was unavailable. Firefox crashed in the restricted sandbox, then rendered successfully with a separate headless profile outside it. `hyprctl binds` exposes the Lua dispatcher IDs rather than expanded shell commands, so the effective chords were verified there and their commands read from the active host keybind source. No new live panel, paste target, or visual QML result was tested in C0. |
| Commit or review identifier | No commit requested. |
| Exit check and next phase | Passed: mock screenshots and measurements plus backend and interaction contract are recorded. C1 may begin; C2–C6 remain Not started. |

#### C0 implementation contract

- Use a self-contained Python helper and SQLite from the standard library for C1. The installed `cliphist` is missing, and the existing watchers therefore do not furnish history. Start Apriell-owned `wl-paste --type text --watch` and `wl-paste --type image --watch` processes from one shared Quickshell state owner, avoiding a second watcher per screen. The helper receives payload bytes on standard input, checks `CLIPBOARD_STATE` and offered MIME types, and ignores `nil`, `clear`, `sensitive`, `x-kde-passwordManagerHint`, unsupported formats, and empty or oversized data. The `wl-paste` manual states that watch mode removes no bytes from text and reports `CLIPBOARD_STATE`; it also notes that `sensitive` is inferred from the KDE password hint. Verify watcher behavior with safe data in C1.
- Store stable IDs, timestamps, MIME, payload, and pin state in a private SQLite database under the XDG data directory. Proposed first limits: 100 total entries, 30 pinned entries, 128 KiB per text entry, 8 MiB per image, and 64 MiB total payload. Evict oldest unpinned entries when limits are reached; reject oversized entries and make the limit visible as a non-content diagnostic. Keep any image preview files in a private runtime directory and remove them on panel close. Never put payloads in command arguments, source files, logs, or notifications. C1 must verify permissions, eviction, and restart persistence.
- For C3, capture the Hyprland active window address before opening the focus-taking panel. Restore the selected item with `wl-copy --type <stored MIME>` using standard input, close the panel, confirm or restore the prior target window, and only then send Ctrl+V through the available `ydotool` daemon socket. Do not claim success, reorder history, or show a success toast until copy and paste steps succeed. Text, multiline text, and images need separate real-application checks in C3. The target window and timing are still unverified.
- Use `PanelController.open()` to allow only one picker/launcher panel at a time. Keyboard panels hold exclusive focus while open and close on Escape or outside click. Keep the existing Hyprland chords unchanged until C6. The quick-paste chord currently depends on missing `cliphist` and needs a deliberate C6 decision.

### C1 — clipboard history adapter

| Field | Record |
| --- | --- |
| Date and status | 2026-12-16, Done |
| Scope and files changed | Added `helpers/ClipboardHistory.py` and `core/ClipboardHistory.qml`; registered the singleton in `qmldir` and started it from `shell.qml`. Updated the plan and progress record. No panel, keybind, autostart, or active-shell restart was added. |
| Source of live data and persistence | One shared Quickshell singleton starts text and image `wl-paste --watch` processes. The Python helper receives bytes on standard input and stores them in SQLite at `${XDG_DATA_HOME:-$HOME/.local/share}/apriell/clipboard/history.sqlite3`. It exposes list, on-demand preview, pin, delete, and preview cleanup operations. List data is capped to short summaries; full text and a real image file are loaded only when requested. |
| Quickshell version and APIs checked | `qs --version` still reports 0.3.2, revision `9b0f339b19057f4731bf3b48293307d7ef241671`. Installed `Process` and `StdioCollector` APIs were checked against the local 0.3.x QML type files before use. The isolated QML config loaded the singleton, its watcher processes, periodic list refresh, and image preview. |
| Static checks and exact commands | `qmllint core/ClipboardHistory.qml shell.qml` passed; Python `ast.parse` and `python3 -m py_compile helpers/ClipboardHistory.py` passed; `git diff --check` passed. The generated bytecode was removed from the source tree. |
| Runtime interactions and results | With `XDG_DATA_HOME=/tmp/apriell-c1/data`, two `wl-paste --watch` processes captured a controlled 38-byte multiline text selection and a 94-byte PNG. Listing returned IDs 1 and 2 with timestamps and MIME `text/plain;charset=utf-8` and `image/png`. Text preview had the exact 38 characters; image preview SHA-256 matched its source (`c4b6d4022fee04a14764663021857c9b6e1caf9e8ae1fa3219493e597ce5fc4a`). The SQLite directory/file and preview directory/file had modes 700/600. Pinning ID 1 and deleting ID 2 persisted in fresh helper processes; preview of deleted ID 2 failed as expected. A later isolated Quickshell run captured the still-selected safe PNG as ID 3. After restarting that isolated config, it listed two entries, loaded ID 3's PNG preview, and the separate persisted listing still reported ID 1 pinned. `CLIPBOARD_STATE=sensitive`, invalid image bytes, and an unknown pin ID did not create or modify entries. Test watchers and clipboard provider were stopped; the clipboard was empty afterward. |
| Mock screenshots, viewport, scale, and inspected states | C0 reference screenshots remain in `c0-reference/`. C1 has no panel to compare. |
| QML screenshots at the same viewport and scale | Not applicable to C1; required in C2. |
| Side-by-side visual differences, measurements, and corrections | Not applicable until C2. |
| Errors, deviations, and limitations | The first temporary QML harness used an invalid absolute import and failed; a local temporary copy with the project's normal `import "."` loaded cleanly. The adapter has been exercised in that isolated config, not the active shell. The current live host still has its old `cliphist` watchers and Caelestia shortcuts; C6 owns shortcut changes. No clipboard panel exists yet, so panel reopen was represented by fresh list/preview requests and isolated Quickshell restarts. The normal user data directory was not populated by the probe. |
| Commit or review identifier | No commit requested. |
| Exit check and next phase | Passed: real text and PNG were captured, listed, and previewed; pin/delete and restart persistence were verified; payloads stayed out of the source tree and diagnostic logs. C2 may begin. |

The adapter retains at most 100 entries, 30 pinned entries, 128 KiB per text item, 8 MiB per image, and 64 MiB of logical payload. It evicts the oldest unpinned items first and creates only one private preview file at a time. Unsupported, empty, oversized, invalid UTF-8, and sensitive selections are skipped. The QML state reports unavailable watcher, history, preview, and mutation conditions without logging clipboard content.

An isolated pruning probe at `/tmp/apriell-c1/eviction_check.py` lowered the test caps to two entries and six bytes, inserted one pinned and two unpinned entries, and confirmed that pruning retained the pinned entry and newest unpinned entry. The test database stayed under `/tmp`.
