# Hyprland Topbar — Notification System Documentation

Nov 29, 2026 · @Hiraga

## Overview

The notification system is a monochrome edge rail: toasts stack flush against the right edge under the topbar, and a bell pill in the bar opens a full-height history drawer. `Hyprland Topbar Notifications.html` is a mockup of it. It fires fake notifications to show the behavior, and it needs a real daemon behind it to work on the desktop.

**Design decisions**

- **Edge rail** was chosen from five prototypes (dropdown, edge rail, banner strip, center HUD, terminal log). The other four were removed.
- **Monochrome only:** greys and white. Critical notifications are inverted (white background, black text) instead of using a color.
- **Events only:** there are no volume or brightness popups. Those values are not notifications.
- **Same language as the topbar:** square corners, 1px `rgba(255,255,255,.16)` borders, `#111` panels, JetBrains Mono.

**What the mockup covers**

| Part | In the mockup | Needs a real implementation |
| --- | --- | --- |
| Toast rail, stacking, timeouts, hover pause | Yes | Notification daemon |
| Urgency levels (low, normal, critical) | Yes | Read from the `urgency` hint |
| Action buttons | Visual only (shows a "Demo only" toast) | `ActionInvoked` signal and real commands |
| Download progress bar | Simulated | `value` hint or replacing a notification by id |
| Bell, unread count, history drawer | Yes | History kept by the daemon |
| Do-not-disturb | Yes | Daemon DND state |
| Triggers panel (Message, Mail, Download, Reminder, Updates, Battery critical) | Yes, test buttons only | Real apps sending to D-Bus |

## Behavior

A notification appears at the top of the right-edge rail, counts down, then leaves the screen but stays in history until the user clears it.

### Lifecycle

1. **Created.** An app sends a notification. It is added to the history list immediately, even if it never shows on screen.
2. **Do-not-disturb check.** With DND on, low and normal notifications skip the rail and go to history only. Critical ones still show.
3. **Shown.** The toast slides in from the right edge (0.22 s) and is placed on top of the rail. At most 4 toasts are visible: a fifth removes the oldest non-critical one from the screen (it stays in history).
4. **Counting down.** A 2 px white line at the bottom of the toast shrinks over its timeout. Hovering the toast pauses the countdown.
5. **Closed.** The toast fades and slides out (0.18 s) when its timeout ends, when the user dismisses it, or when an action is run.
6. **In history.** The entry stays in the bell drawer, with its time, until the user removes it or clears all.

### Urgency levels

| Level | Look | Timeout |
| --- | --- | --- |
| Low | Dim grey title, faint left bar | 5 to 5.5 s |
| Normal | White title, brighter left bar | 5 to 9 s depending on type |
| Critical | Inverted: white background, black text, black left bar, pulsing square before the app name | None. Stays until dismissed |

### Timeouts in the mockup

| Notification | Level | Timeout |
| --- | --- | --- |
| Message (Discord) | Normal | 6.5 s |
| Mail / PR (GitHub) | Low | 5 s |
| Reminder (Calendar) | Normal | 9 s |
| Updates (pacman) | Low | 5.5 s |
| Download complete | Normal | 6 s |
| Action feedback ("Demo only") | Low | 2.2 s |
| Download in progress | Normal | None, until it finishes |
| Battery critical | Critical | None |

### Progress notifications

A download shows a progress bar, the percentage and the speed. In the mockup it advances 3 to 9 percent every 450 ms at 7 to 14 MB/s. At 100 percent the progress toast closes and a separate "Download complete" toast appears with an **Open folder** action. The in-progress toast is not stored in history. Only the completed one is.

### Interactions

| Input | Result |
| --- | --- |
| Left-click a toast | Dismiss it |
| Right-click a toast | Dismiss all visible toasts |
| Middle-click a toast | Run its first action, or dismiss it if it has none |
| Click an action button | Dismiss the toast and run that action |
| Click **×** | Dismiss that toast |
| Hover | Pause the timeout |

**Snooze** on a reminder dismisses it and shows it again after 6 s.

### Bell and history drawer

- The bell pill sits left of Bluetooth. It shows the number of unread notifications and turns solid white when there are any. With DND on it shows `DND` in grey.
- Clicking it opens a 360 px drawer from the right edge, from below the bar to the bottom of the screen. Opening it marks everything as read.
- While the drawer is open the toast rail moves left by 360 px so toasts never sit behind it.
- Each entry shows the monogram, app name, time (HH:MM), title and body. A critical entry is inverted. **×** removes one entry, **Clear** removes all, and the switch toggles DND.
- History keeps the latest 30 entries.
- The drawer closes on Esc, on a click outside it, or when another popup opens (calendar, window menu, Wi-Fi, Bluetooth, battery or power). Opening the bell closes those popups in the same way.

