import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

pragma Singleton

Singleton {
    id: root

    property bool opened: false
    property var monitors: []

    function begin() {
        Hyprland.refreshMonitors();
        const available = Hyprland.monitors.values.map((monitor) => {
            return {
                name: monitor.name,
                width: monitor.width,
                height: monitor.height,
                focused: monitor.focused
            };
        });
        monitors = available;

        if (available.length < 2) {
            if (available.length === 1)
                capture(available[0].name);
            else if (Hyprland.focusedMonitor)
                capture(Hyprland.focusedMonitor.name);
            return;
        }

        opened = true;
    }

    function capture(monitorName) {
        opened = false;
        Quickshell.execDetached([
            "python3",
            Qt.resolvedUrl("../helpers/ScreenshotHelper.py").toString().replace("file://", ""),
            monitorName
        ]);
    }

    function close() {
        opened = false;
    }

    IpcHandler {
        target: "screenshot"
        function begin(): void { root.begin(); }
        function close(): void { root.close(); }
    }
}
