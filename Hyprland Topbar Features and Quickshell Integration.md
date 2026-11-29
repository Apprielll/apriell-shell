# Hyprland Topbar: Features and Quickshell Integration

Prepared 29 Nov 2026. Covers the monochrome topbar mockup and how to rebuild it as a production Quickshell shell on Hyprland.

**Status of the code in this document.** The mockup is a working HTML prototype, and every number in it is sample data. The QML below follows the Quickshell 0.3.x documentation (Bluetooth, UPower, Networking and Hyprland modules were checked against the published API pages). I have not run it on your machine, so treat it as a solid starting point and verify each module as you wire it in.

## 1. Overview

The bar is a 30 px, full-width, flush-to-top strip with square corners and a monochrome palette. Red is the only accent colour and is reserved for holidays, Sundays and critical battery.

| Zone | Contents |
| --- | --- |
| Left | Workspace buttons (5 visible), active window title |
| Centre | Date and clock, with a calendar popup |
| Right | Bluetooth, Wi-Fi, battery, power |

Design rules used throughout:

- **Hover opens a small panel** below the pill. The panel stays open while the cursor is on the pill or the panel, and closes 200 ms after the cursor leaves both.
- **Click is the primary action** of a pill (toggle radio, plug/unplug in the demo, open menu).
- **Destructive actions confirm first** (force kill, restart, log out, shut down).
- **State is shown with shape, not colour**: connection dots, inverted pills, underlines.

## 2. Feature reference

### 2.1 Workspaces (left)

- Shows five workspace buttons. The active one is a solid white block with dark text.
- Workspaces with no windows are dimmed.
- The strip follows the active workspace: if you move to workspace 7, the bar shows 6 to 10.
- Click a button to switch to that workspace.
- Paging arrows (1 to 5 and 6 to 10) live only in the window popup, not in the bar.

### 2.2 Active window title and window menu (left)

The title shows the focused window (for example `Terminal — kitty`) and falls back to `Desktop` when the workspace is empty. Clicking it opens a popup directly below:

1. **Header**: window title, PID and workspace number.
2. **Move to workspace**: buttons 1 to 5 with arrows before 1 and after 5 to page to 6 to 10. The current workspace is disabled. Choosing a number moves the window and follows it.
3. **Terminate (SIGTERM)**: closes the window gracefully.
4. **Force kill (SIGKILL)**: asks for confirmation ("Force kill kitty? Cancel / Kill") before killing the process.

`Esc` or a click outside closes it.

### 2.3 Date, clock and calendar (centre)

The pill reads like `Sun 29 Nov · 14:05`. A small pulsing square appears while a calendar event is in progress. Clicking opens a 340 px popup:

- **Month grid**, Monday first, with Prev / Next / Today buttons.
- **Red dates**: Sundays and Indonesian national holidays and cuti bersama are red.
- **Dots** under a date mean it has events.
- **Selected day** section: its holiday and events, with a **NOW** badge on the one in progress.
- **Upcoming** section: the next 90 days of holidays and events, each with a countdown ("in 2h", "tomorrow", "in 5d").
- **Sync row**: "Google Calendar · synced 12s ago" with a Sync button.
- **Add event (manual)**: title, date and time. Manual events are separate from Google and can be removed with the × button.

The mockup's Google events are generated sample data. The holiday list is the 2026 government decree (SKB 3 Menteri) plus 1 Jan 2027.

### 2.4 Bluetooth (right)

- **Pill**: Bluetooth icon plus `On` or `Off`. When a device is connected, a small round dot sits on each side of the icon.
- **Click**: switch the adapter on or off.
- **Hover panel**:
  - Header with an on/off switch.
  - "Nearby devices" list with a refresh icon. Refresh scans, shows "Scanning…" and may add new devices.
  - Each row shows the name, and either the device type or `Connected · 82%` (battery). The connected device is bold with a check mark.
  - Click a row to connect or disconnect. A row shows "Connecting…" while pending.
  - Footer: "1 device connected" or "No device connected".
  - When the adapter is off, the list is replaced by "Turn on Bluetooth to see nearby devices".

