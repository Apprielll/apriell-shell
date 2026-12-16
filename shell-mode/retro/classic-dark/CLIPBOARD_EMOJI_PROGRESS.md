# Clipboard manager and emoji picker phase record

Plan: [CLIPBOARD_EMOJI_PLAN.md](CLIPBOARD_EMOJI_PLAN.md)

Reference: [Apriell_Shell_Retro_4d_Clipboard_Emoji.html](Apriell_Shell_Retro_4d_Clipboard_Emoji.html)

## Status board

| Phase | Status | Started | Completed | Result |
| --- | --- | --- | --- | --- |
| C0 Backend and interaction contract | Done | 2026-12-16 | 2026-12-16 | Screenshots, live probes, and implementation contract below |
| C1 Clipboard history adapter | Done | 2026-12-16 | 2026-12-16 | Real text/image capture, persistence, preview, and isolated QML check |
| C2 Clipboard panel | Done | 2026-12-16 | 2026-12-16 | Isolated runtime interactions and visual comparison recorded below |
| C3 Clipboard paste | Done | 2026-12-16 | 2026-12-16 | Multiline text and PNG pasted into real applications; failure path checked |
| C4 Emoji catalog and recents | Done | 2026-12-16 | 2026-12-16 | Licensed 1,870-entry catalog loads; private recents persist across restart |
| C5 Emoji panel | Done | 2026-12-16 | 2026-12-16 | Real catalog navigation, copy, recents, feedback, and screenshot comparison |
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

### C2 — clipboard panel

| Field | Record |
| --- | --- |
| Date and status | 2026-12-16, Done |
| Scope and files changed | Added `features/clipboard/ClipboardPanel.qml`, registered it in `qmldir`, and composed one instance per screen in `features/Screen.qml`. Added panel ownership and a paste request signal to `core/ClipboardHistory.qml`. Corrected its preview cancellation guard and added an exact text character count to `helpers/ClipboardHistory.py`. Updated the plan and this record; screenshots are in `c2-evidence/`. |
| Source of live data and persistence | The panel reads only `ClipboardHistory.entries` and its on-demand preview. The main test used a private temporary database with a controlled multiline text entry and a genuine 16×16 PNG from C1. A second isolated database contained safe color, URL, and command strings solely to inspect their presentation. The panel neither embeds mock clipboard rows nor writes history itself. Pin and delete call the C1 adapter. |
| Quickshell version and APIs checked | Quickshell 0.3.2, revision `9b0f339b19057f4731bf3b48293307d7ef241671`. The isolated config loaded `PanelWindow`, `WlrLayershell.keyboardFocus`, `Process`, and the registered singleton on the 1920×1080 eDP-1 output at scale 1. The final isolated runtime log had no QML warnings or errors. |
| Static checks and exact commands | `qmllint core/ClipboardHistory.qml features/clipboard/ClipboardPanel.qml features/Screen.qml shell.qml`; Python `ast.parse` on `helpers/ClipboardHistory.py`; `git diff --check`; and a trailing-whitespace scan passed. Runtime used `qs --daemonize -p /tmp/apriell-c2-preview`, `qs ipc -p /tmp/apriell-c2-preview call c2probe state`, `qs log -i 0cp4x1g4qt -t 30`, `ydotool key`, `ydotool mousemove`, `ydotool click 0xC0`, and `grim -g`. |
| Runtime interactions and results | A focused search input accepted text. Down, Tab, and Shift+Tab moved selection; Enter and row click emitted the selected stable ID for C3 without claiming a paste. Mouse hover selected the image row and showed its real PNG bytes. Search `aC1` matched the controlled text by case-insensitive subsequence; `zzzzzz` showed `No matches` and `0/2`. Ctrl+P toggled pin state in SQLite twice. Delete removed the selected image, kept selection valid on the remaining row, and showed `Removed from history` only after a successful adapter result. Outside click and Escape each changed the isolated state from open to closed. Opening another `PanelController` owner closed the clipboard panel. The empty database showed `Clipboard is empty`; an unavailable watcher showed a distinct backend message. No actual paste was attempted in C2. |
| Mock screenshots, viewport, scale, and inspected states | Firefox rendered the HTML at 1920×1080, scale 1, with the clipboard panel cropped at x=570, y=325, 780×460. At 600×800, the reference narrow crop was x=18, y=185, 564×460. The existing C0 reference and the new same-size `c2-evidence/apriell-c2-desktop-compare.png` and `apriell-c2-narrow-compare.png` were inspected side by side at native pixels. |
| QML screenshots at the same viewport and scale | `c2-evidence/apriell-c2-panel-final-desktop.png`, `apriell-c2-panel-image.png`, `apriell-c2-panel-hover.png`, `apriell-c2-panel-search.png`, `apriell-c2-panel-no-match.png`, `apriell-c2-panel-empty.png`, `apriell-c2-panel-color.png`, `apriell-c2-panel-url.png`, `apriell-c2-panel-command.png`, and `apriell-c2-delete-toast-final.png` show the isolated QML states. `grim` captured only the panel and toast regions; screenshots contain controlled test content. The desktop panel crop was x=570, y=325, 780×460 on the scale-1 output. For the narrow check, a temporary copy of the panel forced a 600 px layout width and yielded a 564×460 crop at x=678, y=325; the production panel retains its `screen.width <= 640` rule. |
| Side-by-side visual differences, measurements, and corrections | Desktop and narrow crops aligned at 780×460 and 564×460 respectively. The vertical list/preview divider was 372 px from the desktop panel left edge, the search rule about 40 px from the top, section labels about 27 px high, selected rows 38 px high, the image preview 150 px high, and footer rule about 426 px from the top. Pixelify Sans, square outlines, inverse selection, pin marker, and footer spacing matched closely. The first QML screenshot lacked a selected row because an asynchronous history load left its index at -1; clamping to zero corrected the row and preview. Preview metadata now says `CHARS` using the actual text count, and the delete toast gained its 3 px hard shadow; both were recaptured. The mock's gradient image and wallpaper remain demonstration imagery; QML shows the real PNG over the user's different desktop background. |
| Errors, deviations, and limitations | One initial test watcher captured an unrelated clipboard change into the temporary database. That row and screenshot were removed immediately, the remaining visual harness ran with watchers disabled, and its temporary database was deleted after testing. The narrow screenshot exercised a temporary 600 px layout override on the 1920×1080 compositor; a physical 600 px output was not used. C3 must connect the existing paste request to focus restoration and real paste; C6 must test the final host shortcuts and coexistence with the full active shell. The active Apriell instance and Hyprland bindings were not restarted or changed. |
| Commit or review identifier | No commit requested. |
| Exit check and next phase | Passed for C2: keyboard, mouse, search, pin, delete, empty/no-match states, image preview, outside click, focus, one-panel coordination, and same-size visual comparisons were observed in the isolated config. C3 may begin. |

