# Apriell Shell: Behavior and Requirements

*App drawer (launcher) and volume + brightness OSD · Monochrome theme · CachyOS + Hyprland + Quickshell · December 3, 2026*

## 1. Overview

This document describes two features of the interactive mockup `Apriell Shell Demo.html`: the app drawer (launcher, sections 1 to 10) and the volume and brightness OSD (sections 11 to 17). It covers how every part behaves, and what the Linux system must provide before a real Quickshell build can reproduce that behavior.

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

---

# Part 2: Volume and Brightness OSD

## 11. OSD overview and behavior

The OSD is a small panel at the **bottom edge** of the screen that shows the audio volume and the screen brightness. The left edge belongs to the app drawer and the right edge to the notification rail, so the bottom edge is the free one.

Two rules define it:

- It is **not in the top bar**. No pill, icon or counter is added to the bar.
- It is **not a notification**. It does not use the notification system, never appears in notification history, and is not affected by Do Not Disturb.

There are two ways to change a value:

1. **Keyboard.** Press the volume or brightness keys. A compact OSD appears, shows the new value, and hides itself.
2. **Hover.** Move the pointer to the bottom-center edge. A panel with both sliders opens, and you can change the values with the mouse, without any shortcut.

### 11.1 Ways to change values

| Action | Result |
| --- | --- |
| Volume up / down media key | Changes volume by 5%. Holding the key repeats |
| Mute media key | Toggles mute. Holding the key does not repeat the toggle |
| Brightness up / down media key | Changes brightness by 5%. Holding the key repeats |
| Hover the bottom-center edge | Opens the panel with both sliders. It stays open while the pointer is on it |
| Scroll wheel over a row | Changes that row by 5% (up is more, down is less) |
| Scroll wheel over the edge hot zone | Changes the volume by 5%. The panel also opens, because the pointer is hovering |
| Click or drag on a bar | Sets that row to the exact position under the pointer |
| Click the speaker icon | Toggles mute. The brightness icon does nothing |

In the browser mockup the media keys are matched by their key names (`AudioVolumeUp`, `AudioVolumeDown`, `AudioVolumeMute`, `BrightnessUp`, `BrightnessDown`, plus the older `XF86...` names). Browsers and operating systems usually keep these keys for themselves, so the mockup also accepts **Shift+Up / Down** for volume, **Shift+Left / Right** for brightness and **Shift+M** for mute. These Shift shortcuts are ignored while you type in a text field. The media keys always work, even while the launcher search field has focus. On the real system none of this key handling lives in the interface, see section 14.7.

### 11.2 Compact mode and hover mode

**Compact mode** (a key was pressed):

- Only the row that changed is shown.
- The panel slides up in 0.2 seconds and hides 1.6 seconds after the *last* change. Every new change restarts that timer, so holding a key keeps it visible.
- The timer does not run while you drag a bar.

**Hover mode** (the pointer is on the hot zone or on the panel):

- Both rows are shown.
- The panel stays open as long as the pointer is on the hot zone or the panel. It closes 0.45 seconds after the pointer leaves both.
- While you drag a bar, the panel stays open even if the pointer leaves it. If you release the mouse outside the panel, it starts the 0.45 second close.
- If the pointer is already resting on the hot zone when you press a key, the panel opens in hover mode (both rows).

**The hot zone** is an invisible strip at the bottom-center edge, 8px high and up to 280px wide (60% of the screen width on narrow screens). There is no visual indicator on purpose, you are expected to know where it is. The panel sits directly above the strip (8px from the bottom), so there is no gap to cross and the panel does not close as you move up into it.

### 11.3 Values and display

| Item | Behavior |
| --- | --- |
| Volume range | 0 to 100. Media keys and wheel changes use 5-point steps; clicking or dragging the bar sets the nearest whole percentage |
| Brightness range | 1 to 100. Media keys and wheel changes use 5-point steps; clicking or dragging the bar sets the nearest whole percentage. It never reaches 0 |
| Setting a volume above 0 | Clears mute |
| Muted | The bar dims to 25% opacity, the number is replaced by `MUTE`, and the icon changes to a speaker with a cross |
| Volume at 0 | The icon is the crossed speaker, but the number shows `0` and the bar is empty |
| Start values in the mockup | Volume 45, brightness 70 |

