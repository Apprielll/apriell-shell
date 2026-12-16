# Apriell shell layout

`shell.qml` creates one `WallpaperBackground` and one `features/Screen.qml` scope per Quickshell screen. Each screen composes the topbar, notification overlay, app drawer, OSD, screenshot selector, and wallpaper picker. `qmldir` exposes the public QML types and singletons using paths relative to this project.

| Path | Responsibility |
| --- | --- |
| `components/` | Shared `Icon`, `Pill`, and `HoverPopup` visuals and interaction behavior. |
| `core/Theme.qml` | Retro Classic Dark palette, typography, geometry, and timing tokens. |
| `core/PanelController.qml` | One open panel across features and a 200 ms pointer-leave close timer. |
| `core/Audio.qml`, `core/Brightness.qml` | Live audio and brightness state for the OSD. |
| `core/CalendarData.qml`, `core/Notifications.qml` | Calendar integration and manual event storage; notification server, toasts, history, and DND. |
| `core/Launcher.qml`, `core/Wallpaper.qml`, `core/Screenshot.qml` | Launcher, wallpaper, and screenshot state and IPC handlers. |
| `features/topbar/` | Bar and its window, calendar, Bluetooth, network, battery, and power panels. |
| `features/notifications/` | Notification rail and history drawer. |
| `features/launcher/` | App drawer and search. |
| `features/osd/` | Volume and brightness overlay. |
| `features/WallpaperBackground.qml`, `features/WallpaperPicker.qml`, `features/ScreenshotSelector.qml` | Wallpaper display and selection, and multi-screen screenshot selection. |
| `helpers/` | Process scripts and data adapters, separate from QML presentation. |

Shared popup surfaces use `PanelController` for coordination. The topbar panels use `HoverPopup` for their common frame, shadow, and pointer timing. Feature state stays with the feature unless another feature also needs it.

The visual target for this shell is `shell-mode/retro/classic-dark/Apriell Shell Retro Classic Dark.html`. Its sample devices, events, and wallpapers are demonstration content; the QML surfaces use live system data and user files. The migration record is in `shell-mode/retro/classic-dark/REFRACTOR_PLAN.md`. Screenshot evidence is kept locally outside Git.