The additional preview check showed a valid `#50aabb` swatch, an underlined blue URL, and a green command, each from the controlled temporary database. The preview body uses JetBrains Mono at medium weight. That temporary database was removed after its screenshots were saved.

### C3 — clipboard paste

| Field | Record |
| --- | --- |
| Date and status | 2026-12-16, Done |
| Scope and files changed | Added target capture and paste result handling to `core/ClipboardHistory.qml`, MIME-preserving paste and capture suppression to `helpers/ClipboardHistory.py`, and the per-screen confirmation surface `features/clipboard/ClipboardPasteToast.qml`. Registered and composed the toast in `qmldir` and `features/Screen.qml`. Updated this record and the plan. |
| Runtime and checks | Quickshell 0.3.2, revision `9b0f339b19057f4731bf3b48293307d7ef241671`. `qmllint core/ClipboardHistory.qml features/clipboard/ClipboardPanel.qml features/clipboard/ClipboardPasteToast.qml features/Screen.qml shell.qml`, Python `ast.parse`, and `git diff --check` passed. The isolated config log contained no QML warnings or errors. |
| Text paste | An isolated Quickshell config with a private SQLite database and controlled 40-byte, two-line text entry opened while Mousepad window `0x5618212a6960` was focused. Its captured target address matched that window. Enter selected the pinned text row; the helper restored that window before Ctrl+V. Mousepad saved `/tmp/apriell-c3/text-target.txt`, whose SHA-256 matched the seeded text file: `5c01480443f83d8d51c68d42309dd9b86dae40e4336bec04f66a44611bd54b9a`. |
| Image paste | GIMP's image window `0x56182123ca10` was focused when the panel opened and was the recorded paste target. Down then Enter selected the controlled PNG entry. The resulting GIMP image title reported two layers instead of one, the window was focused again, and `wl-paste --type image/png` matched the seeded 96×96 PNG by SHA-256: `2c2beb6de582b2909bee1c026af44a6bf4b1212d0503a519564529f855d00a54`. |
| Failure and timing | Paste verifies the stored digest, writes the exact MIME bytes to `wl-copy`, reads them back, waits 150 ms before requesting Hyprland focus, confirms the target is active, waits another 120 ms, then injects Ctrl+V. History recency changes and the success toast follow successful key injection. Selecting nonexistent ID 999 through the open panel returned failure, logged only `C3 paste result false` in the isolated harness, and left both entry timestamps unchanged. A failed provider is terminated. Capture suppression prevents a successful paste from duplicating the restored item in history. |
| Deviations and limits | A preliminary foot test received Ctrl+V as control byte `0x16`, because that terminal does not use Ctrl+V for paste; Mousepad supplied the real text check. The helper can verify clipboard ownership, focus, and key injection, but cannot generically prove that every target app accepts Ctrl+V. GIMP and Mousepad did accept it. The private test config disabled clipboard watchers to avoid capturing unrelated user selections. The active Apriell shell and Hyprland bindings were not restarted or changed. |
| Commit or review identifier | No commit requested. |
| Exit check and next phase | Passed for C3: a prior focused text app and image app received the corresponding controlled entries, focus returned before paste, and failure avoided success feedback or recency changes. C4 may begin. |