### State

Nothing is saved. Reloading the page clears history, unread counts and DND. The first demo toast appears 700 ms after load.

## Notification types and data model

The mockup has six trigger buttons. Each one creates a notification from a fixed template, and a seventh template ("action feedback") appears when an action button is pressed.

### Types

| Trigger | App | Monogram | Title and body | Level | Actions |
| --- | --- | --- | --- | --- | --- |
| Message | Discord | DC | "rina" · a chat message | Normal | Reply, Mute |
| Mail / PR | GitHub | GH | "PR #482 merged" · repo and branch | Low | Open |
| Download | Downloads | DL | File name · mirror host, with progress bar | Normal | None while running |
| Download complete | Downloads | DL | "Download complete" · file name and size | Normal | Open folder |
| Reminder | Calendar | CL | "Design review in 10 min" · time and attendees | Normal | Join, Snooze |
| Updates | pacman | PK | "42 updates available" · package names | Low | Update |
| Battery critical | Power | !! | "Battery critical — 9%" · plug in warning | Critical | Dismiss, Power saver |
| Action feedback | Action | OK | Action name · "Demo only — no command was run" | Low | None |

The monogram is a two-letter tag in a square box. It stands in for an app icon so the rail stays monochrome.

### Data model

Every notification is one object. The same object sits in the visible rail and in history, so changing it updates both.

| Field | Meaning | Real-world source |
| --- | --- | --- |
| `id` | Unique number | The id returned by `Notify` |
| `app` | App name shown in the header | `app_name` |
| `ic` | Two-letter monogram | Derived from `app_name` or `desktop-entry` |
| `t` | Title | `summary` |
| `b` | Body text, clamped to 2 lines | `body` |
| `u` | Urgency: 0 low, 1 normal, 2 critical | `urgency` hint |
| `acts` | Action button labels | `actions` array |
| `to` | Timeout in ms, 0 means sticky | `expire_timeout` |
| `left` | Time remaining, counted down every 100 ms | Daemon internal |
| `time` | Creation time, shown in history | Daemon internal |
| `read` | Whether the bell drawer has shown it | Daemon internal |
| `prog`, `rate` | Progress percent and speed text | `value` hint |
| `nohist` | Keep out of history (in-progress download) | Daemon rule |
| `fb` | Feedback toast, skips history and DND | Not a real notification |
| `hov` | Pointer is over the toast | UI state |

## Visual specification

Everything is square-cornered, grey and white, in JetBrains Mono, so the rail looks like an extension of the topbar. Use these values when you style a real daemon.

### Colors

| Token | Value | Used for |
| --- | --- | --- |
| `--mantle` | `#0a0a0a` | Text on white (inverted critical, active states) |
| `--text` | `#e8e8e8` | Titles, action labels |
| `--sub` | `#8f8f8f` | App name, time, body text |
| `--overlay` | `#4a4a4a` | Disabled and faint text |
| `--hi` | `#ffffff` | Timeout line, progress fill, critical background, hover highlight |
| Toast background | `rgba(10,10,10,.94)` + 12 px blur | Rail toasts |
| Drawer background | `rgba(10,10,10,.97)` + 12 px blur | History drawer |
| Border | `rgba(255,255,255,.16)` | Drawer edge and separators |

No other colors are used by notifications. Critical is shown by inversion, not by red.

### Typography

| Element | Size and weight |
| --- | --- |
| Base font | JetBrains Mono (Nerd Font fallback), 12.5 px, weight 500 |
| App name | 10.5 px, uppercase, 0.08 em letter spacing, `--sub` |
| Time | 10.5 px, weight 400, `--sub` |
| Title | 12.5 px, bold, one line with ellipsis. Low urgency uses weight 600 in `--sub` |
| Body | 11.5 px, line height 1.45, max 2 lines, `--sub` |
| Monogram | 9.5 px, bold, in a 20 px square with a 1 px border at 30% white |

### Layout

