# Hyprland App Drawer: Behavior and Requirements

*Left drawer launcher · Monochrome theme · CachyOS + Hyprland + Quickshell · November 29, 2026*

## 1. Overview

This document describes the app drawer (launcher) shown in the interactive mockup `Hyprland_Topbar_Launcher.html`. It covers how every part behaves, and what the Linux system must provide before a real Quickshell build can reproduce that behavior.

The app drawer is a 340px panel that slides in from the **left screen edge**, directly under the 30px topbar. It mirrors the notification rail on the right edge, so the two drawers form a matching pair. It has a search field, a list of applications, and two extra modes (a calculator and a command runner).

The mockup is plain HTML and JavaScript with a fixed list of 12 sample apps. It is the behavior specification. The real implementation is a Quickshell configuration that reads the installed `.desktop` entries and launches the chosen one.

The design follows the rest of the topbar: JetBrains Mono, sharp corners, near-black panels, hairline white borders, and an inverted white-on-black row for the current selection.

## 2. How it behaves

### 2.1 Ways to open and close

| Action | Result |
| --- | --- |
| Tap the **Super** key (the Windows key on a physical keyboard) | Opens the drawer. Tapping it again closes it |
| Click the grid icon at the left of the topbar | Toggles the drawer |
| Click the **Open launcher** button in the mockup's lab area | Opens the drawer (mockup only) |
| **Esc** | Closes the drawer |
| Click on the dimmed area outside the panel | Closes the drawer |
| Run an entry (Enter or click) | Runs it and closes the drawer |

**How the Super tap works.** The drawer opens when Super is *released*, and only if no other key was pressed while it was held. So Super+Enter, Super+2 and other shortcuts do not open the drawer. If the window loses focus while Super is held, the pending tap is cancelled. A key repeat from holding Super does not count as a second tap.

### 2.2 What happens when it opens

- The search text is cleared and the first row is selected.
- Any other open popup is closed first: the calendar, the window menu, the hover popovers (Bluetooth, Wi-Fi, battery, power) and the notification history drawer.
- The panel slides in from the left in 0.2 seconds (`cubic-bezier(.2,.8,.2,1)`).
- The search field receives keyboard focus immediately, so you can type without clicking.
- A 42% black backdrop covers everything below the topbar. It sits above the notification toasts, so toasts are dimmed and not clickable while the drawer is open.

### 2.3 Layout

From top to bottom:

1. **Search row.** A grey `>` prompt, the text field (white text, white caret, dim placeholder `Search apps · = calc · ! run`), and a counter on the right, such as `12/12`.
2. **List.** Scrolls when it is longer than the screen. With an empty search it is split into two labeled sections, **Recent** (the first three apps) and **Apps** (the rest). Once you type, the sections disappear and a single flat list of matches is shown.
3. **Footer.** Three hints: `↑↓ move`, `↵ launch`, `esc close`.

Each row contains:

- a two-letter glyph box (for example `FF` for Firefox) instead of a colored icon, to keep the theme monochrome;
- the app name, truncated with an ellipsis if it is too long;
- the category on the right in small grey text (Browser, Terminal, Editor, Media and so on);
- a 3px left accent in 30% white.

The **selected row** is inverted: white background, dark text, dark glyph border, and a dark left accent.

### 2.4 Search

- Matching is **fuzzy subsequence**, case-insensitive. The typed letters must appear in order in the text `name + category`, but not necessarily next to each other. For example `ffx` matches Firefox, and `mdia` matches the Media apps.
- Because the category is part of the searched text, typing `media` finds Spotify and OBS Studio even though neither name contains it.
- Results whose **name starts with** the typed text are moved to the top. Other matches keep their original order.
- The counter shows the number of matches over the total number of apps.
- With no match, the list shows `No matches`, and Enter does nothing.
- Typing always resets the selection to the first result.

### 2.5 Keyboard and mouse

| Input | Result |
| --- | --- |
| Up / Down arrow | Moves the selection by one row. It stops at the first and last row and does not wrap |
| Tab / Shift+Tab | Same as Down / Up |
| Enter | Launches the selected entry |
| Esc | Closes the drawer |
| Mouse move over a row | Moves the selection to that row (the list does not re-render, so it stays smooth) |
| Click on a row | Launches that entry |
| Typing | Filters the list. Focus stays in the field |

