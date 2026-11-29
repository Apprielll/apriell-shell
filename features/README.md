# Feature layout

Each desktop feature owns its UI and feature specific state in a named folder.

Examples include `features/topbar/`, `features/notifications/`, `features/launcher/`, and `features/settings/`. Add a feature folder when that feature is implemented, rather than creating empty placeholders.
The planned notification feature is described in `Hyprland Topbar — Notification System Documentation.md` and shown in `Hyprland Topbar Notifications.html`. Treat those files as its design references when implementation begins.

## Current file roles

| File | Role | Reusable across features |
| --- | --- | --- |
| `shell.qml` | App entry point and feature composition | No |
| `qmldir` | Public type and singleton registry | No |
| `components/Icon.qml` | Shared visual QML component | Yes |
| `components/Pill.qml` | Shared interactive pill component | Yes |
| `components/HoverPopup.qml` | Shared popup window component | Yes |
| `core/Theme.qml` | Shared theme singleton, not a visual component | Yes |
| `core/PanelController.qml` | Shared popup state and close timer singleton | Yes |
| `core/CalendarData.qml` | Calendar data and persistence singleton | Calendar features |
| `features/topbar/Bar.qml` | Topbar feature root component | No |
| `features/topbar/EventRow.qml` | Topbar calendar row component | No |
| `helpers/CalendarHelper.py` | Calendar integration script, not a QML component | Calendar features |
| `helpers/BatteryHelper.py` | Battery metadata script, not a QML component | Battery features |

## Shared code

Use `components/` for reusable visual QML pieces such as `Icon`, `Pill`, and `HoverPopup`. Keep them independent of a particular feature when possible.

Use `core/` for shell wide services, shared state, theming, and coordination. New popup surfaces should use `PanelController` and `HoverPopup` so only one popup is open and all features share the same close timing.

Use `helpers/` for process scripts and data adapters. Helpers are not QML components. Keep feature specific data ownership with the feature when it should not be shared.

## QML registration

Register public QML components and singletons in the root `qmldir`. Its file paths are relative to this project folder. Feature code can then use the shared types through the `Apriell` module.

Keep the root `shell.qml` as the composition point. Add new feature roots there when they become part of the desktop shell.