### 2.5 Wi-Fi (right)

Same structure as Bluetooth, with these differences:

- Pill text is the signal strength (`86%`), `No link` when on but not connected, or `Off`.
- The list is "Available networks" with a lock icon for secured networks and the signal percentage. Only one network can be connected at a time, and the list is sorted by signal after a scan.
- Footer shows the network and the **public IP address**, for example `Home-5G · Public IP 203.0.113.42` (a reserved example address in the mockup), or "No internet connection".

### 2.6 Battery (right, left of power)

- **Pill**: battery icon filled to the charge level, plus the percentage. A white lightning bolt appears on the icon while charging. At 15% or below on battery it turns red.
- **Hover panel**: a large **battery health** percentage with a label (Good at 80% and above, Fair at 60 to 79%, Replace soon below 60%) and a bar. Below it: current charge, time to full or time remaining, full capacity against design capacity (Wh), and cycle count.
- **Click** (demo only): plugs or unplugs the charger so you can see each state. In the real shell this is read-only.

### 2.7 Power (far right)

Hovering shows a narrow panel with **Restart**, **Log out** and **Shut down**. Clicking one asks "Restart? Unsaved work will be lost." with Cancel and Confirm. Shut down inverts to white on hover to mark it as the most serious option.

### 2.8 Shared behaviour

- **Animations**: panels fade and slide in about 160 ms.
- **Hover bridge**: a 200 ms close delay lets the cursor cross the small gap between pill and panel.
- **Only one panel at a time**: opening one closes the others.
- **Safe areas and scrolling**: the bar scrolls sideways on narrow screens in the mockup. In Quickshell this is handled per monitor.

## 3. How the mockup works

The mockup is a single self-contained HTML file with three layers:

1. **State**: plain JavaScript variables such as `btOn`, `wfOn`, `BD` (Bluetooth devices), `WN` (Wi-Fi networks), `BAT`, `G` (Google events), `M` (manual events), `HOL` (holiday map) and `PW` (power confirm state).
2. **Render functions**: `render()` rewrites the pill contents from state. `hpHTML(kind)` builds the hover panel for `bt`, `net`, `bat` or `pwr`. `renderCal()` builds the calendar popup. `buildMenu()` builds the window menu.
3. **Events**: one delegated click handler per popup reads `data-a` / `data-c` attributes and updates state, then re-renders.

Pill state is derived, not stored: `bt` is 0 (off), 1 (on, nothing connected) or 2 (connected), computed from `btOn` and whether any device has `c: true`. This is the same shape as the Quickshell implementation below: the UI is a pure function of service state.

Manual calendar events are the only thing saved: they go to the browser's `localStorage`. In Quickshell they move to a JSON file.

## 4. Mapping the mockup to Quickshell

Quickshell is a QML toolkit for building Wayland shells. A bar is a `PanelWindow`, each hover panel is a `PopupWindow`, and the data comes from built-in service modules. Nothing in the mockup needs a separate daemon.

| Mockup feature | Quickshell source |
| --- | --- |
| Workspaces, active window | `Quickshell.Hyprland`: `Hyprland.workspaces`, `Hyprland.focusedWorkspace`, `Hyprland.activeToplevel` |
| Move window, close window | `Hyprland.dispatch(...)` |
| Force kill | `Quickshell.execDetached(["kill", "-9", pid])` |
| Clock | `SystemClock` (in `Quickshell`) |
| Calendar events | `Process` running a helper script, plus `FileView` for manual events |
| Bluetooth | `Quickshell.Bluetooth`: `Bluetooth.defaultAdapter`, `BluetoothDevice` |
| Wi-Fi | `Quickshell.Networking`: `Networking`, `WifiDevice`, `WifiNetwork` (NetworkManager backend) |
| Public IP | `Process` running `curl` |
| Battery | `Quickshell.Services.UPower`: `UPower.displayDevice` |
| Cycle count, design capacity | `FileView` on `/sys/class/power_supply/BAT0/` |
| Power actions | `Quickshell.execDetached(["systemctl", ...])` and `Hyprland.dispatch("exit")` |
| Hover panels | `PopupWindow` with `anchor.item` set to the pill |