The selected row scrolls into view when you move with the keyboard.

### 2.6 Special modes

The first character of the search decides the mode.

**`=` Calculator.** Everything after the equals sign is treated as a math expression. Only digits and the characters `+ - * / ( ) . %` plus spaces and `^` are accepted. `^` means power, and `%` is the remainder operator. The result replaces the list as a single row marked `Calculator · ↵ copy`. Pressing Enter closes the drawer and shows a confirmation toast (`Copied <result>`). If the expression is empty or invalid, the row shows `…`. In the mockup nothing is really copied.

Example: `=2*(3+4)^2` shows `98`.

**`!` Run command.** Everything after the exclamation mark is a shell command. The list is replaced by one row showing the command and the hint `Run in kitty`. Enter closes the drawer and shows a toast (`Run → <command>`). In the mockup nothing is executed.

In both modes the counter is hidden, and the Recent/Apps section labels are not shown.

### 2.7 What launching does in the mockup

Launching closes the drawer and shows a small confirmation toast through the notification system, for example `Launch → Firefox`. This toast is feedback for the demo only. It is not stored in the notification history. A real build would simply start the application, with no toast.

### 2.8 Sample data

The mockup uses 12 fixed entries. The first three count as Recent.

| App | Glyph | Category |
| --- | --- | --- |
| Firefox | FF | Browser |
| Kitty | KT | Terminal |
| Neovim | NV | Editor |
| Spotify | SP | Media |
| Discord | DC | Chat |
| Files | FL | Utility |
| Steam | SM | Games |
| Obsidian | OD | Notes |
| OBS Studio | OB | Media |
| Pavucontrol | PV | Audio |
| System Monitor | BT | System |
| Settings | ST | System |

### 2.9 Not included in the mockup

- Real application icons (by design, the glyph box replaces them).
- Ranking by how often or how recently you launch things (the Recent section is just the first three).
- Per-app actions such as New Window or Private Window.
- File search, emoji picker, clipboard history and window switching.
- Multi-monitor behavior.

## 3. Visual specification

| Token | Value |
| --- | --- |
| Font | JetBrains Mono (fallbacks: JetBrainsMono Nerd Font, system monospace), 12.5px, weight 500 |
| Panel | Width 340px (or 92% of the screen if narrower), full height under the bar |
| Panel background | `rgba(10,10,10,.94)` with 12px backdrop blur |
| Panel border | 1px `rgba(255,255,255,.16)` on the right edge only |
| Backdrop | `rgba(0,0,0,.42)`, starts at 30px from the top (below the bar) |
| Corner radius | 0 everywhere |
| Text | `#e8e8e8`, secondary `#8f8f8f`, placeholder `#4a4a4a`, input text `#ffffff` |
| Row | Padding 8px, 10px gap, 3px left accent at 30% white |
| Selected row | Background `#ffffff`, text `#0a0a0a`, category `#2a2a2a`, accent `#0a0a0a` |
| Section label | 10.5px, uppercase, 0.08em letter spacing, grey |
| Slide-in | translateX from -100% to 0, 0.2s |

## 4. What the system must provide first

Items marked **must** are required. Items marked **should** are needed for specific behaviors. Items marked **optional** are polish.

### 4.1 Core platform (must)

1. **Hyprland on Wayland.** The drawer is a layer-shell surface.
2. **Quickshell installed.** It uses Qt 6. Install `quickshell` from the Arch repositories or `quickshell-git` from the AUR, whichever your CachyOS repositories provide, and start it with `exec-once = quickshell`.
3. **Desktop entries on disk.** The app list comes from `.desktop` files. They must exist in the standard locations, and `XDG_DATA_DIRS` must include them:
   - `/usr/share/applications`
   - `~/.local/share/applications`
   - Flatpak exports: `/var/lib/flatpak/exports/share/applications` and `~/.local/share/flatpak/exports/share/applications`
4. **A complete session environment.** Apps launched from the drawer inherit Quickshell's environment. Quickshell must be started inside the Hyprland session with `WAYLAND_DISPLAY`, `XDG_*` variables and the D-Bus session address set. Otherwise apps start without a display or with the wrong theme and settings. Starting through `uwsm` handles this for you.
5. **Exclusive keyboard focus for the drawer window.** The panel must be able to take keyboard focus from the compositor, or the search field cannot receive typing.