### C4 — emoji catalog and recents

| Field | Record |
| --- | --- |
| Date and status | 2026-12-16, Done |
| Scope and files changed | Added `data/emoji/catalog.json`, `data/emoji/GEMOJI_LICENSE`, `helpers/EmojiData.py`, and `core/EmojiData.qml`. Registered the singleton in `qmldir` and started it from `shell.qml`. Updated the plan and this record. C5 owns the visual panel and copy action. |
| Source, version, and license | The catalog was generated from `github/gemoji` tag `v4.1.0`, `db/emoji.json`, with source SHA-256 `b174ae2aeb321b52f64adb9ff412f966a7f338839d780784dd15dcad702c2dd6`. The source is MIT licensed by GitHub, Inc.; its full license is included as `GEMOJI_LICENSE`. The package contains Unicode sequences, descriptions, primary aliases, all aliases and tags as keywords, and mapped Apriell categories. No image assets or sample recent selections are bundled. Source: https://github.com/github/gemoji/tree/v4.1.0 and license: https://github.com/github/gemoji/blob/v4.1.0/LICENSE. |
| Categories and persistence | The 1,870 entries map to Smileys 166, Gestures 363, Nature 152, Food 133, Activity 85, Travel 487 including flags, Objects 261, and Symbols 223. Recent starts empty, keeps the latest 24 distinct real selections, and is stored at `${XDG_DATA_HOME:-$HOME/.local/share}/apriell/emoji/recent.json`. The private directory and file were observed with modes 700 and 600. Invalid selections are rejected. |
| Static checks | `qmllint core/EmojiData.qml shell.qml`, Python `ast.parse` for `helpers/EmojiData.py`, and `git diff --check` passed. No comments were added to project files. |
| Quickshell runtime check | Quickshell 0.3.2 revision `9b0f339b19057f4731bf3b48293307d7ef241671` loaded an isolated config from `/tmp/apriell-c4-preview`. Its IPC reported `loaded:true`, 1,870 entries, no error, and an empty initial recent list. Search found `👩‍💻` from both `woman technologist` and `woman_technologist`, and a two-word `smile happy` search found three entries. The eight category counts summed to 1,870. Selecting `👩‍💻` through QML created the private recent file, and a restarted isolated Quickshell instance loaded it as one Recent entry. Its log showed no QML warnings or errors. |
| Deviations and limits | The catalog is a pinned data snapshot; newer Unicode additions require a deliberate update. The live Apriell instance was not restarted, so this turn did not exercise the new singleton inside the full shell. C5 will test the panel, visual reference, keyboard navigation, and clipboard copy. No active shell or Hyprland binding was changed. |
| Commit or review identifier | No commit requested. |
| Exit check and next phase | Passed for C4: representative single and multi-codepoint emoji, search, all categories, and restart-persistent recents loaded on Quickshell 0.3.2. C5 may begin. |

### C5 — emoji panel