## 5. Setup

### 5.1 Packages

Install Quickshell from your distro, the AUR or Nix (see quickshell.org for the current instructions), then the services the modules talk to:

```bash
# Arch example
sudo pacman -S bluez bluez-utils networkmanager upower curl python \
  ttf-jetbrains-mono-nerd
sudo systemctl enable --now bluetooth NetworkManager upower
# optional, for Google Calendar
yay -S gcalcli
```

All three services must be running: BlueZ for Bluetooth, NetworkManager for Wi-Fi (it is the only Quickshell networking backend today) and UPower for the battery.

### 5.2 File layout

```text
~/.config/quickshell/apriell/
  shell.qml                 # application entry point
  qmldir                    # public QML type registry
  components/               # reusable visual QML components
    Icon.qml
    Pill.qml
    HoverPopup.qml
  core/                     # shell wide singletons and coordination
    Theme.qml
    PanelController.qml
    CalendarData.qml
  features/                 # isolated user facing features
    topbar/
      Bar.qml
      EventRow.qml
    notifications/          # add when the feature is built
    launcher/               # add when the feature is built
    settings/               # add when the feature is built
  helpers/                  # process scripts and data adapters
    CalendarHelper.py
    BatteryHelper.py
~/.local/share/topbar/manual-events.json
```

`components/` is for reusable visual pieces. `core/` is for shell wide state and behavior. `features/<name>/` owns feature UI and state. `helpers/` contains scripts, not QML components. Register reusable QML types and singletons in the root `qmldir` with paths relative to the project root. Features should use `PanelController` and `HoverPopup` for shared popup behavior.

Run it with `qs -c apriell`. Quickshell reloads automatically when you save a file, and `qs log -c apriell` shows errors. Autostart from Hyprland:

```ini
exec-once = qs -c apriell
```

### 5.3 Hyprland config note

Recent Hyprland versions can use a Lua config, which changes dispatcher syntax. Quickshell exposes `Hyprland.usingLua` for this. The snippets below use the classic string form (`"workspace 3"`). If `usingLua` is true on your system, check the Hyprland wiki for the equivalent expressions and put each dispatch behind one helper function so you only fix it in one place.

## 6. Implementation

### 6.1 Entry point, theme, bar

`shell.qml` creates one bar per monitor:

```qml
import Quickshell

ShellRoot {
  Variants {
    model: Quickshell.screens
    Bar { required property var modelData; screen: modelData }
  }
}
```

`qmldir` registers the reusable types and singletons:

```text
singleton Theme 1.0 core/Theme.qml
singleton PanelController 1.0 core/PanelController.qml
singleton CalendarData 1.0 core/CalendarData.qml
Bar 1.0 features/topbar/Bar.qml
HoverPopup 1.0 components/HoverPopup.qml
Pill 1.0 components/Pill.qml
Icon 1.0 components/Icon.qml
```

`core/Theme.qml` holds the monochrome palette (same values as the mockup):

```qml
pragma Singleton
import QtQuick
import Quickshell

Singleton {
  readonly property color bg: Qt.rgba(10/255, 10/255, 10/255, 0.88)
  readonly property color solid: "#0a0a0a"
  readonly property color pill: Qt.rgba(1, 1, 1, 0.06)
  readonly property color hover: Qt.rgba(1, 1, 1, 0.14)
  readonly property color border: Qt.rgba(1, 1, 1, 0.12)
  readonly property color text: "#e8e8e8"
  readonly property color sub: "#8f8f8f"
  readonly property color hi: "#ffffff"
  readonly property color red: "#ff5d5d"
  readonly property string fontFamily: "JetBrainsMono Nerd Font"
  readonly property int fontSize: 12
}
```

