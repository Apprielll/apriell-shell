import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
pragma Singleton

Singleton {
    id: root

    readonly property bool away: monitor.isIdle

    IdleMonitor {
        id: monitor
        timeout: 300
        respectInhibitors: true
    }

    IpcHandler {
        target: "idle"
        function state(): string { return root.away ? "away" : "active"; }
    }
}
