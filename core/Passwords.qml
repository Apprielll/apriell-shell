import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    readonly property string helper: Qt.resolvedUrl("../helpers/Passwords.py").toString().replace("file://", "")
    property string status: "loading"
    property var entries: []
    property var autoTypeSequence: []
    property string error: ""
    property bool opened: false
    property string screenName: ""
    property string pendingScreen: ""
    property string targetAddress: ""
    property string preparedAddress: ""
    property string pendingAction: ""
    property string feedback: ""
    property string feedbackScreen: ""
    property bool feedbackError: false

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
        if (targetProcess.running)
            return;
        pendingScreen = screen || currentScreen();
        if (pendingScreen)
            targetProcess.running = true;
    }

    function close() {
        opened = false;
        if (Apriell.PanelController.current === screenName + ":passwords")
            Apriell.PanelController.closeNow();
    }

    function toggle(screen) {
        if (opened)
            close();
        else
            open(screen);
    }

    function refresh() {
        if (!stateProcess.running)
            stateProcess.running = true;
    }

    function operation(action) {
        if (operationProcess.running)
            return false;
        error = "";
        operationProcess.command = ["/usr/bin/python3", helper, action];
        operationProcess.running = true;
        return true;
    }

    function showFeedback(message, failed) {
        feedback = message;
        feedbackScreen = screenName;
        feedbackError = failed;
        feedbackTimer.restart();
    }

    function act(identifier, action) {
        if (actionProcess.running || !/^\/org\/freedesktop\/secrets\//.test(identifier))
            return false;
        if (!["copy-user", "copy-pass", "reveal"].includes(action) && !targetAddress) {
            error = "Insert target unavailable";
            showFeedback(error, true);
            return false;
        }
        pendingAction = action;
        actionProcess.command = ["/usr/bin/python3", helper, "act", identifier, action, targetAddress || "none"];
        if (!["copy-user", "copy-pass", "reveal"].includes(action))
            close();
        actionProcess.running = true;
        return true;
    }

    IpcHandler {
        target: "passwords"
        function open() { root.open(); }
        function close() { root.close(); }
        function toggle() { root.toggle(); }
        function state(): string { return root.opened ? root.screenName + ":" + root.status : ""; }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (root.opened && Apriell.PanelController.current !== root.screenName + ":passwords")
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
        command: ["/usr/bin/python3", root.helper, "target"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.preparedAddress = JSON.parse(text).address || ""; }
                catch (exception) { root.preparedAddress = ""; }
            }
        }
        onExited: exitCode => {
            root.targetAddress = exitCode === 0 && /^0x[0-9a-fA-F]+$/.test(root.preparedAddress) ? root.preparedAddress : "";
            root.screenName = root.pendingScreen;
            root.pendingScreen = "";
            root.opened = true;
            root.refresh();
            Apriell.PanelController.open(root.screenName + ":passwords");
        }
    }

    Process {
        id: stateProcess
        command: ["/usr/bin/python3", root.helper, "state"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    if (["missing", "locked", "unlocked"].includes(result.status) && Array.isArray(result.entries)) {
                        root.status = result.status;
                        root.entries = result.entries;
                        root.autoTypeSequence = Array.isArray(result.autoType) ? result.autoType : [];
                        root.error = "";
                    }
                } catch (exception) { root.error = "Vault unavailable"; }
            }
        }
        onExited: exitCode => { if (exitCode !== 0) root.error = "Vault unavailable"; }
    }

    Process {
        id: operationProcess
        onExited: exitCode => {
            if (exitCode !== 0) root.error = "Vault operation cancelled or failed";
            root.refresh();
        }
    }

    Process {
        id: actionProcess
        onExited: exitCode => {
            const success = exitCode === 0;
            root.showFeedback(success ? (root.pendingAction.startsWith("copy") ? "Credential copied for 30 seconds" : root.pendingAction === "reveal" ? "Password reveal closed" : "Credential inserted") : "Credential action failed", !success);
            if (!success) root.error = "Credential action failed";
            root.pendingAction = "";
        }
    }
}