`features/topbar/Bar.qml` is the layer-shell window. Anchoring left, right and top makes it full width and reserves space automatically:

```qml
import QtQuick
import Quickshell
PanelWindow {
  id: bar
  anchors { top: true; left: true; right: true }
  implicitHeight: 30
  color: Theme.bg

  Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Theme.border }

  Row {  // left
    anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 4 }
    spacing: 6
    Workspaces {}
    WindowTitle { barWindow: bar }
  }
  Clock { barWindow: bar; anchors.centerIn: parent }
  Row {  // right
    anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 4 }
    spacing: 6
    Bluetooth {}
    Wifi {}
    Battery {}
    Power {}
  }
}
```

Icons use Nerd Font glyphs instead of SVG. `components/Icon.qml` is a thin wrapper:

```qml
import QtQuick
Text {
  property int code: 0xf059
  text: String.fromCodePoint(code)
  font.family: Theme.fontFamily
  font.pixelSize: 13
  color: Theme.text
}
```

Glyph codes (Font Awesome range in Nerd Fonts): Bluetooth `0xf294`, Wi-Fi `0xf1eb`, bolt `0xf0e7`, power `0xf011`, calendar `0xf073`, refresh `0xf021`, lock `0xf023`, check `0xf00c`, chevrons `0xf053` / `0xf054`, battery levels `0xf244` (empty) to `0xf240` (full).

### 6.2 The hover system

This is the part that reproduces the mockup's panel behaviour. A singleton tracks which panel is open and runs the close delay:

```qml
// core/PanelController.qml
pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root
  property string current: ""
  function open(name) { closer.stop(); current = name }
  function keep() { closer.stop() }
  function scheduleClose() { closer.restart() }
  function closeNow() { closer.stop(); current = "" }
  Timer { id: closer; interval: 200; onTriggered: root.current = "" }
}
```

`components/Pill.qml` is the shared pill. It forwards hover and click and takes its contents as children:

```qml
import QtQuick

Rectangle {
  id: pill
  default property alias content: row.data
  property string panel: ""
  signal clicked()
  implicitHeight: 24
  implicitWidth: row.implicitWidth + 18
  color: hov.hovered ? Theme.hover : Theme.pill

  Row { id: row; anchors.centerIn: parent; spacing: 6 }
  HoverHandler {
    id: hov
    onHoveredChanged: if (pill.panel !== "") hovered ? PanelController.open(pill.panel) : PanelController.scheduleClose()
  }
  TapHandler { onTapped: pill.clicked() }
}
```

`components/HoverPopup.qml` is the shared panel window. It is anchored to its pill, grows downward and right-aligns to the pill, and fades in:

```qml
import QtQuick
import Quickshell

PopupWindow {
  id: win
  required property Item target      // the pill
  required property string name
  property int panelWidth: 268
  default property alias content: holder.data
  readonly property bool shown: PanelController.current === name

  anchor.item: target
  anchor.edges: Edges.Bottom | Edges.Right
  anchor.gravity: Edges.Bottom | Edges.Left
  anchor.margins.top: 6
  implicitWidth: panelWidth
  implicitHeight: holder.childrenRect.height + 2
  color: "transparent"
  visible: shown || frame.opacity > 0.01

  Rectangle {
    id: frame
    anchors.fill: parent
    color: "#111111"
    border.color: Qt.rgba(1, 1, 1, 0.16)
    opacity: win.shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 160 } }
    HoverHandler { onHoveredChanged: hovered ? PanelController.keep() : PanelController.scheduleClose() }
    Column { id: holder; width: parent.width }
  }
}
```

The popup stays visible until the fade finishes, then the window is released. If the popup position looks off for your monitor setup, call `anchor.updateAnchor()` after the pill moves.