Each row has, from left to right: an icon (speaker or sun), a small uppercase label, a **segmented bar** (10px high, 6px segments with 2px gaps, white fill on a dim track), and the number.

### 11.4 Interaction with the rest of the shell

- The OSD sits above everything, including the launcher backdrop, so a key press shows it even while the launcher is open.
- The hot zone sits below the launcher backdrop, so hover access is not available while the launcher is open.
- It does not close or open any other popup, and no other popup closes it.
- It never creates entries in notification history and ignores DND.

## 12. Visual specification (OSD)

| Token | Value |
| --- | --- |
| Panel width | 340px (or 92% of the screen if narrower), centered |
| Panel position | 8px from the bottom edge |
| Panel background | `rgba(10,10,10,.94)` with 12px backdrop blur |
| Panel border | 1px `rgba(255,255,255,.16)` on the top, left and right (none at the bottom) |
| Corner radius | 0 |
| Row | Padding 11px 12px, 10px gap. In hover mode rows are separated by a 1px line at 10% white |
| Label | 10.5px, uppercase, 0.08em letter spacing, grey, 76px wide |
| Bar | 10px high. Track `rgba(255,255,255,.14)`, fill `#ffffff`, segments 6px with 2px gaps |
| Number | Right aligned, 36px wide, tabular figures |
| Show / hide | Opacity 0 to 1 and a 14px upward slide, 0.16s fade and 0.2s slide |
| Layer order in the mockup | OSD above the launcher backdrop, hot zone below it |

## 13. What the system must provide first (OSD)

Items marked **must** are required. Items marked **should** are needed for specific behaviors. Items marked **optional** are polish.

### 13.1 Core platform (must)

1. **Hyprland and Quickshell**, as in section 4.1.
2. **PipeWire with WirePlumber** for audio. This is the normal setup on CachyOS. Check that `wpctl status` works, and that your volume keys currently change the default output.
3. **Something that sets the volume and brightness when the keys are pressed.** The recommended way is Hyprland key binds that run `wpctl` and `brightnessctl` (section 14.7). The interface then only *observes* the values.

### 13.2 Brightness (must for the brightness row)

- **A backlight device.** Laptop panels expose one in `/sys/class/backlight/`. Run `ls /sys/class/backlight` to see its name (for example `intel_backlight` or `amdgpu_bl1`).
- **`brightnessctl`** installed, and permission to write the backlight. Its package installs the needed udev rules. If it fails with a permission error, add your user to the `video` group and log in again.
- **Desktop monitors have no backlight device.** For external monitors you need DDC/CI control: the `ddcutil` package, the `i2c-dev` kernel module loaded, and your user in the `i2c` group. If a machine has no controllable brightness at all, hide the brightness row instead of showing a control that does nothing.

### 13.3 Keys (must)

- The keyboard must send the standard keys `XF86AudioRaiseVolume`, `XF86AudioLowerVolume`, `XF86AudioMute`, `XF86MonBrightnessUp` and `XF86MonBrightnessDown`. Check what your keyboard sends with `wev`.
- Many laptops have an **Fn lock** setting (in the BIOS or with Fn+Esc) that decides whether the top row sends media keys or F1 to F12. Make sure it sends media keys.

### 13.4 No conflicting handlers (must)

- Remove any other volume or brightness OSD program, for example `swayosd`, `avizo` or `wob`. Otherwise two panels appear.
- Remove duplicate key binds. Check `hyprland.conf` and any files it sources for existing `XF86Audio*` and `XF86MonBrightness*` binds, since defaults or dotfile packs often include them.
- Do not let a notification daemon show volume popups. The OSD is meant to replace them.

### 13.5 Layer-shell windows (must)

- A separate Quickshell window for the OSD panel, on the Overlay layer, anchored to the bottom, with no keyboard focus.
- A second small window for the hover zone, anchored to the bottom, on a lower layer than the launcher.

### 13.6 Appearance (should)

- JetBrains Mono installed, as in section 4.4.
- A Hyprland layer rule for blur on the OSD namespace, in the same way as the launcher (section 7).

### 13.7 Optional

