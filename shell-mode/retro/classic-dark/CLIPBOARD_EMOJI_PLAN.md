# Clipboard manager and emoji picker implementation plan
Status: C0 complete on 2026-12-16; C1–C6 have not started. See the phase record for evidence.

## Goal and reference

Implement the two interactive panels shown in [Apriell_Shell_Retro_4d_Clipboard_Emoji.html](Apriell_Shell_Retro_4d_Clipboard_Emoji.html) in the live Apriell Quickshell config. Work in phase order and record each phase in [CLIPBOARD_EMOJI_PROGRESS.md](CLIPBOARD_EMOJI_PROGRESS.md) before starting the next one. The mock's clipboard rows, image preview, and recent emoji are sample data. Only real clipboard content and actual user selections may appear in the live panels.

`AGENTS.md` names `Hyprland Topbar Features and Quickshell Integration.md` and `Hyprland Topbar(1).html` as project references. Neither is present in this checkout on 2026-12-16. Locate them if a later phase needs to resolve a conflict with the existing shell. Keep the live Quickshell 0.3.2 implementation and the current retro shell design as the baseline meanwhile.

## Reference behavior

| Surface | Required behavior and appearance |
| --- | --- |
| Shared | One centered panel open at a time over a dimmed region below the 30 px bar. Square 2 px outline, 3 px hard shadow, Pixelify Sans shell typography, 180 ms entry, outside click and Escape close. The current `PanelController` also closes other panels and uses a 200 ms pointer-leave timer for hover popups; these keyboard panels should stay open while being used. |
| Clipboard | Search field; match count; pinned and recent groups; selectable rows with type glyph, one-line summary, pin marker, relative time; right-hand preview; empty/no-match states; footer shortcuts. Panel target 780 × 460 px, capped at 94% screen width and 76% height. Under 640 px, hide the preview. |
| Clipboard keys | Up/Down and Tab/Shift+Tab move; Enter and row click select for paste; Delete removes; Ctrl+P pins/unpins; Escape closes. Typing filters rows using the mock's case-insensitive subsequence matching. Selection stays valid after search, delete, or pin change. |
| Clipboard preview | Text, command, URL, color, and image presentation. Use actual MIME data and metadata. A color swatch only for a valid color. Image preview must render actual clipboard bytes or a genuine thumbnail; never reuse the mock gradient or filename. Plain-text detection can determine command, URL, and color labels without changing stored content. |
| Emoji | Search; Recent plus Smileys, Gestures, Nature, Food, Activity, Travel, Objects, and Symbols; eight-column grid; hover/keyboard selection; selected emoji name and short code; empty state; footer shortcuts. Panel target 500 px wide with screen-width cap. |
| Emoji keys | Left/Right move one cell; Up/Down move one row; Tab/Shift+Tab change category when search is empty; Enter and click copy the selected emoji; Escape closes. Search uses names and keywords. Recent begins empty and reflects real picks. |
| Feedback | Compact confirmation near the upper-right edge for successful copy/paste/remove. A failure must not be reported as success. Do not display or log private clipboard content in diagnostic messages. |

The HTML's unmodified `V` and `.` listeners work only while its page has focus. Desktop shortcuts belong to Hyprland. Preserve existing `Super+V` and `Super+Period` intent, then point them to Apriell IPC only after the new panels work. Do not globally intercept plain typing keys.

## Exact visual contract from the mock

The named HTML is the authority for both panel designs. Read its CSS and interaction script, render it, and inspect screenshots of its actual states before changing QML. Do not design from this summary alone. Match the visible geometry, typography, icon/glyph treatment, spacing, colors, borders, shadows, selected and hover states, copy, and transitions. The desktop wallpaper and example content are demonstration data; compare the panel itself using safe, controlled test content.

