# Apriell Shell: Retro Classic Dark migration plan

Status: R8 whole-shell review complete with the verification limits recorded below.

## Goal and references

Move every Apriell shell surface to the visual language in [Apriell Shell Retro Classic Dark.html](Apriell%20Shell%20Retro%20Classic%20Dark.html), one independently reviewable phase at a time. Keep the existing Quickshell services, real system data, shortcuts, persistence, confirmations, and multi-monitor behavior working throughout the migration.

Screenshot evidence in `baseline/` and `r1/` through `r8/` remains local and is excluded from Git.

The HTML is the visual and interaction target for this migration. Its device names, PIDs, battery readings, events, notifications, app list, and CSS wallpapers are demonstration data. The current [monochrome behavior documentation](../../monochrome/Apriell%20Shell%20Monochrome%20Documentation.md) and live QML are the behavior baseline where the retro mock does not specify a real integration. `AGENTS.md` also names `Hyprland Topbar Features and Quickshell Integration.md` and `Hyprland Topbar(1).html`, but neither file is present in this checkout as of 2026-12-16. Locate or restore them before using them to settle a behavior conflict.

This plan covers the Quickshell UI composed by `shell.qml`, including the screenshot selector even though it has no direct counterpart in the mock. Desktop applications and the configuration packages under `integrations/` need their own visual references and separate work items if the requested scope later includes them. The migration does not install fonts, alter Hyprland autostart, or restart the active shell as part of planning.

## Visual contract to preserve across phases

| Element | Retro Classic Dark target |
| --- | --- |
| Palette | Warm charcoal `#2e2d2a`, warm text and highlight `#dedbd2`, secondary text `#9a978f`, muted text `#6a675f`, alert red `#e07070`, inverse text `#3a3935` |
| Type | Pixelify Sans at a 13 px base in the mock; check local font availability and Qt rendering before adopting it. Keep a documented fallback. |
| Geometry | Square edges; 30 px topbar; 24 px bar controls; 2 px light panel outlines with a 3 px hard offset shadow where the mock uses a floating panel |
| Bar | Solid charcoal background, 2 px light bottom rule, transparent pills at rest, light-on-dark inverse hover, outlined workspace group |
| Panels | Solid backgrounds without blur; square toggles, inputs, selection states, compact spacing, and the mock's short hover/open transitions |
| Notifications | 360 px right edge toast rail and history drawer below the bar; critical cards invert the palette |
| Launcher | 340 px left drawer below the bar with search, rows, selection, footer hints, and a dimmed outside area |
| OSD | Bottom centered compact volume and brightness surface with segmented tracks; the hover zone shows both controls |
| Wallpaper picker | Centered horizontal thumbnail strip with a selected outline and live preview; use real wallpaper files and the existing save/revert behavior |

The mock uses CSS `backdrop-filter`, browser font loading, and generated wallpaper patterns. QML implementation must match the visible result using installed Qt/Quickshell capabilities and real local resources. Record any visible deviation in the phase log.

## Architecture and ordering

`shell.qml` creates `WallpaperBackground` and one `Screen` per display. `Screen.qml` composes `Bar`, `NotificationOverlay`, `AppDrawer`, `Osd`, `ScreenshotSelector`, and `WallpaperPicker`. Shared retro color and type values live in `core/Theme.qml`. `components/Pill.qml` and `components/HoverPopup.qml` carry common bar and popup presentation. The topbar's window, calendar, Bluetooth, network, battery, and power panels remain in `features/topbar/Bar.qml` with their service bindings.

Implement phases in order. Each phase should end with a distinct reviewable change and a record in the progress table. A phase can be split into smaller changes if it remains possible to run a coherent shell between changes. Do not switch `Theme.qml` globally to the new colors until the same phase updates all shared component assumptions that would otherwise make the running shell unreadable.