- `wev` for debugging key names.
- `ddcutil` for external monitors.
- A per-monitor setup (section 14.8).

## 14. How to develop it (Quickshell)

The snippets are sketches of the structure. Quickshell is still changing, so check module and property names (especially `Quickshell.Services.Pipewire`, `FileView` and `WheelHandler`) against the documentation for your installed version.

### 14.1 Architecture

The most reliable design splits the work in two:

- **Hyprland binds do the changing.** The key binds run `wpctl` and `brightnessctl` directly. Your volume and brightness keys keep working even if Quickshell is not running or crashes.
- **Quickshell only observes and displays.** It watches PipeWire and the backlight, and shows the OSD whenever either value changes, from any source (your keys, a script, a media player, the hover sliders). The hover sliders set values by calling the same `wpctl` or `brightnessctl` actions (or writing the PipeWire node directly).

Suggested files:

```
~/.config/quickshell/
  shell.qml              # loads everything
  services/Audio.qml     # singleton: volume, mute, setters, changed() signal
  services/Brightness.qml# singleton: percent, setter, changed() signal
  osd/Osd.qml            # state, timers, the panel window
  osd/OsdRow.qml         # one row: icon, label, segmented bar, number
  osd/HotZone.qml        # the invisible hover strip
```

Quickshell supports `pragma Singleton` and importing sibling folders. The exact import form depends on your version, so follow its documentation.

### 14.2 Audio service

```qml
// services/Audio.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0     // 0..1
    readonly property bool muted: sink?.audio?.muted ?? false
    signal changed()

    function setVolume(pct) {
        if (!sink?.audio) return
        sink.audio.muted = false
        sink.audio.volume = Math.max(0, Math.min(1, pct / 100))
    }
    function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted }

    PwObjectTracker { objects: [root.sink] }        // needed so the node's properties update
    Connections {
        target: root.sink?.audio
        function onVolumesChanged() { root.changed() }
        function onMutedChanged()  { root.changed() }
    }
}
```

The cap at 1.0 (100%) matches the `-l 1` limit used in the key binds. In Quickshell 0.3.2, `PwNodeAudio.volume` emits `volumesChanged`, so the connection uses `onVolumesChanged()`.

### 14.3 Brightness service

```qml
// services/Brightness.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real percent: 0            // 1..100
    signal changed()

    // "brightnessctl -m" prints: device,class,current,percent%,max
    Process {
        id: reader
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = parseInt(text.trim().split(",")[3])
                if (!isNaN(p) && p !== root.percent) { root.percent = p; root.changed() }
            }
        }
    }
    // re-read whenever the backlight file is written
    FileView {
        path: "/sys/class/backlight/intel_backlight/brightness"   // use your device name
        watchChanges: true
        onFileChanged: reader.running = true
    }

    Process { id: setter }
    function set(pct) {
        setter.command = ["brightnessctl", "set", Math.max(1, Math.min(100, Math.round(pct))) + "%"]
        setter.running = true
    }
    Component.onCompleted: reader.running = true
}
```

File watching catches writes made by `brightnessctl` or any program. If your hardware changes brightness by itself (some firmware-handled keys), add a slow `Timer` (for example every 2 seconds) that starts `reader`. For a perceptual brightness curve, `brightnessctl` supports an exponent option, check its manual.

### 14.4 Visibility logic

All the behavior in section 11.2 comes from four flags and two timers.

```qml
// osd/Osd.qml (logic part)
import QtQuick
import Quickshell

Scope {
    id: osd
    property string last: "v"           // "v" or "b": the row changed last
    property bool flashing: false       // compact mode is active
    property bool hovering: false       // pointer is on the hot zone or the panel
    property bool dragging: false       // a bar is being dragged
    property bool ready: false

    readonly property bool shown: flashing || hovering || dragging
    readonly property bool both: hovering || dragging     // show both rows

    Timer { id: flashTimer; interval: 1600; onTriggered: osd.flashing = false }
    Timer { id: leaveTimer; interval: 450;  onTriggered: osd.hovering = false }
    Timer { interval: 800; running: true; onTriggered: osd.ready = true }  // ignore the values read at startup

    function flash(k) { last = k; flashing = true; if (!dragging) flashTimer.restart() }
    function enter()  { leaveTimer.stop(); hovering = true }
    function leave()  { if (!dragging) leaveTimer.restart() }

    Connections { target: Audio;      function onChanged() { if (osd.ready) osd.flash("v") } }
    Connections { target: Brightness; function onChanged() { if (osd.ready) osd.flash("b") } }
}
```