| Part | Specification |
| --- | --- |
| Rail position | Right edge, from the bottom of the 30 px topbar to the bottom of the screen |
| Rail width | 360 px, no margin to the edge |
| Toast spacing | 1 px gap, no rounded corners, no shadow |
| Left accent bar | 3 px. Low: 30% white. Normal: 75% white. Critical: black on a white toast |
| Toast structure | Header (monogram, app name, time, ×), title, body or progress, action row, timeout line |
| Progress bar | 4 px high, track 12% white, fill white |
| Timeout line | 2 px, white, along the bottom edge |
| Action buttons | Equal-width, 7 px by 8 px padding, 8% white background, 20% on hover. Inverted on a critical toast |
| History drawer | 360 px wide, same top and bottom as the rail, 1 px left border |
| Stacking order | Rail above drawer above the other bar popups |

### Motion

| Event | Animation |
| --- | --- |
| Toast enters | Slides in from the right, 0.22 s, `cubic-bezier(.2,.8,.2,1)` |
| Toast leaves | Fades and slides right, 0.18 s |
| Drawer opens | Fades and slides in from the right, 0.16 s |
| Rail moves for the drawer | Shifts left by 360 px, 0.22 s |
| Critical marker | A small square before the app name pulses (opacity 100 to 25 percent, 1.2 s loop) |
| Timeout line | Shrinks linearly from full width to zero |

## System requirements

For this to work on a real desktop you need one notification daemon running on the session D-Bus, a Wayland compositor that supports layer-shell (Hyprland does), and the right font and blur settings. The HTML mockup needs none of this, because it only simulates the behavior.

### Checklist

