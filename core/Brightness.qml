import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    readonly property string device: "intel_backlight"
    property int percent: 1
    property bool available: false
    property int pendingPercent: -1
    property bool readAgain: false

    signal changed()

    function refresh() {
        if (reader.running) {
            readAgain = true;
            return;
        }
        readAgain = false;
        reader.running = true;
    }

    function updateFromStatus(output) {
        const fields = output.trim().split(",");
        if (fields.length < 4 || fields[0] !== device)
            return;
        const next = parseInt(fields[3], 10);
        if (Number.isNaN(next))
            return;

        const changedValue = !available || percent !== next;
        available = true;
        percent = Math.max(1, Math.min(100, next));
        if (changedValue)
            changed();
    }

    function set(value) {
        if (!available)
            return;
        pendingPercent = Math.max(1, Math.min(100, Math.round(value)));
        writeTimer.restart();
    }

    Process {
        id: reader
        command: ["brightnessctl", "--device", root.device, "-m"]
        stdout: StdioCollector {
            onStreamFinished: root.updateFromStatus(text);
        }
        onExited: {
            if (root.readAgain)
                root.refresh();
        }
    }

    FileView {
        path: "/sys/class/backlight/" + root.device + "/brightness"
        watchChanges: true
        onFileChanged: root.refresh()
    }

    Process {
        id: writer
        onExited: {
            if (root.pendingPercent >= 0)
                writeTimer.restart();
        }
    }

    Timer {
        id: writeTimer
        interval: 40
        onTriggered: {
            if (writer.running) {
                restart();
                return;
            }
            if (root.pendingPercent < 0)
                return;

            const next = root.pendingPercent;
            root.pendingPercent = -1;
            writer.command = ["brightnessctl", "--device", root.device, "set", next + "%"];
            writer.running = true;
        }
    }

    Component.onCompleted: refresh()
}