| Element | HTML target |
| --- | --- |
| Palette | Panel `rgba(46,45,42,.94)` over the desktop; text and border `#dedbd2`; secondary `#9a978f`; placeholder `#6a675f`; inverse selected text `#2e2d2a`; selected metadata `#3a3935`. Pinned marker `#f08a24`, URL `#7fb0d4`, command `#8fbf7a`. Preserve the same visible result if Qt composition requires a different implementation. |
| Type | Pixelify Sans, 13 px base; monospace fallback. Preview body uses JetBrains Mono at 12.5 px with 1.55 line height. Section labels and preview metadata are 10.5 px uppercase with .08em letter spacing. Row time and footer hints are 11.5 px. |
| Overlay and panels | Dim layer starts below the 30 px bar at black with 42% opacity. Panels are centered in the remaining screen area, 2 px light square border, 3 px hard light shadow, and an 180 ms entrance from 6 px lower. Clipboard is `min(780px,94vw)` by `min(460px,76vh)`; emoji is `min(500px,94vw)`. |
| Search | 10 px vertical/12 px horizontal padding, 8 px gap, subtle bottom rule, `>` prompt, transparent input, light caret, muted placeholder, right-side count. Preserve the exact placeholders: `Search clipboard history` and `Search emoji`. |
| Clipboard list | List and preview columns use a 1:1.1 width ratio. List has 4 px vertical padding. Sections have 8/12/4 px padding. Rows have 8 px top/bottom, 12 px right, 9 px left padding, 10 px gap, and a 3 px left rule. Selected row becomes light with dark text. Type glyph box is 32 × 22 px with a 1 px outline. Preview has a 1 px left rule and 12/14 px padding. Color swatch is 90 px high; image area is 150 px high. |
| Emoji grid | Category strip has 6/8 px padding and 2 px gap; category glyphs are 16 px. Grid has eight columns, 2 px gaps, 232 px viewport height, 4/10/8 px padding. Emoji cells are 40 px high with 22 px glyphs and a square selected outline/background. Detail footer is at least 56 px high, with a 30 px selected emoji. |
| Footer and toast | Shortcut footer uses 8/12 px padding, 6/16 px wrapping gaps, subtle top rule. Success toast sits 44 px from the top and 12 px from the right, has inverse colors, a 2 px square border, hard shadow, and 160 ms transition. Exact footer key labels and panel copy come from the HTML. |
| Narrow layout | At 640 px and below, clipboard becomes one column and the preview disappears. Panel width still caps at 94% of viewport. Confirm no clipping on a narrow display. |

## Required screenshot comparison

For C0, render the HTML in a browser at a recorded viewport and capture the mock's clipboard and emoji states. Inspect the images, including selected/hover states; reading CSS alone is insufficient. For C2 and C5, run the actual QML panel in an isolated Quickshell instance and capture it at the same display size and scale. Inspect mock and QML images side by side at native size, crop them consistently, and measure panel bounds, spacing, type, outlines, shadow, and color. Exercise search results, empty states, selection, preview, category changes, and narrow width. Use real but safe temporary clipboard data for UI tests; do not capture private history. Fix observed differences and recapture before marking a visual phase done. Record screenshot paths, viewport, scale, observations, corrections, and any remaining visible difference in the phase log. `qmllint` or a clean runtime log cannot replace this visual check.

## Current integration findings

`shell.qml` creates one `Screen` per display. `features/Screen.qml` composes the existing overlays, while `core/PanelController.qml` coordinates panel ownership. `core/Launcher.qml` and `features/launcher/AppDrawer.qml` are useful references for IPC, per-screen ownership, focused overlay, outside-click dismissal, and the existing `wl-copy` call. New feature state should live in `core/` or `features/<name>/` according to whether it coordinates multiple screens; reusable presentation belongs in `components/`.

The checked-in Hyprland snapshot starts `wl-paste --type text --watch cliphist store` and `wl-paste --type image --watch cliphist store`. Both that snapshot and the currently readable host keybind file route `Super+V` and `Super+Period` to Caelestia. On this host `wl-copy`, `wl-paste`, `ydotool`, `qmllint`, and `qs` are in PATH; `cliphist` and `wtype` are not. The snapshot is not proof that the watcher processes are running. C0 must inspect the effective live bindings, watchers, and installed tools before choosing a history backend.

## Phase gates

Each phase has one owner of changes and one reviewable result. Mark it `In progress` when work begins; record touched files, exact tests, runtime version, visual evidence, deviations, and blockers; mark it `Done` only when its exit check passes. Visual phases require the screenshot comparison above. If blocked, record the obstacle and keep later phases `Not started`. Do not restart the active shell or edit Hyprland autostart unless separately requested. For runtime checks, use an isolated Apriell preview where feasible and state what was actually observed.