The `ready` timer prevents the OSD from popping up every time Quickshell starts or reloads.

### 14.5 The panel window and the rows

```qml
PanelWindow {
    id: panel
    visible: osd.shown || content.opacity > 0       // stay alive until the fade ends
    anchors.bottom: true                            // no left/right anchor: centered
    margins.bottom: 8
    implicitWidth: 340
    implicitHeight: content.implicitHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "qs-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    HoverHandler { onHoveredChanged: hovered ? osd.enter() : osd.leave() }

    Column {
        id: content
        width: parent.width
        opacity: osd.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        // background rectangle with the 1px border goes behind this column

        OsdRow {
            visible: osd.both || osd.last === "v"
            label: "Volume"
            value: Audio.volume * 100
            muted: Audio.muted
            onSet: pct => Audio.setVolume(pct)
            onIconClicked: Audio.toggleMute()
        }
        OsdRow {
            visible: osd.both || osd.last === "b"
            label: "Brightness"
            value: Brightness.percent
            onSet: pct => Brightness.set(pct)
        }
    }
}
```

Each `OsdRow` draws the icon, label, bar and number. The bar is a row of small rectangles:

```qml
// osd/OsdRow.qml (the bar)
Row {
    spacing: 2
    Repeater {
        model: 30
        Rectangle {
            width: 6; height: 10
            color: (index + 0.5) / 30 <= value / 100 ? "#ffffff" : "#24ffffff"
            opacity: muted ? 0.25 : 1
        }
    }
}
MouseArea {
    anchors.fill: parent
    onPressed: m => { osd.dragging = true; setFromX(m.x) }
    onPositionChanged: m => { if (pressed) setFromX(m.x) }
    onReleased: { osd.dragging = false; osd.leave() }
}
WheelHandler { onWheel: e => root.set(value + (e.angleDelta.y > 0 ? 5 : -5)) }
// setFromX(x): root.set(Math.round(x / width * 100))
```

The mockup draws a continuous fill clipped into segments, so a partly filled segment is possible. The version above fills whole segments, which looks almost the same.

Remember: brightness never goes below 1 (the `Brightness.set` function clamps it), and a volume set above 0 clears mute (done in `Audio.setVolume`).

### 14.6 The hot zone

```qml
// osd/HotZone.qml
PanelWindow {
    anchors.bottom: true
    implicitWidth: 280
    implicitHeight: 8
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "qs-osd-zone"
    WlrLayershell.layer: WlrLayer.Top            // below the launcher (Overlay)

    HoverHandler { onHoveredChanged: hovered ? osd.enter() : osd.leave() }
    WheelHandler { onWheel: e => Audio.setVolume(Audio.volume * 100 + (e.angleDelta.y > 0 ? 5 : -5)) }
}
```

If hovering does not register on a fully transparent window in your setup, give it an almost invisible color such as `"#01000000"`. Use the `Top` layer for the zone so it does not sit above fullscreen apps and eat their bottom edge, while the OSD itself stays on `Overlay` so it can be seen above fullscreen windows.

### 14.7 Key binds in Hyprland

```ini
# hyprland.conf
bindel = , XF86AudioRaiseVolume, exec, wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+
bindel = , XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
bindl  = , XF86AudioMute,        exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
bindel = , XF86MonBrightnessUp,   exec, brightnessctl set 5%+
bindel = , XF86MonBrightnessDown, exec, brightnessctl set 5%-
```

`e` makes a bind repeat while the key is held, and `l` makes it work even when the screen is locked. Mute uses `bindl` without `e` so holding it does not flip mute back and forth. Because Quickshell observes the result, there is nothing else to wire up: the OSD appears when the values change.

### 14.8 Layer rules and multiple monitors

