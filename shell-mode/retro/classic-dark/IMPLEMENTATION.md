# Retro Classic Dark implementation

The Quickshell UI composed by `shell.qml` uses the retro palette and square geometry from `Apriell Shell Retro Classic Dark.html`. `features/Screen.qml` creates one bar and each overlay for every screen. The shared palette, type, sizes, and timings are in `core/Theme.qml`; `components/` contains the common icon, pill, and popup presentation. `core/PanelController.qml` coordinates the open panel and its 200 ms pointer-leave timer.

The bar reads live Hyprland workspaces and window titles, Bluetooth, NetworkManager, UPower, and the clock. Its six panels retain real window actions, connectivity and battery data, calendar sync, manual events, and power confirmations. The launcher reads installed desktop entries. Notifications use the Quickshell notification server. The OSD uses live audio and brightness state. Wallpaper selection discovers files in `~/Pictures/Wallpapers`, previews them, and saves the chosen path under `~/.local/state/apriell/wallpaper`. Screenshot capture uses the existing helper and single- or multi-screen selection path. The mock's device names, PIDs, events, applications, and generated wallpapers are not shipped as live data.

## Typography and remaining differences

| Area | Implemented result |
| --- | --- |
| Font | The [Google Fonts Pixelify Sans](https://github.com/google/fonts/tree/main/ofl/pixelifysans) variable TTF and its OFL license are bundled under `assets/fonts/` and loaded by `core/Theme.qml`. JetBrains Mono remains the fallback if the TTF cannot load. |
| Live text and lists | Clock, title, workspace, device, battery, network, calendar, notification, application, and wallpaper content reflects the user's system, so widths and rows differ from the samples. |
| Floating panels | The QML panels use solid charcoal and hard offset shadows under the migration visual contract. Browser blur and the HTML's partial transparency are not used. |
| Launcher recent group | Omitted until a real recent application usage source exists. |
| Screenshot selector | Styled with the same retro colors and controls; the HTML has no selector reference. |

## Verification on 2026-12-16

Quickshell 0.3.2 loaded an isolated full-shell preview on one 1920×1080, scale 1 display without QML errors. Its bar, calendar, power panel, and launcher were captured in the local, uncommitted `r8/` evidence folder and compared with the HTML and earlier phase captures. The bar occupied one 30 px top-edge layer in the preview, using an isolated override of its reserved zone because the active shell also reserved the top 30 px. Panel state changed from calendar to power to launcher with only one current panel. The preview reported real audio and brightness values and 14 local wallpaper files.

After R8, the active monochrome shell was stopped at the user's request and the updated config was launched with the existing Hyprland startup command, `qs --no-duplicate -c apriell -d`. The live instance loaded without QML errors and showed one 30 px retro bar on eDP-1. The launcher opened and closed through its existing IPC endpoint. No Hyprland autostart setting was changed.

The preview could not register the notification D-Bus service while the active shell owned it. Its notification drawer and wallpaper picker opened through IPC but closed before stable integrated captures; their visual and interaction states were verified in the separate R4 and R7 previews. Multi-monitor placement and the screenshot selector on a real second display remain unverified because only eDP-1 was available. The phase log in `REFRACTOR_PLAN.md` records the focused tests and evidence for each surface.