### 6.3 Workspaces and window menu

```qml
// features/topbar/Workspaces.qml
import QtQuick
import Quickshell.Hyprland

Row {
  id: root
  spacing: 2
  readonly property int page: Math.floor(((Hyprland.focusedWorkspace?.id ?? 1) - 1) / 5)

  Repeater {
    model: 5
    delegate: Rectangle {
      required property int index
      readonly property int wsId: root.page * 5 + index + 1
      readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)
      readonly property bool focused: Hyprland.focusedWorkspace?.id === wsId
      width: 24; height: 20
      color: focused ? Theme.hi : (hov.hovered ? Theme.hover : "transparent")
      opacity: ws ? 1 : 0.5
      Text {
        anchors.centerIn: parent
        text: parent.wsId
        color: parent.focused ? Theme.solid : Theme.sub
        font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize
      }
      HoverHandler { id: hov }
      TapHandler { onTapped: parent.ws ? parent.ws.activate() : Hyprland.dispatch("workspace " + parent.wsId) }
    }
  }
}
```

The window title and its menu need three actions. Read the PID from the toplevel's IPC data, and refresh it right before showing the menu because it is not live-updated:

```qml
// features/topbar/WindowTitle.qml (logic part)
import Quickshell
import Quickshell.Hyprland

readonly property var top: Hyprland.activeToplevel
readonly property int pid: top?.lastIpcObject?.pid ?? 0

function openMenu() { Hyprland.refreshToplevels(); PanelController.open("win") }
function moveTo(n)  { Hyprland.dispatch("movetoworkspace " + n); PanelController.closeNow() }
function terminate() { Hyprland.dispatch("killactive"); PanelController.closeNow() }
function forceKill() { if (pid > 0) Quickshell.execDetached(["kill", "-9", String(pid)]); PanelController.closeNow() }
```

Build the menu body as a `HoverPopup` (name `"win"`) with `panelWidth: 236`. The title pill opens it on click instead of on hover, so use `TapHandler` and leave `panel` empty on that pill. Keep a `property string pending` (`""` or `"kill9"`) to switch between the normal view and the Cancel / Kill confirmation, and a `property int page` (0 or 1) for the 1 to 5 / 6 to 10 arrows. Reset both when `PanelController.current` changes away from `"win"`.

### 6.4 Bluetooth

```qml
// features/topbar/Bluetooth.qml
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Item {
  id: root
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool on: adapter?.enabled ?? false
  readonly property bool connected: on && adapter.devices.values.some(d => d.connected)
  implicitWidth: pill.implicitWidth; implicitHeight: 24

  Pill {
    id: pill
    panel: "bt"
    onClicked: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
    opacity: root.on ? 1 : 0.45
    Row {
      spacing: 2
      Rectangle { visible: root.connected; width: 3; height: 3; radius: 1.5; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
      Icon { code: 0xf294 }
      Rectangle { visible: root.connected; width: 3; height: 3; radius: 1.5; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
    }
    Text { text: root.on ? "On" : "Off"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize }
  }

  HoverPopup {
    target: pill; name: "bt"
    // header + switch
    // scan row: refresh button sets adapter.discovering = true, a 8 s Timer sets it back
    // list:
    Repeater {
      model: root.on ? root.adapter.devices : null
      delegate: Item {
        required property var modelData
        width: parent.width; height: 30
        // name = modelData.name, status = modelData.connected ? "Connected" : ""
        // battery = modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
        TapHandler { onTapped: modelData.connected ? modelData.disconnect() : modelData.connect() }
      }
    }
  }
}
```

Key properties (confirmed in the API docs): `BluetoothAdapter.enabled`, `.discovering`, `.devices`; `BluetoothDevice.name`, `.connected`, `.battery` (0.0 to 1.0, valid only when `.batteryAvailable`), `.paired`, `.icon`, `.connect()`, `.disconnect()`. The mockup's refresh button maps to `adapter.discovering = true` with a Timer that turns it off after a few seconds. The "Nearby" list is the adapter's device model, so paired and discovered devices appear together. Pairing a brand new device uses `device.pair()`.