### 4.2 Super key binding (must for the Super shortcut)

The browser mockup can see the Super key directly. On a real desktop the compositor owns it, so you need a Hyprland binding that fires on **release** of Super, plus a way to call into Quickshell:

- A Quickshell `IpcHandler` (for example target `launcher`, function `toggle`).
- A Hyprland release-bind that calls it:

```
bindr = SUPER, Super_L, exec, qs ipc call launcher toggle
```

Test that other Super shortcuts (Super+Enter, Super+number and so on) do **not** also toggle the drawer. If they do, check the Hyprland wiki for the bind flags in your version (the transparent flag `t` is the usual fix) and adjust. Also remove any older Super-key launcher binding (rofi, wofi, fuzzel) so two programs do not fight over the key.

### 4.3 Launching apps (should)

- **A terminal emulator** for entries marked `Terminal=true` and for the `!` run mode. The mockup assumes `kitty`. Quickshell does not choose a terminal for you, so decide the command (for example `kitty -e`) and use it consistently.
- **Detached launching.** Launch apps so they keep running if Quickshell reloads or crashes. Use the desktop entry's own execute function or `uwsm app -- <command>` if you use uwsm, rather than a plain child process.

### 4.4 Appearance (should)

- **Font:** `ttf-jetbrains-mono` or `ttf-jetbrains-mono-nerd`. Without it, text falls back to another monospace font and spacing changes.
- **Blur:** Hyprland blur must be enabled in the `decoration` section, and a layer rule must apply blur to the drawer by its namespace (section 7). Without the rule the panel is a flat 94% black panel, which still looks fine.

### 4.5 Features that need something extra

| Behavior | What the system needs |
| --- | --- |
| Calculator mode (`=`) | Either the JavaScript evaluator inside Quickshell, or `libqalculate` (`qalc`) for units, constants and functions |
| Copy result to clipboard | `wl-clipboard` (`wl-copy`) |
| Run mode (`!`) | A terminal command wrapper, and a decision about whether commands run in a terminal or silently |
| Recent / frequent apps | A small state file you maintain, for example JSON under `~/.local/state/`, with launch counts and last-launched times |
| Per-app actions (New Window and similar) | Read from the `Actions` entries in each `.desktop` file |
| Icons | An icon theme, if you later decide to drop the glyph boxes |
| File search (optional extension) | `plocate` or `fd` |

### 4.6 Multi-monitor (optional)

Decide whether the drawer appears on the focused monitor only (recommended) or on every monitor. Quickshell exposes the monitor list and Hyprland's focused monitor for this.

## 5. Real implementation notes (Quickshell)

The snippets are a sketch of the structure. Names come from the Quickshell modules as I know them. Check them against the documentation for the version you install, since Quickshell is still changing.

### 5.1 Architecture

- One `PanelWindow` anchored left, top and bottom, with a top margin equal to the bar height.
- A shared state object (`open`, `query`, `selected`) that the bar's grid icon, the IPC handler and the window all use.
- The model is `DesktopEntries.applications`, filtered to entries that are not hidden (`noDisplay` false).
- A filter function (fuzzy subsequence, as in section 2.4) produces the visible list.

### 5.2 Window

```
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: drawer
    visible: state.open
    anchors { top: true; left: true; bottom: true }
    margins.top: 30                       // sit below the bar
    implicitWidth: 340
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore   // never push other windows
    WlrLayershell.namespace: "qs-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
}
```

The dimmed backdrop in the mockup covers the whole screen. In Quickshell you can use a second full-screen `PanelWindow` for it, or leave it out and close the drawer on focus loss.

### 5.3 Entries

```
import Quickshell

ScriptModel {
    values: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && fuzzy(e.name + " " + e.genericName, query))
        .sort(byPrefixThenName)
}
```

Each entry exposes its name, generic name, comment, icon name, categories and an `execute()` function. For entries that must run in a terminal, wrap the command in your terminal of choice.

### 5.4 IPC

```
import Quickshell.Io

IpcHandler {
    target: "launcher"
    function toggle(): void { state.open = !state.open }
    function open(): void   { state.open = true }
    function close(): void  { state.open = false }
}
```