| ID | Status | Work and primary files | Exit evidence |
| --- | --- | --- | --- |
| R0 | Done | Capture baseline screenshots and interaction notes for each shell surface; inventory hard-coded style values; check Pixelify Sans installation and installed Quickshell 0.3.x APIs. Record monitor sizes and any baseline warnings. | Baseline evidence paths and known issues entered in the phase log. |
| R1 | Done | Build the shared retro tokens and primitives in `core/Theme.qml`, `components/Icon.qml`, `components/Pill.qml`, and `components/HoverPopup.qml`. Specify colors, type, spacing, outlines, hard shadows, hover timing, and inverse states. | Common controls render consistently; active popup coordination and 200 ms pointer-leave close still work. |
| R2 | Done | Restyle the 30 px bar and its workspace, title, clock, bell, connectivity, battery, and power controls in `features/topbar/Bar.qml`. | Compare against the mock at matching scale on each monitor; live workspace/title/status values and bar clicks still work. |
| R3 | Done | Restyle window actions, calendar, Bluetooth, network, battery, and power panels in `features/topbar/Bar.qml` and `features/topbar/EventRow.qml`. Extract shared presentation only when at least two surfaces use it. | Check all open, close, focus, hover, empty, loading, error, selected, and confirmation states; destructive actions still ask for confirmation; calendar manual events persist separately. |
| R4 | Done | Restyle the right-edge notifications and history in `features/notifications/NotificationOverlay.qml`. | Normal, low, and critical notifications; DND, actions, timeouts, dismissal, history, and rail/history positioning match the reference and retain real notification data. |
| R5 | Done | Restyle the left launcher in `features/launcher/AppDrawer.qml`. | Test real desktop entries, search, keyboard and pointer selection, calculator/command modes if present, outside click, Escape, Super binding, and multi-monitor behavior. |
| R6 | Done | Restyle `features/osd/Osd.qml` and `features/osd/OsdRow.qml`. | Check real audio and brightness updates, mute, scroll/drag, compact timeout, hover zone, and external-display behavior. |
| R7 | Done | Restyle `features/WallpaperPicker.qml`, `features/WallpaperBackground.qml`, and `features/ScreenshotSelector.qml`. Keep the selector visually consistent where the mock is silent. | Test real wallpaper discovery, preview, apply, cancel/revert, persistence, screenshot selection, and all display sizes. |
| R8 | Done | Review the entire shell side by side with the mock; remove obsolete monochrome style overrides in QML; document final deviations and update relevant shell documentation. | Whole-shell visual and interaction review, fresh runtime log, and limits recorded below. |

R4-R7 do not depend on one another after R1, but the progress table and change history should keep each surface separate. The selected implementation order is R2, R3, R4, R5, R6, R7 so the bar establishes scale and panel placement first.

## Phase procedure and tracking

For each phase, update its status to `In progress`, then fill in one phase log entry before editing. Record the exact mock elements and current QML entry points affected. After editing, record the changed files, any decision or deviation, static check results, runtime result, screenshots, and remaining issues. Mark `Done` only when the exit evidence is present; use `Blocked` with a reason when progress stops. Keep a separately revertible change boundary per phase. If commits are requested, make one searchable commit per completed phase and record its hash.

Use this template for each phase log entry:

| Field | Entry |
| --- | --- |
| Phase, date, status |  |
| Mock elements and target states |  |
| Current behavior and data source |  |
| Changed files or commit |  |
| Visual evidence and display size |  |
| Interaction and data checks |  |
| `qmllint`, `git diff --check`, Quickshell version, runtime log |  |
| Deviations, blockers, follow-up |  |

## Verification gate

Run `qmllint` on changed QML files and `git diff --check` for every implementation phase. Check `qs --version` and the installed 0.3.x API before changing bindings. A static pass does not establish a working or visually matching shell: run the config in a way that does not displace the user's active instance, inspect fresh `qs log -c apriell`, and compare actual screenshots of the relevant states with the HTML. Obtain authorization before restarting the active shell or changing Hyprland autostart. Record when runtime or visual verification could not be performed.

Acceptance for R8 includes one bar per monitor; one shared open popup; 200 ms delayed close after leaving trigger and panel; readable focus and inverse states; real service values; no mock records in live UI; working confirmation paths; and preserved launcher, OSD, wallpaper, screenshot, calendar, and notification behavior.

## Progress log