### 6.5 Wi-Fi

Quickshell's networking module is a NetworkManager client. Find the Wi-Fi device once and bind everything to it:

```qml
// features/topbar/Wifi.qml
import QtQuick
import Quickshell
import Quickshell.Networking

Item {
  id: root
  readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
  readonly property bool on: Networking.wifiEnabled
  readonly property var active: dev ? dev.networks.values.find(n => n.connected) : null
  property string publicIp: ""

  Pill {
    id: pill
    panel: "net"
    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
    // dots + Wi-Fi icon, then: active ? Math.round(active.signalStrength * 100) + "%" : (on ? "No link" : "Off")
  }

  HoverPopup {
    target: pill; name: "net"
    // scan button: dev.scannerEnabled = true, stop with a Timer after ~6 s
    Repeater {
      model: root.on && root.dev ? root.dev.networks : null
      delegate: Item {
        required property var modelData
        // modelData.name, modelData.signalStrength (0..1), modelData.connected
        // lock icon when modelData.security !== WifiSecurityType.Open
        TapHandler { onTapped: modelData.connected ? modelData.disconnect() : modelData.connect() }
      }
    }
    // footer: root.active ? root.active.name + " · Public IP " + root.publicIp : "No internet connection"
  }

  Process {
    id: ipProc
    command: ["curl", "-fsS", "--max-time", "5", "https://api.ipify.org"]
    stdout: StdioCollector { onStreamFinished: root.publicIp = text.trim() }
  }
  onActiveChanged: if (active) ipProc.running = true
  Timer { interval: 600000; running: root.active !== null; repeat: true; onTriggered: ipProc.running = true }
}
```

Notes:

- `Process` and `StdioCollector` need `import Quickshell.Io`.
- **Scanning is a switch, not a button.** Setting `WifiDevice.scannerEnabled = true` makes NetworkManager keep the network list fresh. Turn it on while the panel is open and off when it closes to save power. That also replaces the mockup's "scanning…" animation: show the spinner while `scannerEnabled` is true.
- **Secured networks you have never joined** emit a `connectionFailed` signal with a missing-secrets reason. Handle it by showing a small password field and calling `network.connectWithPsk(psk)`. Known networks connect with `connect()` alone.
- The public IP is a plain HTTPS request. Replace `api.ipify.org` with any service you trust, and consider showing nothing when offline.

### 6.6 Clock and calendar

The clock is the simple part:

```qml
// features/topbar/Clock.qml
import QtQuick
import Quickshell

Pill {
  id: pill
  required property var barWindow
  SystemClock { id: clock; precision: SystemClock.Minutes }
  Icon { code: 0xf073 }
  Text { text: Qt.formatDateTime(clock.date, "ddd dd MMM · HH:mm"); color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
  onClicked: PanelController.current === "cal" ? PanelController.closeNow() : PanelController.open("cal")
  // + HoverPopup { name: "cal"; panelWidth: 340 } with the grid, agenda and add form
}
```

The popup is a `GridLayout` of 7 columns. Build its model in JavaScript from the first weekday of the month and the number of days, mark column 7 (Sunday) and any date found in the holiday map red, and show a dot when the day has an event.

**Where the data comes from.** A calendar has three sources, and each is kept separate so a failure in one does not break the others:

| Source | How | Notes |
| --- | --- | --- |
| Indonesian holidays | Google's public holiday calendar (`id.indonesian#holiday@group.v.calendar.google.com`) as an iCal feed, fetched by the helper script | Public, no login. Cache it on disk and refresh daily. |
| Your Google events | `gcalcli agenda --tsv` (or `khal` with `vdirsyncer`) run by the helper script | Needs a one-time Google login. Recurring events are expanded for you by these tools. |
| Manual events | `~/.local/share/topbar/manual-events.json` | Owned by the bar. |

