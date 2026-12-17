import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    readonly property string helper: Qt.resolvedUrl("../helpers/Translate.py").toString().replace("file://", "")
    property string screenName: ""
    property string pendingScreen: ""
    property bool opened: false
    property string sourceText: ""
    property string selectedText: ""
    property string targetAddress: ""
    property string source: "auto"
    property string target: "en"
    property string detected: ""
    property string provider: "auto"
    property string usedProvider: ""
    property string mode: "translation"
    property string resultText: ""
    property var definitions: []
    property var synonyms: []
    property var antonyms: []
    property string phonetic: ""
    property var languages: []
    property var pairs: []
    property bool staleLanguages: false
    property bool busy: false
    property string error: ""
    property string notice: ""
    property string requestPayload: ""
    property string requestAction: ""
    property string actionPayload: ""
    property string actionName: ""
    property string detectPayload: ""
    property string detectingText: ""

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
        if (captureProcess.running)
            return;
        pendingScreen = screen || currentScreen();
        if (!pendingScreen)
            return;
        error = "";
        notice = "";
        captureProcess.running = true;
        if (!languages.length && !languageProcess.running)
            languageProcess.running = true;
    }

    function close() {
        opened = false;
        if (Apriell.PanelController.current === screenName + ":translate")
            Apriell.PanelController.closeNow();
    }

    function toggle(screen) {
        if (opened)
            close();
        else
            open(screen);
    }

    function languageName(code) {
        if (code === "auto")
            return "Auto detect";
        const row = languages.find(item => item.code === code);
        return row ? row.name : code.toUpperCase();
    }

    function clearResult() {
        resultText = "";
        definitions = [];
        synonyms = [];
        antonyms = [];
        phonetic = "";
        usedProvider = "";
        error = "";
        notice = "";
    }

    function lookup() {
        if (busy || !sourceText.trim()) {
            if (!sourceText.trim()) error = "Enter or select text first";
            return;
        }
        clearResult();
        requestAction = mode === "dictionary" ? "dictionary" : "translate";
        requestPayload = JSON.stringify({text: sourceText, source: mode === "dictionary" && source === "auto" ? (detected || "auto") : source, target: target, provider: provider});
        requestProcess.command = ["python3", helper, requestAction];
        busy = true;
        requestProcess.running = true;
    }

    function copyResult() {
        if (!resultText || actionProcess.running)
            return;
        actionName = "copy";
        actionPayload = JSON.stringify({text: resultText});
        actionProcess.command = ["python3", helper, actionName];
        actionProcess.running = true;
    }

    function replaceSelection() {
        if (!resultText || actionProcess.running)
            return;
        if (!targetAddress || !selectedText || sourceText !== selectedText) {
            error = "Replacement needs the original unchanged selection";
            return;
        }
        actionName = "replace";
        actionPayload = JSON.stringify({text: resultText, original: selectedText, address: targetAddress});
        actionProcess.command = ["python3", helper, actionName];
        close();
        actionProcess.running = true;
    }

    Component.onCompleted: languageProcess.running = true

    IpcHandler {
        target: "translate"
        function open() { root.open(); }
        function close() { root.close(); }
        function toggle() { root.toggle(); }
        function state(): string { return root.opened ? root.screenName : ""; }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (root.opened && Apriell.PanelController.current !== root.screenName + ":translate")
                root.opened = false;
        }
    }

    Process {
        id: languageProcess
        command: ["python3", root.helper, "languages"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.languages = data.languages || [];
                    root.pairs = data.pairs || [];
                    root.staleLanguages = !!data.stale;
                } catch (exception) {
                    root.staleLanguages = true;
                }
            }
        }
    }

    Process {
        id: captureProcess
        command: ["python3", root.helper, "capture"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.targetAddress = data.address || "";
                    root.selectedText = data.selected ? data.text : "";
                    root.sourceText = data.text || "";
                    root.error = data.error || "";
                } catch (exception) {
                    root.error = "Selection unavailable; paste text here";
                }
            }
        }
        onExited: {
            if (!root.pendingScreen)
                return;
            root.screenName = root.pendingScreen;
            root.pendingScreen = "";
            root.clearResult();
            if (!root.sourceText)
                root.error = "Select text in an app or paste text here";
            root.source = "auto";
            root.detected = "";
            root.mode = "translation";
            root.opened = true;
            Apriell.PanelController.open(root.screenName + ":translate");
            if (root.selectedText && !detectProcess.running) {
                root.detectingText = root.selectedText;
                root.detectPayload = JSON.stringify({text: root.selectedText});
                detectProcess.running = true;
            }
        }
    }

    Process {
        id: detectProcess
        command: ["python3", root.helper, "detect"]
        stdinEnabled: true
        onStarted: write(root.detectPayload + "\n")
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (data.ok && root.opened && root.sourceText === root.detectingText && root.source === "auto" && !root.resultText)
                        root.detected = data.detected || "";
                } catch (exception) {
                }
            }
        }
        onExited: {
            root.detectPayload = "";
            root.detectingText = "";
        }
    }

    Process {
        id: requestProcess
        stdinEnabled: true
        onStarted: write(root.requestPayload + "\n")
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (!data.ok) {
                        root.error = data.error || "Provider unavailable";
                        return;
                    }
                    root.usedProvider = data.provider || "";
                    if (root.requestAction === "dictionary") {
                        root.definitions = data.meanings || [];
                        root.synonyms = data.synonyms || [];
                        root.antonyms = data.antonyms || [];
                        root.phonetic = data.phonetic || "";
                        root.resultText = data.word || root.sourceText;
                        root.detected = data.detected || root.source;
                    } else {
                        root.resultText = data.text || "";
                        root.detected = data.detected || root.source;
                    }
                } catch (exception) {
                    root.error = "Provider response unavailable";
                }
            }
        }
        onExited: (exitCode) => {
            root.busy = false;
            root.requestPayload = "";
            if (exitCode !== 0 && !root.error)
                root.error = "Provider unavailable";
        }
    }

    Process {
        id: actionProcess
        stdinEnabled: true
        onStarted: write(root.actionPayload + "\n")
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (data.ok) {
                        root.notice = root.actionName === "copy" ? "Result copied" : "Selection replaced";
                        root.error = "";
                        if (root.actionName === "replace") root.close();
                    } else {
                        root.error = data.error || "Action unavailable";
                    }
                } catch (exception) {
                    root.error = "Action unavailable";
                }
            }
        }
        onExited: (exitCode) => {
            root.actionPayload = "";
            if (exitCode !== 0 && !root.error)
                root.error = "Action unavailable";
        }
    }
}