| Date | Phase | Status | Evidence or decision |
| --- | --- | --- | --- |
| 2026-12-16 | Plan | Done | Read the retro HTML and mapped the current shell composition. Installed Quickshell reports 0.3.2. No QML changes or runtime/visual verification performed. |
| 2026-12-16 | R0 | Done | Baseline images and limits recorded below. The live shell remains on the monochrome styling; no QML or runtime configuration changed. |
| 2026-12-16 | R1 | Done | Added opt-in shared retro tokens and controls, then verified them in a temporary Quickshell preview. Details and limits are recorded below. |
| 2026-12-16 | R2 | Done | The live-data bar was restyled and compared with a 1920×1080 rendering of the HTML. An isolated Quickshell instance verified workspace switching, title updates, calendar and power popup triggers, and inverse hover. Details and limits are recorded below. |
| 2026-12-16 | R3 | Done | All six topbar panels use retro presentation. Open, close, hover, selected, focus, empty, scan loading, Wi-Fi retry, and confirmation states were inspected in an isolated runtime; temporary manual events were persisted and removed. Details and limits are recorded below. |
| 2026-12-16 | R4 | Done | Restyled the notification rail and history drawer and verified severity, action, timeout, DND, dismissal, removal, clearing, and empty states in an isolated Quickshell preview. Details and limits are recorded below. |
| 2026-12-16 | R5 | Done | Restyled the live-entry launcher and verified search, keyboard and pointer selection, calculator and command displays, launch, Escape, outside click, Super toggle, and horizontal animation. Details and limits are recorded below. |
| 2026-12-16 | R6 | Done | The compact retro OSD was compared with the HTML and verified against real Pipewire and backlight values. Hover, mute, track and zone scrolling, dragging, and dismissal were exercised in an isolated preview. Details and limits are recorded below. |
| 2026-12-16 | R7 | Done | Restyled the real-file wallpaper picker and screenshot selector, fixed wallpaper state writing, and verified preview, revert, apply, restart persistence, selector controls, and direct capture in an isolated run. Details and limits are recorded below. |
| 2026-12-16 | R8 | Done | Removed the remaining legacy palette and shared-component branches, compared the integrated bar and panels with the HTML and phase evidence, and updated shell documentation. Details and limits are recorded below. |
| 2026-12-16 | Font alignment | Done | Bundled the official Pixelify Sans variable TTF and OFL license under `assets/fonts/`, loaded it through `core/Theme.qml`, and kept JetBrains Mono as a load-failure fallback. An isolated Quickshell 0.3.2 preview reported `Pixelify Sans` as the active Qt family and rendered the 30 px bar with the mock's pixel lettering. The active shell was then restarted by request; its single live bar showed the new font and its fresh log had no QML errors. |

### R8 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R8, 2026-12-16, Done. |
| Mock elements and target states | All surfaces composed by `shell.qml`: 30 px bar, square topbar panels, right notifications, left launcher, bottom OSD, centered wallpaper picker, and matching screenshot selector. Reviewed the HTML and R2–R7 captures at 1920×1080, scale 1. |
| Current behavior and data source | Existing Hyprland, Bluetooth, NetworkManager, UPower, Pipewire, brightness, notification, launcher, calendar, wallpaper, and screenshot integrations remain the data and action sources. No demo values were introduced. `PanelController` remains the single open-panel coordinator with a 200 ms delayed close. |
| Changed files or commit | Removed the legacy monochrome palette from `core/Theme.qml`, the old presentation branches from `components/Icon.qml`, `components/Pill.qml`, and `components/HoverPopup.qml`, and obsolete opt-in flags from `features/topbar/Bar.qml`, `features/notifications/NotificationOverlay.qml`, and `features/osd/OsdRow.qml`. Updated `features/README.md`, added `IMPLEMENTATION.md`, this plan, and `r8/` captures. Feature commit: `ab31263`. Image evidence remains local and is not committed. |
| Visual evidence and display size | `r8/bar.png`, `r8/calendar.png`, `r8/power.png`, and `r8/launcher.png` capture the isolated full-shell preview at 1920×1080, scale 1. The bar was compared to `r2/mock-1920x1080.png`, and the integrated panels were checked against the HTML and R3–R7 evidence. The preview bar's reserved zone was disabled only in the temporary wrapper so it sat at y=0 while the active shell kept its own 30 px zone. |
| Interaction and data checks | The preview loaded every `Screen.qml` feature. IPC changed the shared panel from calendar to power, then the launcher; status showed only one current panel. The bar displayed live workspace, title, date, Bluetooth, network, and battery data. The preview reported real audio at 72%, brightness at 100%, and 14 real wallpaper files. Focused R3–R7 phase logs record confirmation, manual-event persistence, notification actions and DND, launcher input, OSD controls, wallpaper apply/revert, and screenshot capture. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | `qmllint` passed on all R8-modified QML files and `git diff --check` passed. A QML search found no remaining references to the legacy Theme properties, opt-in `retro` flags, `invertOnHover`, or blur effect. Quickshell is 0.3.2. The isolated full-shell preview loaded without QML errors; its only warning was the expected notification-server D-Bus conflict with the active shell. The active shell was not restarted. |
| Deviations, blockers, follow-up | Pixelify Sans is unavailable, so JetBrains Mono remains the visible font difference. Live data changes text, rows, and widths from mock samples; the launcher recent group has no real source and is omitted. In the integrated preview, the notification drawer and wallpaper picker opened through IPC but closed before stable captures; R4 and R7 separately verified those surfaces. The single physical display cannot verify real multi-monitor placement or selector behavior. Details are in `IMPLEMENTATION.md`. |