The helper script prints one JSON array so QML does no parsing beyond `JSON.parse`. Each item looks like `{"title": "...", "start": "2026-12-24T09:00", "end": "...", "allDay": false, "kind": "google|holiday"}`. Run it from QML on a schedule:

```qml
Process {
  id: calProc
  command: ["topbar-cal", "--days", "90"]
  stdout: StdioCollector { onStreamFinished: calendar.events = JSON.parse(text) }
}
Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: calProc.running = true }
```

That one-minute timer is what the mockup's "synced 12s ago" row stands for. Store `lastSync` when the process finishes, and make the Sync button start `calProc` immediately. The script should write holidays to `~/.cache/topbar/holidays.json` and only re-download them when the file is older than a day, so the one-minute refresh only touches Google events.

Manual events use `FileView` with a `JsonAdapter` so Quickshell watches the file and writes it back for you:

```qml
import Quickshell.Io
FileView {
  id: manual
  path: Quickshell.env("HOME") + "/.local/share/topbar/manual-events.json"
  watchChanges: true
  onFileChanged: reload()
  onAdapterUpdated: writeAdapter()
  adapter: JsonAdapter { property var events: [] }
}
```

Make sure the directory exists (`mkdir -p ~/.local/share/topbar`) and handle the first run when the file is missing.

The "event in progress" square on the clock is a binding: show it when `Date.now()` falls between an event's `start` and `end`.

### 6.7 Battery

```qml
// features/topbar/Battery.qml
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Item {
  id: root
  readonly property var dev: UPower.displayDevice
  readonly property int level: Math.round(dev.percentage * 100)
  readonly property bool charging: dev.state === UPowerDeviceState.Charging
  readonly property bool full: dev.state === UPowerDeviceState.FullyCharged
  readonly property bool low: level <= 15 && !charging
  readonly property int health: dev.healthSupported ? Math.round(dev.healthPercentage) : -1
  readonly property string healthLabel: health < 0 ? "n/a" : health >= 80 ? "Good" : health >= 60 ? "Fair" : "Replace soon"
  readonly property real secs: charging ? dev.timeToFull : dev.timeToEmpty

  FileView { id: cycles; path: "/sys/class/power_supply/BAT0/cycle_count" }
  FileView { id: design; path: "/sys/class/power_supply/BAT0/energy_full_design" }  // microwatt-hours
  // pill: icon filled to `level`, bolt glyph (0xf0e7) when charging, red when low
  // panel: big health %, bar, charge, time, full / design Wh, cycles
}
```

Units and caveats:

- `UPowerDevice.percentage` is documented as energy divided by capacity, so expect a 0 to 1 fraction and multiply by 100. `healthPercentage` is described as a percentage, so use it as is. Print both once (`console.log`) and confirm on your version.
- `timeToFull` and `timeToEmpty` are in seconds, and the one that does not apply is 0.
- `changeRate` gives power draw in watts (positive while charging), if you want to add it to the panel.
- Quickshell's UPower device does not expose design capacity or cycle count, which is why those two come from `/sys`. The battery may be `BAT1` instead of `BAT0`, and some machines do not report `cycle_count`. Hide the row when the file is empty.
- Desktops have no battery. Check `UPower.displayDevice.isLaptopBattery` and hide the whole module when it is false.

### 6.8 Power menu

```qml
// features/topbar/Power.qml (actions)
import Quickshell
import Quickshell.Hyprland

property string pending: ""   // "", "restart", "logout", "shutdown"

function confirm() {
  switch (pending) {
  case "restart":  Quickshell.execDetached(["systemctl", "reboot"]); break
  case "logout":   Hyprland.dispatch("exit"); break
  case "shutdown": Quickshell.execDetached(["systemctl", "poweroff"]); break
  }
  pending = ""
}
```

