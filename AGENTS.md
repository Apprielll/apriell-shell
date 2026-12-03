# Agent Guide

This repository builds the Apriell Quickshell topbar for Hyprland. Keep this
file current when project conventions change.

## Source of truth

- `Hyprland Topbar Features and Quickshell Integration.md` is the feature and
  integration specification.
- `Hyprland Topbar(1).html` is the visual and interaction reference. Preserve
  its 30 px monochrome bar, square geometry, spacing, typography, icons, copy,
  hover timing, popups, and confirmation states when changing the UI.
- Treat sample values in the HTML as examples; connect real state through
  Quickshell services. Never ship mock devices, window PIDs, battery values,
  or calendar events as live data.

## Project layout

- `shell.qml` is the Quickshell entry point and composes enabled desktop features.
- `qmldir` registers public QML types and singletons using paths relative to this folder.
- `components/` contains reusable visual QML components such as `Icon`, `Pill`, and `HoverPopup`.
- `core/` contains shell wide singletons and coordination such as `Theme`, `PanelController`, and `CalendarData`.
- `features/<name>/` contains feature owned UI and state. The topbar lives in `features/topbar/`; future notifications, launcher, and settings features belong in their own folders.
- `helpers/` contains process scripts and data adapters. These are not QML components.
- Put shared presentation behavior in `components/` or `core/`, never in one feature when other features need it. Use `PanelController` and `HoverPopup` for shared popup behavior.

## Implementation rules

- Do not add comments of any kind to project files, including inline, block, or documentation comments.
- Keep changes scoped to the requested behavior. Preserve existing user edits.
- Use Quickshell QML and its existing modules for Hyprland, Bluetooth,
  NetworkManager, UPower, and layer-shell behavior. Do not add another bar
  framework or daemon without an explicit request.
- Keep one topbar per screen. Use the shared panel controller so only one
  popup is open and panels close 200 ms after the pointer leaves both trigger
  and panel.
- Confirm destructive window and power actions. Keep calendar manual events
  separate from Google Calendar data and store them under the user's data
  directory, never in this source tree.
- Keep user credentials outside the project. Calendar sync failures must not
  hide the clock or manual events.
- Check the installed Quickshell 0.3.x APIs before changing service bindings.
  State the Quickshell version and the limits of any verification in reports.

## Useful commands

- `qs --version` — identify the installed runtime.
- `qs -c apriell` — run this config by its directory name.
- `qs log -c apriell` — inspect runtime warnings and QML errors.
- `qmllint <changed.qml files>` — check QML syntax and static issues.
- `git diff --check` — check whitespace when this directory is in a Git repo.

Do not restart a user's active shell or change Hyprland autostart configuration
unless the user asks. Do not claim visual/runtime verification without running
the config and inspecting the actual screen.