### R7 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R7, 2026-12-16, Done. |
| Mock elements and target states | A centered 720 px horizontal wallpaper strip below the bar with solid charcoal, a 2 px light outline, 3 px hard shadow, 180 px thumbnails, scaled selected tile, and current-wallpaper marker. The screenshot selector has no HTML counterpart, so it uses the same retro palette, outline, shadow, and inverse hover. Entry points are `features/WallpaperPicker.qml`, `features/WallpaperBackground.qml`, `features/ScreenshotSelector.qml`, and `core/Wallpaper.qml`. |
| Current behavior and data source | The picker still discovers real image files under the user's `Pictures/Wallpapers`, previews through the existing background crossfade, and stores the applied path under `~/.local/state/apriell/wallpaper`. The background fallback now uses the mock's warm desktop color. The old `writeAdapter()` call failed because this `FileView` has no adapter; [Quickshell 0.3.2 FileView](https://quickshell.org/docs/v0.3.2/types/Quickshell.Io/FileView/) saves plain text through `setText()`, so the extra call was removed. Screenshot capture and notification behavior remain in `core/Screenshot.qml` and `helpers/ScreenshotHelper.py`. |
| Changed files or commit | `core/Theme.qml`, `core/Wallpaper.qml`, `features/WallpaperPicker.qml`, `features/WallpaperBackground.qml`, `features/ScreenshotSelector.qml`, this plan, and `r7/` evidence images. Feature commit: `eef4a41`. Image evidence remains local and is not committed. |
| Visual evidence and display size | `r7/picker.png` and `r7/preview-selection.png` show real wallpaper files in the final 720 px panel at 1920×1080, scale 1; `r7/mock-picker.png` renders the HTML at the same size. `r7/selector.png` and `r7/selector-hover.png` show the bottom-centered selector using a temporary two-display fixture, including a real eDP-1 entry and a TEST-2 placeholder that exists only in `/tmp`. The selected wallpaper tile is no longer vertically clipped during its scale animation. |
| Interaction and data checks | The isolated picker found 14 real images. Arrow keys, hover, and R changed selection and preview; Escape and outside click cleared preview without changing the saved path. Enter and thumbnail click applied real files. With `HOME` redirected to `/tmp/apriell-r7-home`, the written path survived a fresh Quickshell preview startup; the user's saved path remained unchanged. The synthetic selector showed inverse hover and Cancel, and clicking its real eDP-1 entry captured a screenshot. The one-monitor `screenshot begin` path also captured directly without opening the selector. Both test images were removed from the temporary home. The original image clipboard was restored and verified by hash after capture. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | `qmllint` passed for `core/Theme.qml`, `features/WallpaperPicker.qml`, and `features/WallpaperBackground.qml`; `git diff --check` passed. `qmllint` exits 255 without a diagnostic for `core/Wallpaper.qml` and `features/ScreenshotSelector.qml` both before and after R7, but the isolated Quickshell 0.3.2 preview loaded both without QML errors. Its only warning was the expected notification-server D-Bus conflict with the active shell. The active shell was not restarted. |
| Deviations, blockers, follow-up | Pixelify Sans remains unavailable, so shared JetBrains Mono differs from the mock. The HTML's wallpaper patterns are examples; live thumbnails use real files. The mock's partially translucent picker was made solid under the migration visual contract. Only one physical monitor was available, so actual multi-monitor placement and capture selection remain unverified; the temporary fixture verified layout and pointer paths. Full-screen application windows prevented a retained screenshot of the desktop background crossfade, though the preview state and background layer updated. |

### R6 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R6, 2026-12-16, Done. |
| Mock elements and target states | A bottom-centered 340 px OSD above an 8 px hover zone, solid charcoal, 2 px light outline, 3 px hard offset shadow, compact volume and brightness rows, segmented tracks, muted state, and short show and hide transitions. Entry points are `features/osd/Osd.qml` and `features/osd/OsdRow.qml`; `core/Audio.qml` and `core/Brightness.qml` remain the service sources. |
| Current behavior and data source | Volume and mute still use the Quickshell Pipewire service. Brightness still uses the installed backlight adapter and its existing `brightnessctl` writer. The OSD still follows the focused Hyprland monitor and uses its 1.6-second flash and 450 ms pointer-leave timers. Wheel input now runs through the mouse areas that own the interactive track and hover zone. |
| Changed files or commit | `features/osd/Osd.qml`, `features/osd/OsdRow.qml`, this plan, and `r6/` visual evidence. Feature commit: `b2da332`. Image evidence remains local and is not committed. |
| Visual evidence and display size | `r6/volume.png`, `r6/brightness.png`, `r6/hover-both.png`, and `r6/muted.png` were captured from the isolated preview at 1920×1080, scale 1. `r6/mock-1920x1080.png` is the corresponding HTML OSD crop at the same display size. The final OSD measured 340×43 for one row and 340×80 for two rows, with its visible surface ending 8 px above the bottom edge. |
| Interaction and data checks | The volume slider changed the real sink level and was restored to 72%; the brightness slider changed the backlight and was restored to 100%. The volume icon toggled mute on and off. The bottom hover zone revealed both rows and closed after pointer leave. One wheel step on the hover zone changed volume by 5 points; track wheel steps changed volume and brightness by 5 points. After dragging and leaving, the OSD dismissed; a compact flash also timed out. Final values were unmuted volume 72% and brightness 100%. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | `qmllint features/osd/OsdRow.qml` and `git diff --check` passed. `qmllint features/osd/Osd.qml` exits 255 without a diagnostic, including with `-I .`; this same local lint limitation was noted before R6. Quickshell is 0.3.2. Fresh isolated previews loaded without QML warnings or errors and were stopped after testing. The active shell was not restarted. |
| Deviations, blockers, follow-up | Pixelify Sans remains unavailable, so the OSD uses JetBrains Mono. Only the built-in eDP-1 monitor was available; external-display placement and the brightness-unavailable state could not be exercised. The active shell retains its pre-existing host portal and wallpaper `FileView` warnings. |

### R5 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R5, 2026-12-16, Done. |
| Mock elements and target states | A 340 px left drawer beneath the 30 px bar with a solid charcoal surface, 2 px light outline, 3 px hard offset shadow, dimmed outside area, compact search and count, square entry icons, inverse selected row, empty result, and bottom keyboard hints. Entry points are `features/launcher/AppDrawer.qml` and the unchanged `core/Launcher.qml` state and IPC. |
| Current behavior and data source | The list and search still use `DesktopEntries.applications`; selected apps still call `DesktopEntry.execute()`. The launcher singleton still coordinates the bar click, IPC, and standalone Super release binding. The calculator and command paths retain their existing actions. Removed the false RECENT heading because no recent-usage source exists; the drawer now shows one truthful APPS section and gives each delegate its correct real entry and index. |
| Changed files or commit | `features/launcher/AppDrawer.qml`, this plan, and `r5/` visual evidence. Feature commit: `3a5cf67`. Image evidence remains local and is not committed. |
| Visual evidence and display size | `r5/launcher.png`, `r5/search.png`, `r5/keyboard-selection.png`, `r5/calculator.png`, `r5/command.png`, and `r5/empty.png` were captured from an isolated Quickshell preview on the 1920×1080, scale 1 display. `r5/mock-1920x1080.png` renders the local HTML at the same size with its launcher open. A frame captured during opening showed the panel moving horizontally from offscreen left; its final state appeared flush at x=0 below the 30 px bar. |
| Interaction and data checks | Real desktop entries rendered and a Firefox search returned one result. A category search returned multiple results; Down changed selection and pointer hover selected a different row. Calculator input `=2+3*4` displayed 14; `!echo hello` displayed the command target; an unmatched query displayed No matches. Pressing Enter on the real Foot entry launched a new Foot window, which was then closed. Escape and outside click closed the preview. A Super key tap opened the active launcher and a second tap closed it. No command was run and the clipboard was not changed during mode-display checks. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | `qmllint features/launcher/AppDrawer.qml` and `git diff --check` passed. Quickshell is 0.3.2. The isolated preview loaded without QML warnings or errors and was stopped after testing. The active shell was not restarted; its existing host portal and wallpaper `FileView` warnings remain in `qs log -c apriell`. |
| Deviations, blockers, follow-up | Pixelify Sans remains unavailable, so JetBrains Mono differs from the mock. The mock's RECENT sample group is omitted until a real recent-usage source exists. The local HTML uses a partly translucent launcher while the migration visual contract calls for a solid surface, so the implementation uses solid charcoal. One monitor was available; placement on additional displays remains unverified. Calculator copying and command execution were not invoked during this visual phase. |

### R4 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R4, 2026-12-16, Done. |
| Mock elements and target states | A 360 px right-edge toast rail below the 30 px bar, adjacent 360 px history drawer, solid warm charcoal cards, 4 px toast left rule, 2 px drawer left rule, square DND toggle, inverse critical cards, action and dismissal controls, timed progress, and short slide transitions. Entry points are `features/notifications/NotificationOverlay.qml` and the existing `core/Notifications.qml` state. |
| Current behavior and data source | The notification service, history, urgency, DND, timeout, dismissal, and action handlers in `core/Notifications.qml` remain the live data source and behavior. Only the QML presentation and panel placement changed. The toast card now receives its implicit height as an actual height so its contents render. |
| Changed files or commit | `features/notifications/NotificationOverlay.qml`, this plan, and `r4/` visual evidence. Feature commit: `6bdcd26`. Image evidence remains local and is not committed. |
| Visual evidence and display size | `r4/toasts.png`, `r4/history.png`, `r4/action.png`, and `r4/empty-dnd.png` show the final states cropped from a 1920×1080 display at scale 1. The toast rail begins at x=1560 under the 30 px bar; the open drawer uses the rightmost 360 px and shifts the toast rail immediately left. The preview used temporary synthetic records outside the project to avoid capturing personal notifications. |
| Interaction and data checks | Normal, low, and critical cards rendered with their urgency styles. A rendered action button invoked its callback and dismissed its toast. A 2-second toast expired while a critical toast with no timeout remained. DND suppressed a low-priority toast but retained it in history. The drawer DND toggle and Clear button worked by pointer; individual history removal and the empty state were verified. The critical close button dismissed its toast. The preview used the unchanged notification service methods; no mock records were added to the live config. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | `qmllint features/notifications/NotificationOverlay.qml` and `git diff --check` passed. Quickshell is 0.3.2. The isolated preview loaded without QML errors. Its notification server could not claim D-Bus while the active shell owned it, so fixtures were delivered to the preview through temporary IPC. The active shell log still reports its existing host portal and wallpaper `FileView` warnings. The active shell was not restarted. |
| Deviations, blockers, follow-up | Pixelify Sans is unavailable, so the JetBrains Mono fallback differs visibly from the mock. One monitor was available, so placement on other displays remains unverified. A real external notification was not routed to the isolated preview because the active instance owns the D-Bus notification service. The preview was stopped after testing. |

### R3 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R3, 2026-12-16, Done. |
| Mock elements and target states | Solid warm charcoal window, Bluetooth, Wi-Fi, battery, power, and calendar popups with 2 px light outlines and 3 px hard shadows. Rows use short 120 ms light inverse hover; toggles and manual-event inputs are square and outlined. Calendar days show hover and selection, live events use an inverse badge, and destructive window and power choices show confirmation screens. Entry points are the six `HoverPopup` instances in `features/topbar/Bar.qml` and `features/topbar/EventRow.qml`. |
| Current behavior and data source | Existing Hyprland window actions, Bluetooth devices, NetworkManager networks, UPower battery, and calendar sync remain the data and action sources. `CalendarData.qml` keeps Google events in memory and manual events in the user's data directory. No service action or storage schema was changed. `HoverPopup.qml` now sizes itself from visible column content so confirmation screens shrink to their actual height. |
| Changed files or commit | `features/topbar/Bar.qml`, `features/topbar/EventRow.qml`, `components/HoverPopup.qml`, `core/Theme.qml`, this plan, and `r3/` evidence images. Feature commit: `c1d96ed`. Image evidence remains local and is not committed. |
| Visual evidence and display size | `r3/calendar.png`, `r3/calendar-selection-focus.png`, `r3/power.png`, and `r3/power-confirm.png` were cropped from a 1920×1080, scale 1 display. Window actions, Bluetooth devices, Wi-Fi networks and retry, and battery health were inspected live. Their captures were kept out of the project because they include a PID, device or network names, or public IP. |
| Interaction and data checks | Opening and leaving panels kept one shared popup active and used the existing 200 ms close timer. Window Force kill and power Restart each showed a confirmation; both were canceled without executing the action. Calendar selected-day outline, no-event state, holiday event row, and manual title focus were observed. Bluetooth showed an unconnected device and its footer; Wi-Fi showed connected and available networks, a retry input through a temporary pending-network state, and `Scanning…` after a normal refresh. Battery showed live health, charge, and capacity. In an isolated instance with `XDG_DATA_HOME=/tmp/apriell-r3-data`, adding a manual event wrote it to `topbar/manual-events.json`; removing it returned the file to `[]`. The user's calendar data was untouched. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | `qmllint` passed on `core/Theme.qml`, `components/HoverPopup.qml`, `features/topbar/Bar.qml`, and `features/topbar/EventRow.qml`. `git diff --check` passed. Quickshell is 0.3.2. Fresh isolated runs loaded without QML errors. They reported only the expected notification-server registration conflict with the active instance; the active shell was not restarted. |
| Deviations, blockers, follow-up | Pixelify Sans remains unavailable, so the installed JetBrains Mono fallback differs visibly from the mock. A real Wi-Fi connection failure was not induced; the retry UI was inspected using a temporary pending-network state without connecting or disconnecting. The single-monitor setup cannot prove placement on other displays. The isolated preview was stopped after testing. |

### R2 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R2, 2026-12-16, Done. |
| Mock elements and target states | Solid 30 px `#2e2d2a` bar with a 2 px `#dedbd2` bottom rule, transparent 24 px controls, 1 px outlined workspace group, inverse light hover, compact title, centered clock, and bell, Bluetooth, network, battery, and power status. Entry point: the bar section of `features/topbar/Bar.qml`; the popup bodies are R3. |
| Current behavior and data source | Workspace and title still use Hyprland; notifications still use the existing notification singleton; Bluetooth, network, and battery still use their installed Quickshell services; the clock still uses `SystemClock`. Bar click and hover handlers retain their existing actions. The R1 retro `Pill.foreground` now drives bar icon and text contrast. |
| Changed files or commit | `features/topbar/Bar.qml`, this plan, and `r2/` visual evidence. Feature commit: `c75c190`. Image evidence remains local and is not committed. |
| Visual evidence and display size | `r2/bar-1920x30.png` captures the final bar at 1920×1080, scale 1. `r2/mock-1920x1080.png` renders the local HTML at the same viewport size. `r2/power-280x260.png` captures the inverse power hover and existing popup. The launcher grid, workspace outline, title start, centered clock, and bottom rule were compared at native scale. The bar uses real status values, so right-side text and widths differ from the mock samples. |
| Interaction and data checks | The temporary bar switched from workspace 1 to 2 and back; the selected workspace and real window title updated. Hovering the clock opened the existing calendar; hovering power opened the existing power menu without activating a power action. The power pill inverted icon and background colors. Pointer movement across status controls opened their shared popups one at a time. No network or Bluetooth service was toggled. Launcher and notification drawer click targets retain their bindings; their full surface behavior is covered in R5 and R4. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | `qmllint features/topbar/Bar.qml` and `git diff --check` passed. Quickshell is 0.3.2. The isolated preview loaded and showed no QML errors; its notification singleton reported an expected registration conflict with the already active notification server. The user's active shell was not restarted. |
| Deviations, blockers, follow-up | Pixelify Sans is still unavailable, so the bar renders with the R1 JetBrains Mono fallback and differs visibly from the mock's pixel font. The topbar popup bodies are still monochrome until R3. The test display had one monitor; repeat the visual and interaction review on additional monitors when available. The isolated test bar was stopped after capture. |

### R1 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R1, 2026-12-16, Done. |
| Mock elements and target states | Warm charcoal `#2e2d2a`, light `#dedbd2`, secondary and muted text, red alert, 13 px target type, 24 px transparent pills with inverse hover, 14 px icons, 2 px popup outlines, 3 px hard offset shadow, and 150–160 ms transitions. Entry points: `core/Theme.qml`, `components/Icon.qml`, `components/Pill.qml`, and `components/HoverPopup.qml`. |
| Current behavior and data source | `Theme.qml` previously exposed monochrome tokens; `Pill.qml` owned hover and click behavior; `HoverPopup.qml` used `PanelController` to coordinate open panels and pointer-leave close. R1 added opt-in `retro` properties so feature surfaces can migrate phase by phase. The legacy properties and default presentation remain in place until their feature phases. |
| Changed files or commit | `core/Theme.qml`, `components/Icon.qml`, `components/Pill.qml`, `components/HoverPopup.qml`, this plan, and `r1/` preview images. Feature commit: `f223cf1`. Image evidence remains local and is not committed. |
| Visual evidence and display size | On the 1920×1080 `eDP-1` display, a temporary isolated Quickshell preview rendered `r1/popup.png`, `r1/hover.png`, and `r1/closed.png`. The preview used the new `retro` controls without replacing the active shell. Hover inverted the pill background, icon, and text; the popup showed the 2 px outline and hard shadow. |
| Interaction and data checks | The preview opened a retro popup through the existing `PanelController`; leaving the trigger and popup closed it. `PanelController.qml` still uses one current panel and its unchanged 200 ms timer. No service bindings, persistence, or destructive actions were changed. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | `qmllint` passed on all four changed QML files. `git diff --check` passed. Quickshell is 0.3.2. The isolated preview loaded with no warnings after local imports were corrected. The active shell log still has the R0 host portal and wallpaper `FileView` warnings. |
| Deviations, blockers, follow-up | Pixelify Sans is unavailable locally, so the retro font token uses installed JetBrains Mono as its fallback; the target family is recorded separately. The retro presentation is opt-in while the bar and feature surfaces still use monochrome text bindings. R2 must bind pill child text and icon colors to `Pill.foreground` for inverse hover. The temporary preview is in `/tmp/apriell-r1-preview`; only its cropped evidence images are retained in `r1/`. |

### R0 phase log

| Field | Entry |
| --- | --- |
| Phase, date, status | R0, 2026-12-16, Done. |
| Mock elements and target states | 30 px solid bar, square outlined topbar panels, 360 px right notification rail, 340 px left launcher, bottom centered OSD, centered wallpaper strip, and a visually consistent screenshot selector. Entry points are `shell.qml`, `features/Screen.qml`, `features/topbar/Bar.qml`, `features/notifications/NotificationOverlay.qml`, `features/launcher/AppDrawer.qml`, `features/osd/Osd.qml`, `features/WallpaperPicker.qml`, and `features/ScreenshotSelector.qml`. |
| Current behavior and data source | One live `eDP-1` monitor at 1920×1080, scale 1, with a 30 px reserved bar. Workspace and window title come from Hyprland; connectivity uses Bluetooth and NetworkManager; battery uses UPower; audio uses Pipewire and brightness uses the existing adapter; the launcher reads desktop entries; the wallpaper picker reads local files. `PanelController.qml` uses one current panel and a 200 ms close timer. Calendar and notifications use their current service-backed stores. The screenshot selector appears only when multiple monitors are available. |
| Changed files or commit | This plan and cropped images in `baseline/`. No QML changes or commit. |
| Visual evidence and display size | `baseline/bar-1920x30.png`, `baseline/calendar-340x530.png`, `baseline/notifications-header-360x44.png`, `baseline/launcher-340x700.png`, `baseline/osd-340x140.png`, and `baseline/wallpaper-picker-720x160.png`, all from the 1920×1080 display. The calendar is a representative topbar popup. The notification history body contains personal messages, so only its header was retained. No toast was present. The screenshot selector could not appear on the single-monitor setup. |
| Interaction and data checks | Opened and closed launcher through live IPC; opened the calendar and notification history with their bar controls and closed them; opened the wallpaper picker through IPC and observed it closed afterward without applying a wallpaper; hovered the bottom OSD zone and observed both volume and brightness controls. The bar showed live workspace, window, time, connection, and battery values. This phase did not alter service values or trigger destructive actions. Other topbar popups and multi-monitor states remain for their implementation-phase gates. |
| `qmllint`, `git diff --check`, Quickshell version, runtime log | No QML was changed, so `qmllint` was not needed. `git diff --check` passed. Quickshell is 0.3.2, revision `9b0f339b19057f4731bf3b48293307d7ef241671`. Installed QML module directories include Hyprland, Bluetooth, Networking, UPower, Wayland, and Io; service bindings were not changed. The active config loaded. Its log showed host portal registration failure and `core/Wallpaper.qml:83` reporting `Cannot call writeAdapter without an adapter`. |
| Deviations, blockers, follow-up | `fc-match 'Pixelify Sans'` resolves to Noto Sans; Pixelify Sans was not found in the local font directories. R1 should retain a documented fallback until the font is available and its Qt rendering is checked. The baseline launcher and notification panel show desktop content through translucent backgrounds; R4 and R5 should make them solid. Notification history content, an absent toast, and the single-monitor screenshot selector have no retained screenshot. |

## Decision log

| Date | Decision | Reason |
| --- | --- | --- |
| 2026-12-16 | Use the retro HTML for appearance and retain current real-service behavior until a phase explicitly changes it. | The HTML includes simulation data and browser-only effects. |
| 2026-12-16 | Keep desktop integration packages outside this plan's implementation phases. | The supplied mock only specifies the Quickshell shell; terminal, editor, GTK, Spotify, and other app themes have no corresponding retro reference here. |