Call it with `qs ipc call launcher toggle`. The bar's grid icon calls the same function.

### 5.5 Behavior to copy exactly

- Reset query and selection on every open.
- Clamp the selection at both ends, with no wrap-around.
- Hover moves the selection, and click launches.
- Close on Esc, on a click outside, and after launching.
- Close the notification history drawer, calendar and other popovers when the drawer opens, and the reverse.

## 6. Mockup versus real system

| Area | Mockup | Real implementation |
| --- | --- | --- |
| App list | 12 hard-coded sample apps | `DesktopEntries` from installed `.desktop` files |
| Recent section | First three apps | Ranked by launch history you store |
| Super key | Browser key events (tap and release) | Hyprland `bindr` plus Quickshell IPC |
| Launch | Demo toast | Detached process start |
| Calculator copy | Demo toast | `wl-copy` |
| Run mode | Demo toast | Command run in your terminal |
| Icons | Two-letter glyph | Glyph from the app name (or an icon theme if you change your mind) |
| Monitors | One screen | Focused monitor recommended |
| Backdrop over toasts | Covers the notification rail | Depends on layer order, decide which should win |

## 7. Hyprland configuration

```
# hyprland.conf
exec-once = quickshell
bindr = SUPER, Super_L, exec, qs ipc call launcher toggle
```

Add a layer rule for the namespace `qs-launcher` to enable blur and to ignore fully transparent pixels so the blur follows the panel shape. The syntax of layer rules has changed between Hyprland releases, so copy the exact form from the Hyprland wiki for your installed version.

If you see a double animation, disable the compositor's built-in layer animation for that namespace and keep your own slide.

## 8. Testing

Run these once the setup is complete.

```
# Is Quickshell running and is the IPC target there?
qs ipc show

# Toggle the drawer without the keyboard
qs ipc call launcher toggle

# Are desktop entries visible, and are Flatpak paths in the search path?
ls /usr/share/applications | head
echo $XDG_DATA_DIRS

# Check a broken entry
desktop-file-validate /usr/share/applications/firefox.desktop
```

## 9. Acceptance checklist

The app drawer works completely when all of these are true:

- [ ] Tapping Super opens the drawer, and tapping again closes it.
- [ ] Super+Enter and other Super combinations do not open it.
- [ ] The search field has focus as soon as the drawer opens, with no click needed.
- [ ] Typing `ffx` finds Firefox, and typing a category such as `media` finds media apps.
- [ ] Up, Down and Tab move the selection and stop at the ends.
- [ ] Enter and click both launch the app, and the drawer closes.
- [ ] Launched apps keep running after a Quickshell reload.
- [ ] Terminal apps open in your terminal.
- [ ] `=2*(3+4)` shows `14`, and `!ls` shows a run row.
- [ ] Esc and a click outside both close it.
- [ ] Opening it closes the notification history, and the reverse.
- [ ] Flatpak apps appear in the list.
- [ ] Blur works behind the panel (or you have accepted the flat panel).

## 10. Troubleshooting

| Symptom | Likely cause and fix |
| --- | --- |
| Super does nothing | The Hyprland `bindr` is missing, the IPC handler name does not match, or another binding already uses Super. Test with `qs ipc call launcher toggle` first |
| Every Super shortcut also toggles the drawer | The release bind fires after combos. Check the bind flags for your Hyprland version |
| Typing does nothing in the search field | The window does not have keyboard focus. Set exclusive keyboard focus on the layer surface |
| An app is missing from the list | Its `.desktop` file is hidden (`NoDisplay=true`), not in `XDG_DATA_DIRS`, or invalid |
| Flatpak apps are missing | The Flatpak export folders are not in `XDG_DATA_DIRS` |
| Apps start but look wrong or have no display | Quickshell was started without the full session environment. Start it through your session manager or import the variables |
| Apps close when Quickshell reloads | They were started as children of Quickshell. Launch them detached |
| Terminal apps do not appear | No terminal command is configured for `Terminal=true` entries |
| The drawer covers the topbar | Missing `margins.top: 30`. Match the margin to your bar height |
| No blur | Layer rule namespace does not match, or blur is disabled in `decoration` |
| Wrong font or misaligned text | JetBrains Mono is not installed |
