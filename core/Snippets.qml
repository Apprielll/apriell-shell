import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    readonly property string helper: Qt.resolvedUrl("../helpers/Snippets.py").toString().replace("file://", "")
    property var entries: []
    property string error: ""
    property string screenName: ""
    property bool opened: false
    property string pendingOpenScreen: ""
    property string preparedAddress: ""
    property string targetAddress: ""
    property string savePayload: ""
    property int operationId: -1
    property string feedback: ""
    property string feedbackScreen: ""
    property bool feedbackError: false

    signal operationFinished(string action, int identifier, bool success)
    signal pasteFinished(bool success)

    function registerScreen(name) {
        if (!screenName && name)
            screenName = name;
    }

    function currentScreen() {
        const monitor = Hyprland.focusedMonitor;
        const screens = Quickshell.screens;
        return monitor && monitor.name ? monitor.name : screenName || (screens && screens.length ? screens[0].name : "");
    }

    function open(screen) {
        const target = screen || currentScreen();
        if (!target || targetProcess.running)
            return;
        pendingOpenScreen = target;
        preparedAddress = "";
        targetProcess.running = true;
    }

    function close() {
        opened = false;
        if (Apriell.PanelController.current === screenName + ":snippets")
            Apriell.PanelController.closeNow();
    }

    function toggle(screen) {
        if (opened && (!screen || screen === screenName))
            close();
        else
            open(screen);
    }

    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;
    }

    function save(identifier, name, category, content) {
        if (saveProcess.running || deleteProcess.running)
            return false;
        operationId = identifier === null || identifier === undefined ? -1 : identifier;
        savePayload = JSON.stringify({id: operationId < 0 ? null : operationId, name: name, category: category, content: content});
        saveProcess.running = true;
        return true;
    }

    function remove(identifier) {
        if (saveProcess.running || deleteProcess.running)
            return false;
        operationId = identifier;
        deleteProcess.command = ["python3", helper, "delete", String(identifier)];
        deleteProcess.running = true;
        return true;
    }

    function showFeedback(message, failed) {
        feedback = message;
        feedbackScreen = screenName;
        feedbackError = failed;
        feedbackTimer.restart();
    }

    function paste(identifier) {
        if (!opened || pasteProcess.running)
            return false;
        if (!targetAddress) {
            error = "Insert target unavailable";
            showFeedback("Could not insert snippet", true);
            pasteFinished(false);
            return false;
        }
        close();
        pasteProcess.command = ["python3", helper, "paste", String(identifier), targetAddress];
        pasteProcess.running = true;
        return true;
    }

    Component.onCompleted: refresh()

    IpcHandler {
        target: "snippets"
        function open() { root.open(); }
        function close() { root.close(); }
        function toggle() { root.toggle(); }
        function state(): string { return root.opened ? root.screenName : ""; }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (root.opened && Apriell.PanelController.current !== root.screenName + ":snippets")
                root.opened = false;
        }
    }

    Timer {
        id: feedbackTimer
        interval: 1800
        onTriggered: root.feedback = ""
    }

    Process {
        id: targetProcess
        command: ["python3", root.helper, "target"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    if (/^0x[0-9a-fA-F]+$/.test(result.address))
                        root.preparedAddress = result.address;
                } catch (exception) {
                    root.preparedAddress = "";
                }
            }
        }
        onExited: (exitCode) => {
            if (!root.pendingOpenScreen)
                return;
            root.targetAddress = exitCode === 0 ? root.preparedAddress : "";
            root.screenName = root.pendingOpenScreen;
            root.pendingOpenScreen = "";
            root.opened = true;
            root.refresh();
            Apriell.PanelController.open(root.screenName + ":snippets");
            root.error = root.targetAddress ? "" : "Insert target unavailable";
        }
    }

    Process {
        id: listProcess
        command: ["python3", root.helper, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const rows = JSON.parse(text);
                    if (Array.isArray(rows)) {
                        root.entries = rows;
                        if (root.error === "Snippet store unavailable")
                            root.error = "";
                    }
                } catch (exception) {
                    root.error = "Snippet store unavailable";
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0)
                root.error = "Snippet store unavailable";
        }
    }

    Process {
        id: saveProcess
        command: ["python3", root.helper, "save"]
        stdinEnabled: true
        onStarted: write(root.savePayload + "\n")
        onExited: (exitCode) => {
            root.savePayload = "";
            root.operationFinished("save", root.operationId, exitCode === 0);
            if (exitCode === 0) {
                root.error = "";
                root.refresh();
            } else {
                root.error = "Could not save snippet";
            }
        }
    }

    Process {
        id: deleteProcess
        onExited: (exitCode) => {
            root.operationFinished("delete", root.operationId, exitCode === 0);
            if (exitCode === 0) {
                root.error = "";
                root.refresh();
            } else {
                root.error = "Could not remove snippet";
            }
        }
    }

    Process {
        id: pasteProcess
        onExited: (exitCode) => {
            const success = exitCode === 0;
            root.showFeedback(success ? "Snippet inserted" : "Could not insert snippet", !success);
            if (!success)
                root.error = "Snippet insertion failed";
            root.pasteFinished(success);
        }
    }
}