| Field | Record |
| --- | --- |
| Date and status | 2026-12-16, Done |
| Scope and files changed | Added `features/emoji/EmojiPanel.qml`, `features/emoji/EmojiCopyToast.qml`, and reusable `components/RetroToast.qml`; the existing clipboard paste toast now uses that component. Composed the emoji panel and toast per screen in `features/Screen.qml` and registered their types in `qmldir`. Added shared open state, PanelController coordination, copy result, and feedback to `core/EmojiData.qml`, plus verified UTF-8 copy to `helpers/EmojiData.py`. Updated the plan and this record. |
| Data and interaction | The grid reads the real C4 catalog, with search over names, primary aliases, and keywords. Recent starts empty and shows only actual copied selections. Nine tabs cover Recent and the eight catalog categories. Left/Right move a cell, Up/Down move eight cells, Tab/Shift+Tab cycle categories when search is empty, and Enter or row click copy the selected Unicode sequence. Hover selects a cell; Escape and outside click close. The detail row shows the selected name and short code. Copy success closes the panel, updates recents, and shows a short toast; failure keeps the panel open with an error toast. |
| Runtime and static checks | Quickshell 0.3.2 revision `9b0f339b19057f4731bf3b48293307d7ef241671`. `qmllint core/EmojiData.qml components/RetroToast.qml features/emoji/EmojiPanel.qml features/emoji/EmojiCopyToast.qml features/clipboard/ClipboardPasteToast.qml features/Screen.qml shell.qml`, Python `ast.parse` on `helpers/EmojiData.py`, and `git diff --check` passed. The final isolated runtime log had no QML warnings or errors. |
| Keyboard, mouse, and copy results | The isolated panel initially showed `No recent emoji`. Tab reached Smileys; Right, Down, Up, Left, and Shift+Tab changed the selected emoji and category as expected. Typing `woman technologist` yielded one result, `👩‍💻`, with its name and `:woman_technologist:` code; `zzzzzz` yielded `No matches` and `0/1870`. Enter copied `👩‍💻`, closed the panel, and stored it in Recent; `wl-paste --no-newline --type text/plain;charset=utf-8` matched its UTF-8 SHA-256 `427274538f1f24ef137872891551ffb4263f6edd90c80c533534578e8a5a9893`. Mouse hover selected `🐒`, click copied it, and the clipboard SHA-256 matched `9d28d54b1cc3d8953c8661b0f7d6b2df521fe658e2ca76d644cc26a0e1cd38a0`. A fresh isolated instance loaded the copied recents. A second PanelController owner, Escape, and outside click each closed the panel. |
| Failure check | A test-only helper in the isolated config returned failure for copy. The QML panel stayed open, recents remained unchanged, and the upper-right toast said `Could not copy emoji`. The production helper verifies exact clipboard bytes before saving recents or reporting success. An initial helper attempt used captured output for `wl-copy`; its daemon kept the pipe open and caused a timeout. Discarding that subprocess output resolved the issue, and successful copy was rerun. |
| Mock screenshots and viewport | The original C0 emoji screenshots were inspected again. For exact desktop comparison, Firefox rendered a temporary copy of the same HTML at 1920×1080, scale 1, with the entry animation disabled and Smileys selected. Its 500×436 panel crop at x=710, y=337 is `c5-evidence/emoji-reference-desktop.png`. A 480×800, scale-1 render produced `emoji-reference-narrow.png`, cropped to 452×436 at x=14, y=197. The original HTML was not modified. |
| QML screenshots and visual comparison | On the 1920×1080 scale-1 Hyprland output, `emoji-empty-initial.png`, `emoji-smileys-initial.png`, `emoji-search-initial.png`, `emoji-no-match.png`, `emoji-copy-toast.png`, and `emoji-copy-failure.png` show controlled states. The 500×436 QML crop at x=710, y=337 was compared at native size with the 1920×1080 mock in `emoji-desktop-compare.png`. A temporary QML width override equivalent to a 480 px viewport produced the 452×436 `emoji-narrow-initial.png` crop, compared with the 480×800 mock in `emoji-narrow-compare.png`. Both comparisons were opened and inspected side by side. |
| Measurements, corrections, and limits | In both comparisons the outer panel, 39 px search row, 44 px tab row, eight columns, 232 px grid viewport, detail divider around 345 px, and footer divider around 400 px aligned closely. Pixelify Sans, square outlines, light selection, colored emoji, and toast treatment also matched. The mock has eight demonstration emoji per category and a decorative background, while QML shows the 1,870-entry catalog over the user's actual desktop. The narrow QML check used a temporary 480 px width override on a 1920×1080 output; a physical 480×800 output was not used. No visual correction was needed after comparison. |
| Commit or review identifier | No commit requested. |
| Exit check and next phase | Passed for C5: keyboard and mouse navigation, search, category cycling, empty/recent states, exact clipboard copy, feedback, and desktop/narrow visual comparisons were observed in the isolated config. C6 may begin. The active shell and Hyprland bindings were not restarted or changed. |