- Add a layer rule for the namespace `qs-osd` for blur, in the same way as the launcher (section 7). The exact syntax depends on your Hyprland version, so use the wiki. Do not put a blur rule on `qs-osd-zone`, it is invisible.
- If you see a double animation, disable the compositor's layer animation for `qs-osd` and keep your own fade and slide.
- For several monitors, wrap the panel and hot zone in a `Variants` over `Quickshell.screens`, or show them only on the focused monitor. The audio value is global. Brightness belongs to one display, so decide which one the row controls (the laptop panel through `brightnessctl`, external monitors through `ddcutil`).

## 15. Mockup versus real system (OSD)

| Area | Mockup | Real implementation |
| --- | --- | --- |
| Keys | Browser key events with a Shift fallback | Hyprland `bindel` / `bindl` binds running `wpctl` and `brightnessctl` |
| Source of values | Two numbers in JavaScript | PipeWire (volume, mute) and the backlight (brightness) |
| When the OSD appears | When the mockup's own handler runs | Whenever the real value changes, from any source |
| Startup | Fixed start values | A short ready delay hides the values read at startup |
| Hover zone | An invisible `div` | A small invisible layer-shell window |
| Sliders | Mouse events on the bar | `MouseArea` and `WheelHandler` |
| Brightness on desktops | Always present | Hide the row when no backlight or DDC device exists |
| Monitors | One screen | Per monitor or focused monitor |

## 16. Testing (OSD)

```
# audio state and control
wpctl status
wpctl get-volume @DEFAULT_AUDIO_SINK@
wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+
wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle

# brightness
ls /sys/class/backlight
brightnessctl -m
brightnessctl set 5%+

# which key names does the keyboard send?
wev

# external monitors
ddcutil detect
```

Each `wpctl` or `brightnessctl` command that changes a value should make the OSD appear, with no key involved. That proves the OSD observes the real values.

### Acceptance checklist

- [ ] The volume up and down keys change the volume by 5% and show the compact OSD with the Volume row only.
- [ ] Holding a volume key keeps the OSD visible and repeats the change.
- [ ] The mute key toggles mute once per press, even when held. The bar dims and shows `MUTE`.
- [ ] The brightness keys change brightness by 5% and never go below 1%.
- [ ] The compact OSD hides 1.6 seconds after the last change.
- [ ] Hovering the bottom-center edge opens both rows, and the panel closes about 0.45 seconds after leaving.
- [ ] Scrolling over a row changes it by 5%, and dragging or clicking a bar sets it exactly.
- [ ] Clicking the speaker toggles mute.
- [ ] Running `wpctl set-volume` or `brightnessctl set` in a terminal also shows the OSD.
- [ ] Nothing appears in the top bar, and nothing appears in notification history.
- [ ] The OSD does not appear when Quickshell starts or reloads.
- [ ] The volume keys still work while the launcher search field is focused.
- [ ] Only one OSD appears (no `swayosd` or similar running).

## 17. Troubleshooting (OSD)

| Symptom | Likely cause and fix |
| --- | --- |
| Keys do nothing | The keyboard sends F-keys (Fn lock), or another bind or program grabs them. Check with `wev` and search your config for `XF86` |
| Keys work but the OSD never appears | Quickshell is not watching the values. Check that the audio node is tracked (`PwObjectTracker`) and that the file watch path matches your backlight device |
| Two panels appear | Another OSD program is running (`swayosd`, `avizo`, `wob`). Stop and remove it |
| OSD pops up on every Quickshell reload | The startup values are treated as changes. Keep the short `ready` delay |
| Brightness does not change | Permission problem. Run `brightnessctl set 5%+` in a terminal and add your user to the `video` group if it fails |
| Brightness row is useless on a desktop | There is no backlight device. Use `ddcutil` for monitors, or hide the row |
| Hover does nothing | The hot zone window is not receiving input. Give it an almost invisible background color, and make sure it is not under another layer |
| Hover works but the panel closes as you move up into it | The panel is not adjacent to the zone. Keep the panel's bottom margin equal to the zone height |
| The panel stays open after dragging | The `dragging` flag was not cleared on release. Reset it on release and also when the mouse area loses the grab |
| No blur behind the panel | The layer rule namespace does not match `qs-osd`, or blur is disabled in `decoration` |
| Brightness values jump around | The backlight is non-linear. Use the perceptual curve option in `brightnessctl`, or map the slider to the curve yourself |