The panel is a `HoverPopup` (name `"pwr"`, `panelWidth: 210`) with two views switched by `pending`: the three rows, or the question with Cancel and Confirm. Reset `pending` when the panel closes (`onShownChanged: if (!shown) pending = ""`), as the mockup does.

`systemctl reboot` and `poweroff` work without a password for the logged-in seat on a normal systemd desktop. If your setup needs elevated rights, use `loginctl reboot` / `loginctl poweroff` instead.

## 7. What is sample data in the mockup

- All Google events and the "synced" time.
- The holiday list is real for 2026 but static. The shell fetches it.
- Bluetooth devices, Wi-Fi networks, signal levels and scan results.
- The public IP `203.0.113.42` (a reserved documentation address).
- Battery level, health (91%), capacity (49.1 / 54.0 Wh), cycles (214), and the plug/unplug click.
- Window list, PIDs and the Terminate / Kill actions, which only change the mockup's own state.

## 8. Production checklist

1. **Services enabled**: `bluetooth`, `NetworkManager`, `upower`. Without them the modules show their off state, so test that case.
2. **Fail soft**: every `Process` should handle empty output and a non-zero exit. A broken calendar script must not blank the clock.
3. **No polling in the UI**: use service properties, which update on events. The only timers are the 200 ms close delay, the calendar refresh, the public-IP refresh and the scan time-outs.
4. **Stop scans on close**: set `scannerEnabled` and `discovering` back to false when the panel closes.
5. **Multi-monitor**: `Variants { model: Quickshell.screens }` creates a bar per screen. Decide whether secondary bars show the full right-hand cluster or only workspaces and clock.
6. **Confirm destructive actions**: keep the two-step flow for kill, restart, log out and shut down.
7. **Secrets**: the Google login stays inside `gcalcli` or `vdirsyncer`. Never store tokens in the QML tree or commit them.
8. **Logs**: `qs log -c topbar` for runtime errors. Add `console.warn` in failure paths of the helper processes.
9. **Version pin**: write down the Quickshell version you tested. The Networking module is newer than the Bluetooth and UPower ones, so check its API page after upgrades.
10. **Autostart**: `exec-once = qs -c apriell`, and remove any other bar (Waybar, eww) so two bars do not fight over the top edge.

## 9. Troubleshooting

| Symptom | Likely cause and fix |
| --- | --- |
| Bar does not appear | Run `qs -c apriell` in a terminal and read the error. A missing `qmldir` entry is the usual cause of "Theme is not a type". |
| Workspaces do not switch | Check `Hyprland.usingLua`. Use `ws.activate()` rather than a hand-written dispatch string. |
| Bluetooth list is empty | `systemctl status bluetooth`, and check `rfkill list`. `Bluetooth.defaultAdapter` is null when no adapter exists. |
| Wi-Fi list is empty | NetworkManager must own the interface (not `iwd` standalone or `wpa_supplicant` alone). Make sure `scannerEnabled` is true while the panel is open. |
| Battery shows 0% or 100% only | Percentage is a 0 to 1 fraction. Multiply by 100 once. |
| Popup appears in the wrong place | Anchor to the pill with `anchor.item`, and call `anchor.updateAnchor()` after layout changes. |
| Panel flickers when moving the cursor onto it | Increase the close delay to 250 to 300 ms, or reduce the gap with `anchor.margins.top`. |
| Force kill does nothing | `lastIpcObject.pid` is stale. Call `Hyprland.refreshToplevels()` right before opening the menu. |

## 10. Suggested build order

Build in this order so you always have a working bar: (1) shell, theme and an empty bar; (2) workspaces; (3) clock without the popup; (4) battery pill; (5) Bluetooth and Wi-Fi pills; (6) the shared hover system and the four hover panels; (7) the window title menu; (8) the calendar popup and helper script; (9) the production checklist. Each step is independently testable, and the mockup remains your visual reference for spacing, wording and states.
