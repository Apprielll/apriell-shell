import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    readonly property string helper: Qt.resolvedUrl("../helpers/ClipboardHistory.py").toString().replace("file://", "")
    readonly property string qrHelper: Qt.resolvedUrl("../helpers/ClipboardQR.py").toString().replace("file://", "")
    property var entries: []
    property var preview: ({})
    property var qrPreview: ({})
    property var qrResult: ({})
    property string qrError: ""
    property bool qrBusy: false
    property int qrRequestedId: -1
    property int qrProcessId: -1
    property string error: ""
    property string screenName: ""
    property bool opened: false
    property string pendingOpenScreen: ""
    property string preparedAddress: ""
    property string targetAddress: ""
    property string pasteScreen: ""
    property string pasteFeedback: ""
    property string pasteFeedbackScreen: ""
    property bool pasteFeedbackError: false
    property bool started: false
    property bool previewCancelled: false
    property int operationId: 0
    property string operationAction: ""
    readonly property bool available: textWatcher.running && imageWatcher.running

    signal operationFinished(string action, int identifier, bool success)
    signal pasteRequested(int identifier)
    signal pasteFinished(bool success)

    function registerScreen(name) {
        if (!screenName && name)
            screenName = name;
    }

    function fallbackScreen() {
        const screens = Quickshell.screens;
        return screens && screens.length && screens[0].name ? screens[0].name : "";
    }

    function currentScreen() {
        const monitor = Hyprland.focusedMonitor;
        return monitor && monitor.name ? monitor.name : screenName || fallbackScreen();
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
        if (Apriell.PanelController.current === screenName + ":clipboard")
            Apriell.PanelController.closeNow();
    }

    function toggle(screen) {
        if (opened && (!screen || screen === screenName))
            close();
        else
            open(screen);
    }

    function start() {
        if (started)
            return;
        started = true;
        textWatcher.running = true;
        imageWatcher.running = true;
        refreshTimer.start();
        refresh();
    }

    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;
    }

    function loadPreview(identifier) {
        if (previewProcess.running || clearProcess.running)
            return false;
        previewCancelled = false;
        preview = ({});
        previewProcess.command = ["python3", helper, "preview", String(identifier)];
        previewProcess.running = true;
        return true;
    }

    function clearPreview() {
        previewCancelled = true;
        previewProcess.running = false;
        preview = ({});
        if (!clearProcess.running)
            clearProcess.running = true;
    }

    function startQr(identifier) {
        qrProcessId = identifier;
        qrResult = ({});
        qrBusy = true;
        qrProcess.command = ["python3", qrHelper, "encode", String(identifier)];
        qrProcess.running = true;
    }

    function loadQr(identifier) {
        qrRequestedId = identifier;
        qrPreview = ({});
        qrError = "";
        if (identifier < 0) {
            clearQr();
            return;
        }
        if (!qrProcess.running && !qrClearProcess.running)
            startQr(identifier);
    }

    function clearQr() {
        qrRequestedId = -1;
        qrPreview = ({});
        qrError = "";
        qrBusy = false;
        qrProcess.running = false;
        if (!qrClearProcess.running)
            qrClearProcess.running = true;
    }

    function remove(identifier) {
        if (operationProcess.running)
            return false;
        operationId = identifier;
        operationAction = "delete";
        operationProcess.command = ["python3", helper, "delete", String(identifier)];
        operationProcess.running = true;
        return true;
    }

    function setPinned(identifier, pinned) {
        if (operationProcess.running)
            return false;
        operationId = identifier;
        operationAction = "pin";
        operationProcess.command = ["python3", helper, "pin", String(identifier), pinned ? "1" : "0"];
        operationProcess.running = true;
        return true;
    }

    function showPasteFeedback(message, failed) {
        pasteFeedback = message;
        pasteFeedbackScreen = pasteScreen || screenName;
        pasteFeedbackError = failed;
        pasteFeedbackTimer.restart();
    }

    function paste(identifier) {
        if (!opened || pasteProcess.running || quickProcess.running)
            return;
        if (!targetAddress) {
            error = "Paste target unavailable";
            pasteScreen = screenName;
            showPasteFeedback("Could not paste", true);
            pasteFinished(false);
            return;
        }
        pasteScreen = screenName;
        close();
        pasteProcess.command = ["python3", helper, "paste", String(identifier), targetAddress];
        pasteProcess.running = true;
    }

    function quickPaste() {
        if (opened || pasteProcess.running || quickProcess.running)
            return false;
        pasteScreen = currentScreen();
        quickProcess.running = true;
        return true;
    }

    Component.onCompleted: start()
    onPasteRequested: (identifier) => root.paste(identifier)

    IpcHandler {
        target: "clipboard"
        function open() { root.open(); }
        function close() { root.close(); }
        function toggle() { root.toggle(); }
        function quickPaste() { root.quickPaste(); }
        function state(): string { return root.opened ? root.screenName : ""; }
    }

    Timer {
        id: pasteFeedbackTimer
        interval: 1800
        onTriggered: root.pasteFeedback = ""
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
            Apriell.PanelController.open(root.screenName + ":clipboard");
            if (!root.targetAddress)
                root.error = "Paste target unavailable";
        }
    }

    Process {
        id: pasteProcess
        onExited: (exitCode) => {
            const success = exitCode === 0;
            root.showPasteFeedback(success ? "Pasted from history" : "Could not paste", !success);
            if (!success)
                root.error = "Clipboard paste failed";
            root.pasteFinished(success);
            root.refresh();
        }
    }

    Process {
        id: quickProcess
        command: ["python3", root.helper, "quick-paste"]
        onExited: (exitCode) => {
            const success = exitCode === 0;
            root.showPasteFeedback(success ? "Pasted from history" : "Could not paste", !success);
            if (!success)
                root.error = "Clipboard paste failed";
            root.pasteFinished(success);
            root.refresh();
        }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (root.opened && Apriell.PanelController.current !== root.screenName + ":clipboard")
                root.opened = false;
        }
    }

    Process {
        id: textWatcher
        command: ["wl-paste", "--type", "text", "--watch", "python3", root.helper, "capture", "text"]
        onExited: root.error = "Clipboard text watcher unavailable"
    }

    Process {
        id: imageWatcher
        command: ["wl-paste", "--type", "image", "--watch", "python3", root.helper, "capture", "image"]
        onExited: root.error = "Clipboard image watcher unavailable"
    }

    Timer {
        interval: 3000
        running: root.started
        repeat: true
        onTriggered: {
            if (!textWatcher.running)
                textWatcher.running = true;
            if (!imageWatcher.running)
                imageWatcher.running = true;
        }
    }

    Timer {
        id: refreshTimer
        interval: 1000
        repeat: true
        onTriggered: root.refresh()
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
                        if (!root.available)
                            root.error = "Clipboard watcher unavailable";
                        else if (root.error === "Clipboard history unavailable" || root.error === "Clipboard watcher unavailable")
                            root.error = "";
                    }
                } catch (exception) {
                    root.error = "Clipboard history unavailable";
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0)
                root.error = "Clipboard history unavailable";
        }
    }

    Process {
        id: previewProcess
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.previewCancelled)
                    return;
                try {
                    root.preview = JSON.parse(text);
                    if (root.error === "Clipboard preview unavailable")
                        root.error = "";
                } catch (exception) {
                    root.preview = ({});
                    root.error = "Clipboard preview unavailable";
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0 && !root.previewCancelled)
                root.error = "Clipboard preview unavailable";
        }
    }

    Process {
        id: qrProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.qrResult = JSON.parse(text);
                } catch (exception) {
                    root.qrResult = ({ok: false, error: "QR preview unavailable"});
                }
            }
        }
        onExited: (exitCode) => {
            if (root.qrRequestedId === root.qrProcessId) {
                root.qrBusy = false;
                if (exitCode === 0 && root.qrResult.ok && root.qrResult.id === root.qrProcessId)
                    root.qrPreview = root.qrResult;
                else
                    root.qrError = root.qrResult.error || "QR preview unavailable";
            } else if (root.qrRequestedId >= 0 && !qrClearProcess.running) {
                root.startQr(root.qrRequestedId);
            } else if (root.qrRequestedId < 0 && !qrClearProcess.running) {
                qrClearProcess.running = true;
            }
        }
    }

    Process {
        id: qrClearProcess
        command: ["python3", root.qrHelper, "clear"]
        onExited: {
            if (root.qrRequestedId >= 0 && !qrProcess.running)
                root.startQr(root.qrRequestedId);
        }
    }

    Process {
        id: operationProcess
        onExited: (exitCode) => {
            root.operationFinished(root.operationAction, root.operationId, exitCode === 0);
            if (exitCode !== 0)
                root.error = "Clipboard history operation failed";
            else if (root.error === "Clipboard history operation failed")
                root.error = "";
            root.refresh();
        }
    }

    Process {
        id: clearProcess
        command: ["python3", root.helper, "clear-preview"]
    }
}
