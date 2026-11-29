import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    readonly property string helper: Qt.resolvedUrl("../helpers/CalendarHelper.py").toString().replace("file://", "")
    readonly property string manualPath: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/topbar/manual-events.json"
    property var events: []
    property var manualEvents: []
    property date lastSync: new Date()
    readonly property bool syncing: calendarProcess.running

    function sync() {
        if (!calendarProcess.running)
            calendarProcess.running = true;

    }

    function saveManual(items) {
        manualFile.setText(JSON.stringify(items.map((event) => {
            return ({
                "id": event.id,
                "title": event.title,
                "start": event.start,
                "end": event.end,
                "allDay": !!event.allDay,
                "kind": "manual"
            });
        })));
    }

    function addEvent(event) {
        manualEvents = manualEvents.concat([event]);
        saveManual(manualEvents);
    }

    function removeEvent(id) {
        manualEvents = manualEvents.filter((event) => {
            return event.id !== id;
        });
        saveManual(manualEvents);
    }

    Component.onCompleted: initializer.running = true

    Process {
        id: initializer

        command: ["python3", root.helper, "--init"]
        onExited: {
            manualFile.reload();
            root.sync();
        }
    }

    Process {
        id: calendarProcess

        command: ["python3", root.helper, "90"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = JSON.parse(text);
                    if (Array.isArray(next)) {
                        root.events = next;
                        root.lastSync = new Date();
                    }
                } catch (error) {
                    console.warn("topbar: invalid calendar data", error);
                }
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    console.warn(text.trim());

            }
        }

    }

    FileView {
        id: manualFile

        path: root.manualPath
        watchChanges: true
        printErrors: false
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                root.manualEvents = parsed.map((event) => {
                    return ({
                        "id": String(event.id),
                        "title": String(event.title),
                        "start": String(event.start),
                        "end": String(event.end),
                        "allDay": !!event.allDay,
                        "kind": "manual"
                    });
                });
            } catch (error) {
                root.manualEvents = [];
            }
        }
        onFileChanged: reload()
    }

    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: root.sync()
    }

}