| # | Requirement | Why it is needed | How to check |
| --- | --- | --- | --- |
| 1 | Wayland session on Hyprland | The rail and drawer are layer-shell surfaces, drawn above normal windows | `echo $XDG_SESSION_TYPE` shows `wayland`. `hyprctl version` shows the version |
| 2 | A working D-Bus session bus | Apps send notifications over D-Bus | `echo $DBUS_SESSION_BUS_ADDRESS` is not empty |
| 3 | Session environment shared with D-Bus and systemd user services | Daemons started by D-Bus activation need `WAYLAND_DISPLAY` to open a window | Hyprland config runs `dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP`, or you start Hyprland through `uwsm` |
| 4 | Exactly one notification daemon owning `org.freedesktop.Notifications` | Two daemons cannot own the name. The second one fails or gets nothing | `busctl --user status org.freedesktop.Notifications` shows the owner process |
| 5 | The daemon supports body text, actions and a history list | Message body, action buttons and the bell drawer need these | `gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.GetCapabilities` |
| 6 | JetBrains Mono, ideally the Nerd Font build | Matches the topbar and gives the bell and arrow glyphs | `fc-list \| grep -i jetbrains` |
| 7 | Blur enabled in Hyprland | The 12 px background blur behind toasts and the drawer | `hyprctl getoption decoration:blur:enabled` |
| 8 | A layer rule for the daemon's windows | Turns blur on for the notification layer. See the warning below | `hyprctl layers` shows the layer namespaces |
| 9 | `libnotify` (`notify-send`) | Sending test notifications | `notify-send --version` |
| 10 | A way for the topbar to read count and toggle the drawer and DND | The bell pill shows unread count and opens the drawer | With SwayNC: `swaync-client -t` toggles the panel and `-d` toggles DND. Its `-swb` option prints Waybar-style JSON (see [man page](https://man.archlinux.org/man/swaync.5.en) and the [project page](https://github.com/ErikReider/SwayNotificationCenter)) |

### Packages on CachyOS (Arch base)

```bash
sudo pacman -S swaync libnotify ttf-jetbrains-mono-nerd
```

These are the packages for the SwayNC route. A Mako or custom-shell route needs a different daemon package.

### Daemon features the design depends on

| Feature in the mockup | What the daemon must provide |
| --- | --- |
| Title, body, app name | Standard `Notify` fields |
| Low, normal and critical looks | The `urgency` hint, with CSS or config that can style each level |
| Different timeouts per level | Per-urgency timeouts. SwayNC has `timeout`, `timeout-low` and `timeout-critical`, where `0` means no timeout |
| Critical stays until dismissed | A timeout of 0 for critical |
| Action buttons | `actions` capability and the `ActionInvoked` signal |
| Progress bar | The `value` hint, or replacing a notification by its id |
| Bell, unread count, history, Clear | A history store and a control center. SwayNC has one. Mako and Dunst have less |
| Do-not-disturb | A DND state that still lets critical through |
| Drawer pushes the rail aside | A separate notification window and control-center window that can both be pinned to the right edge |

### Warning: layer rule syntax changes between Hyprland versions

The layer rule syntax in Hyprland has changed over time. The current wiki page [Layer rules](https://wiki.hypr.land/configuring/core/rules/layer-rules/) describes rules matched on a `namespace` regex with effects such as `blur`, `ignore_alpha`, `animation`, `no_anim` and `dim_around`, written as a `hl.layer_rule()` call. Older versions used a one-line `layerrule = blur, <namespace>` form. The snippet given earlier in this project used the old form. Read the wiki page for the version that `hyprctl version` reports, and get the real namespace names from `hyprctl layers` after the daemon starts.

## Mapping to the freedesktop spec and a real daemon

Every behavior in the mockup maps onto the freedesktop Desktop Notifications spec, so any compliant daemon can receive the same notifications. Apps never talk to the rail directly. They call the D-Bus service, and the daemon draws the rail and the drawer.

&#91;embedded content: notification flow · apps, D-Bus, daemon, Hyprland, bar\]

Apps call `Notify` on D-Bus. The daemon draws the rail and the drawer through Hyprland, and sends action and close signals back to the app. The bell pill talks to the daemon through its client command.

### D-Bus interface

The interface is `org.freedesktop.Notifications` at `/org/freedesktop/Notifications`.

| Member | Role |
| --- | --- |
| `Notify(app_name, replaces_id, app_icon, summary, body, actions, hints, expire_timeout)` | Creates a notification and returns its id. Passing an existing id in `replaces_id` updates that notification in place, which is how a progress bar is refreshed |
| `CloseNotification(id)` | Closes a notification from the app side |
| `GetCapabilities()` | Lists what the daemon supports, such as `body`, `actions` and `persistence` |
| `GetServerInformation()` | Name, vendor and version of the daemon |
| `NotificationClosed(id, reason)` signal | Reason `1` expired, `2` dismissed by the user, `3` closed by `CloseNotification`, `4` undefined |
| `ActionInvoked(id, action_key)` signal | The user pressed an action button |

Useful hints in the `hints` dictionary:

| Hint | Type | Use |
| --- | --- | --- |
| `urgency` | byte | 0 low, 1 normal, 2 critical. Drives the three looks |
| `value` | int | Progress from 0 to 100. Supported by most daemons, but it is not in the base spec |
| `category` | string | Type of event, such as `email.arrived` or `transfer.complete` |
| `desktop-entry` | string | Desktop file name of the sending app, used to pick an icon or monogram |
| `transient` | bool | Skip the history list |

### Mockup behavior to spec

| In the mockup | In a real daemon |
| --- | --- |
| Message, Mail, Reminder, Updates | One `Notify` call each, with `urgency` 1 or 0 |
| Battery critical | `Notify` with `urgency` 2. The daemon must not time it out |
| Left-click dismiss | `NotificationClosed` with reason 2 |
| Timeout ends | `NotificationClosed` with reason 1 |
| Action button | `ActionInvoked`, then the sending app runs the command |
| Download progress | Repeated `Notify` with the same `replaces_id` and a changing `value` hint |
| Do-not-disturb | Daemon feature. The spec has no DND |
| History and unread count | Daemon feature. The spec has no history |
| Snooze | Handled by the app. It sends a new `Notify` later |
| Bar bell | The bar asks the daemon for count and state (for SwayNC, through `swaync-client`) |

### Choosing a daemon

| Option | History drawer and DND | Styling | Fit with this design | Main gaps |
| --- | --- | --- | --- | --- |
| SwayNC | Yes. Control center, history, DND widget | GTK CSS plus a JSON config | Closest. Edge position, 360 px width, urgency looks and the drawer are all possible | Timeout line and pulsing critical marker are not stock features, so expect to drop or approximate them |
| Mako | DND through modes. History through `makoctl`. No drawer | Config file | Good for toasts only | No bell drawer |
| Dunst | DND and history through `dunstctl`. No drawer | `dunstrc` | Good for toasts only | No bell drawer |
| Custom shell (Quickshell, AGS) | Whatever you build | Full control | Exact match, including timeout line and monogram tiles | Most work. You implement the D-Bus server in the shell |

Recommendation: start with SwayNC for the toasts, drawer and DND. Move to a custom shell only if the timeout line and monogram tiles matter.

### SwayNC starting config

These keys come from the [swaync(5) man page](https://man.archlinux.org/man/swaync.5.en). Save them as `~/.config/swaync/config.json`.

```json
{
  "positionX": "right",
  "positionY": "top",
  "layer": "overlay",
  "control-center-layer": "top",
  "layer-shell": true,
  "control-center-width": 360,
  "notification-window-width": 360,
  "fit-to-screen": true,
  "hide-on-clear": false,
  "timeout": 6,
  "timeout-low": 5,
  "timeout-critical": 0,
  "widgets": ["title", "dnd", "notifications"]
}
```

The man page also documents margin options for pushing the windows below the 30 px bar. Check `man swaync` for their exact names. Class names for the CSS differ by version, so open the inspector with `GTK_DEBUG=interactive swaync` and read the real classes before styling. Use the values from the Visual specification section for every color, size and spacing.

## Setup on CachyOS and Hyprland

These steps install SwayNC and wire it to Hyprland and the bar. Run them in order, and stop at the first check that fails.

1. **Find out what already owns notifications.** Run `busctl --user status org.freedesktop.Notifications`. If it names `dunst`, `mako` or another daemon, stop it first, because only one daemon can own the name. For example, `systemctl --user disable --now dunst` if it runs as a user service, or `pkill dunst`. Remove its `exec-once` line from `hyprland.conf` as well.
2. **Install the packages.** `sudo pacman -S swaync libnotify ttf-jetbrains-mono-nerd`.
3. **Share the session environment** so the daemon can open windows. Put this near the top of `hyprland.conf`, unless you start Hyprland through `uwsm`, which does it for you:

```bash
exec-once = dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
```

4. **Start the daemon with Hyprland.** Add `exec-once = swaync` to `hyprland.conf`.
5. **Add the config and style.** Put `config.json` (from the previous section) and a `style.css` built from the Visual specification in `~/.config/swaync/`. Reload with `swaync-client -R` for the config and `swaync-client -rs` for the CSS. No restart is needed.
6. **Add the blur layer rule.** Run `hyprctl layers` while a notification or the drawer is open, copy the namespaces it lists, and add a rule for each using the syntax of your Hyprland version (see the warning in System requirements).
7. **Bind keys.** Toggle the drawer with `swaync-client -t -sw` and toggle DND with `swaync-client -d -sw`:

```bash
bind = SUPER, N, exec, swaync-client -t -sw
bind = SUPER SHIFT, N, exec, swaync-client -d -sw
```

8. **Connect the bell pill.** If the bar is Waybar, use a custom module. `-swb` prints JSON with the count and state:

```json
"custom/notification": {
  "exec": "swaync-client -swb",
  "return-type": "json",
  "format": "{}",
  "tooltip": false,
  "on-click": "swaync-client -t -sw",
  "on-click-right": "swaync-client -d -sw"
}
```

If the bar is built in Quickshell or AGS, read the count and DND state from the shell's own notification server instead. 9. **Run the test list** in the next section.

The key bindings, `exec-once` lines and module above follow the SwayNC examples on its [project page](https://github.com/ErikReider/SwayNotificationCenter). Hyprland config syntax can differ by version, so check the [Hyprland wiki](https://wiki.hypr.land/) for yours.

## Testing checklist

Each test recreates one trigger from the mockup with `notify-send`. Actions, replacing a notification and printing its id need libnotify 0.8 or newer, so check `notify-send --help` first.

| # | Mockup trigger | Command | Expected result |
| --- | --- | --- | --- |
| 1 | Message | `notify-send -a Discord "rina" "are we still on for the design review at 1?"` | Normal toast on the right edge, closes after about 6 s |
| 2 | Mail / PR | `notify-send -a GitHub -u low "PR #482 merged" "hyprwm/Hyprland · main"` | Low look (dim title), closes after about 5 s |
| 3 | Updates | `notify-send -a pacman -u low "42 updates available" "linux-cachyos, hyprland, mesa"` | Low look |
| 4 | Reminder with actions | `notify-send -a Calendar -A "join=Join" -A "snooze=Snooze" -w "Design review in 10 min" "13:00 · Meet"` | Two buttons. Pressing one prints its key (`join` or `snooze`) in the terminal and closes the toast |
| 5 | Battery critical | `notify-send -a Power -u critical "Battery critical — 9%" "Plug in the charger now."` | Inverted toast that does not time out. It closes only when dismissed |
| 6 | Capabilities | `gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.GetCapabilities` | List includes `body` and `actions` |

### Progress bar test

This sends one notification, then updates it in place five times:

```bash
id=$(notify-send -a Downloads -p -h int:value:0 "archlinux.iso" "Downloading")
for i in 20 40 60 80 100; do
  sleep 1
  notify-send -a Downloads -r "$id" -h int:value:$i "archlinux.iso" "Downloading"
done
notify-send -a Downloads "Download complete" "archlinux.iso"
```

Expected: one toast whose bar grows to 100 percent without a new toast each time, then a separate "Download complete" toast. If you see six toasts, the daemon ignores `replaces_id`. If you see no bar, it ignores the `value` hint.

### Behavior checks (manual)

- [ ] **Stacking:** send five notifications quickly. Newest should be on top.
- [ ] **Hover:** move the pointer over a toast before its timeout. Check whether the daemon pauses it.
- [ ] **Click:** left-click dismisses one toast.
- [ ] **DND:** run `swaync-client -d -sw`, then send a normal notification. It should reach the drawer without a toast. Then send a critical one and note whether it still shows, since DND handling of critical varies by daemon.
- [ ] **Drawer:** run `swaync-client -t -sw`. It should open on the right, below the bar, with the history list. Check whether toasts move aside or hide while it is open.
- [ ] **Bell:** the pill shows the count and updates when you clear notifications.
- [ ] **Font and blur:** text is JetBrains Mono, and the background behind toasts is blurred.
- [ ] **One daemon:** `busctl --user status org.freedesktop.Notifications` names SwayNC only.

## Mockup versus real implementation, and troubleshooting

Several mockup details are not standard daemon features, so expect to drop or rebuild them. The first table lists them, and the second lists common failures.

### Known differences

| Mockup behavior | In a real setup |
| --- | --- |
| Maximum 4 visible toasts, oldest non-critical removed | Daemon-specific. Check whether your daemon has a limit option |
| Shrinking timeout line | Not a stock SwayNC feature as far as the documentation shows. Needs a custom shell, or leave it out |
| Pulsing critical marker | Same. CSS animation support depends on the daemon |
| Monogram tiles (DC, GH) | Daemons show app icons. Hide icons in CSS, or build tiles in a custom shell |
| Right-click dismisses all, middle-click runs the first action | Daemon-specific. Check its mouse options |
| Snooze re-fires after 6 s | Not in the spec. The sending app must implement snooze |
| Rail moves left when the drawer opens | Depends on the daemon's window layout. Test it |
| History limited to 30, cleared on reload | Depends on the daemon. Some keep history only in memory |
| Action buttons show a demo toast | Real actions only emit `ActionInvoked`. The sending app runs the command |
| Timeouts per notification type | Real timeouts come from the daemon config per urgency, or from the sender's `expire_timeout` |

### Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `notify-send` runs but nothing appears | No daemon owns the notification name | `busctl --user status org.freedesktop.Notifications`. Start the daemon |
| The daemon exits and says the name is taken | Another daemon is running | Stop `dunst`, `mako` or the other one, and remove its autostart |
| Daemon starts from a terminal but not at login | `WAYLAND_DISPLAY` is missing from the D-Bus or systemd environment | Add the `dbus-update-activation-environment` line (setup step 3) |
| No blur behind toasts | Blur is off, or the layer rule does not match | Check `decoration:blur:enabled`. Re-read the namespaces from `hyprctl layers` |
| Layer rule is rejected after a Hyprland update | Rule syntax changed | Read the [Layer rules](https://wiki.hypr.land/configuring/core/rules/layer-rules/) page for your version |
| Wrong font | JetBrains Mono not installed, or the family name does not match | `fc-list \| grep -i jetbrains` and use the listed family name in CSS |
| Critical toast disappears | Critical timeout is not 0 | Set `timeout-critical` to `0` (SwayNC) |
| Progress bar missing, or one toast per update | Daemon ignores the `value` hint or `replaces_id` | Check the daemon's supported hints. Send updates with `-r` and `-h int:value:N` |
| Action buttons do nothing | Only the sending app can run an action. `notify-send -w` only prints the key | Handle `ActionInvoked` in the app, or wrap it in a script |
| Bell count wrong or stale | The bar module is not subscribed, or it was started before the daemon | Restart the bar after the daemon is running |
| CSS has no effect | Wrong class names for your SwayNC version | Run `GTK_DEBUG=interactive swaync` and read the real classes |

### Sources

- [Hyprland wiki: Layer rules](https://wiki.hypr.land/configuring/core/rules/layer-rules/)
- [swaync(5) man page](https://man.archlinux.org/man/swaync.5.en)
- [SwayNotificationCenter project page](https://github.com/ErikReider/SwayNotificationCenter)
- The D-Bus member list and hint names in this document come from the freedesktop Desktop Notifications spec. They were written from memory and not re-read from a source page. Check them against the spec if you build a daemon yourself.