| ID | Status | Work | Exit check |
| --- | --- | --- | --- |
| C0 | Done | Render and inspect screenshots of the HTML reference states. Inspect effective host shortcut commands, live clipboard watchers, Quickshell 0.3.2 APIs, MIME access, image handling, emoji data available locally, and storage conventions. Decide the history backend and paste method based on a small real-data probe. Record any missing package or limitation. | Mock screenshot paths and measurements plus backend and interaction contract documented with commands and observed results. |
| C1 | Not started | Implement clipboard history adapter and state. Read text and image entries, retain stable IDs, timestamps and MIME type, remove entries, pin/unpin with user-data persistence, update on new clipboard changes, and bound history/preview memory. Handle unavailable backend and malformed entries. | A real text entry and image entry can be listed and previewed; delete and pin survive panel reopen, with restart persistence verified where specified. No clipboard payload is written to the source tree or logs. |
| C2 | Not started | Build the clipboard panel and search/selection behavior to match the reference. Connect it to C1 and shared open-panel coordination. Show real previews and accurate states and counts. | Keyboard, mouse, search, delete, pin, responsive layout, focus, and outside-click behavior pass on an isolated running config. Inspect same-size mock and QML screenshots, correct visible differences, and record evidence. |
| C3 | Not started | Complete clipboard selection-to-paste behavior. Copy the selected MIME payload back to the Wayland clipboard, close and return focus to the prior application, then issue paste only after focus is ready. Preserve image MIME and multiline text. Do not move an item to recent or show success before the operation succeeds. | Paste text and an image into suitable real applications. Confirm the target is the app that had focus before opening the panel; record failure behavior and focus timing. |
| C4 | Not started | Prepare a real emoji catalog with names, keywords, categories, and Unicode sequences. Define dataset source/version and licensing in the progress log. Store recent selections under the user data directory, starting empty. | Representative emoji, including multi-codepoint sequences, search and category data load on Quickshell 0.3.2; recent selections persist across restart. |
| C5 | Not started | Build the emoji panel, keyboard navigation, category tabs, detail footer, copy action, and confirmation feedback. Use C4's catalog and the same overlay coordination as the clipboard panel. | Keyboard and mouse navigation, search, category cycling, empty/recent states, and actual `wl-copy` output pass. Inspect same-size mock and QML screenshots at normal and narrow widths, correct visible differences, and record evidence. |
| C6 | Not started | Wire Apriell IPC and the existing `Super+V` / `Super+Period` bindings to the two panels. Check `Super+Alt+V` and the existing quick-paste chord deliberately; preserve or document their behavior. Review one-panel-at-a-time switching, screen targeting, launcher/notification coexistence, and active-shell behavior. | Effective live shortcuts open the intended panel; pasting and emoji copying work end to end; `qmllint` on changed QML, `git diff --check`, `qs` runtime log, and final live-shell screenshots compared with the mock are recorded. |

## Implementation boundaries

- Use Quickshell QML and the existing Wayland/Hyprland services. Verify any Process, IPC, focus, and clipboard API against the installed 0.3.x runtime before coding. A helper under `helpers/` is appropriate if MIME-safe binary history or emoji catalog parsing cannot be handled cleanly in QML.
- Keep one feature instance per screen through `features/Screen.qml`, with one shared selection/open state where shortcuts need to choose a screen. Use `PanelController` so a launcher, notification drawer, or other panel closes when either picker opens.
- Store pin metadata and emoji recents under the user's data directory. If a history backend already persists clipboard data, use it rather than duplicating payloads in project files. Define cleanup, size limits, and image eviction in C0/C1.
- Clipboard history can contain secrets. Avoid content in logs, command arguments, toast previews, test screenshots, and shell history. Check how the selected backend treats secret MIME types and sensitive applications before enabling watchers.
- Do not add comments to project files. Keep the HTML unchanged, preserve existing edits, and do not treat its sample entries as live data.

## Overall acceptance

Both desktop shortcuts open the right panel on a running shell. Clipboard entries come from real current history, with accurate text/image previews, pin/delete/search, and successful paste into the previously focused app. Emoji search and categories use a genuine catalog, recent picks persist, and selecting an emoji writes its exact Unicode sequence to the clipboard. Both panels match the reference geometry and states at desktop and narrow widths, coordinate through the existing panel controller, and produce no new Quickshell startup errors. Each outcome and any remaining limitation is recorded in the progress document.
