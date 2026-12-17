import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
pragma Singleton

Singleton {
    id: root

    readonly property bool away: monitor.isIdle
    readonly property int phoneIdleSeconds: {
        const value = Number(Quickshell.env("APRIELL_PHONE_IDLE_SECONDS"))
        return Number.isInteger(value) && value > 0 ? value : 300
    }
    readonly property bool phoneAway: phoneMonitor.isIdle

    IdleMonitor {
        id: monitor
        timeout: 300
        respectInhibitors: true
    }

    IdleMonitor {
        id: phoneMonitor
        timeout: root.phoneIdleSeconds
        respectInhibitors: true
    }

    IpcHandler {
        target: "idle"
        function state(): string { return root.away ? "away" : "active"; }
        function phoneState(): string { return root.phoneAway ? "away" : "active"; }
    }
}
